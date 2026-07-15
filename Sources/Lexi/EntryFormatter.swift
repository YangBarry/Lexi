import SwiftUI

/// Turns the flat text blob returned by macOS's bilingual dictionary into a
/// readable, typeset entry.
///
/// `DCSCopyTextDefinition` hands us everything on a single line with no markup —
/// headword, IPA, part-of-speech sections, senses and examples all run together,
/// and every Chinese gloss is trailed by its pinyin. We do two things here:
///   1. strip the pinyin (`资金 zījīn` → `资金`), and
///   2. split the blob at its structural markers (`A.` `①` `▸` `→`) into lines
///      we can style with a proper visual hierarchy.
///
/// The parsing is deliberately marker-driven and forgiving: anything we don't
/// recognise just flows through as body text rather than being dropped.

// MARK: - Pinyin detection

/// Toned pinyin vowels (plus `ü` and the script-`ɡ`). None of these ever occur
/// in English or in IPA, so a token containing one is unambiguously pinyin.
private let pinyinSignal: Set<Character> = [
    "ā","á","ǎ","à","ē","é","ě","è","ī","í","ǐ","ì",
    "ō","ó","ǒ","ò","ū","ú","ǔ","ù","ǖ","ǘ","ǚ","ǜ",
    "ü","Ü","ń","ň","ǹ","ḿ","ɡ",
]

/// Neutral-tone particles that carry no tone mark of their own but trail a
/// pinyin word (`财政的 cáizhèng de`). Removed only when they immediately follow
/// a word we're already stripping, so English "men"/"led" etc. are never touched.
private let pinyinParticles: Set<String> = ["de","le","zhe","guo","men","zi","ne","ma","ba","r"]

private func isPinyinChar(_ c: Character) -> Bool {
    if c.isASCII && c.isLetter { return true }
    if pinyinSignal.contains(c) { return true }
    return "'’·…/".contains(c)
}

/// Removes pinyin romanisation from a dictionary body string.
private func stripPinyin(_ input: String) -> String {
    let chars = Array(input)
    let n = chars.count

    struct Word { let start: Int; let end: Int; let hasSignal: Bool; let text: String }
    var words: [Word] = []
    var i = 0
    while i < n {
        guard isPinyinChar(chars[i]) else { i += 1; continue }
        var j = i, signal = false
        while j < n && isPinyinChar(chars[j]) {
            if pinyinSignal.contains(chars[j]) { signal = true }
            j += 1
        }
        words.append(Word(start: i, end: j, hasSignal: signal, text: String(chars[i..<j])))
        i = j
    }

    // A word with a tone mark is pinyin; a toneless particle right after a
    // stripped word (single space between) is pinyin too (chains left-to-right).
    var remove = words.map(\.hasSignal)
    for k in words.indices where !remove[k] {
        guard k > 0, remove[k - 1], pinyinParticles.contains(words[k].text.lowercased()) else { continue }
        if chars[words[k - 1].end ..< words[k].start].allSatisfy({ $0 == " " }) { remove[k] = true }
    }

    var drop = Array(repeating: false, count: n)
    for k in words.indices where remove[k] {
        for idx in words[k].start ..< words[k].end { drop[idx] = true }
    }
    var out = ""
    out.reserveCapacity(n)
    for idx in 0 ..< n where !drop[idx] { out.append(chars[idx]) }

    // Tidy up the gaps the removed pinyin left behind.
    out = out.replacingOccurrences(of: " +", with: " ", options: .regularExpression)
    out = out.replacingOccurrences(of: " +([,;:)）】」])", with: "$1", options: .regularExpression)
    out = out.replacingOccurrences(of: " *▸", with: "▸", options: .regularExpression)
    return out.trimmingCharacters(in: .whitespaces)
}

// MARK: - Character classes (for styling)

private let circledNumbers = "①②③④⑤⑥⑦⑧⑨⑩⑪⑫⑬⑭⑮⑯⑰⑱⑲⑳"
private let openBrackets = "（(«‹[【「｢"
private let closeBrackets = "）)»›]】」｣"

private func isCJKIdeograph(_ c: Character) -> Bool {
    guard let v = c.unicodeScalars.first?.value, c.unicodeScalars.count == 1 else { return false }
    return (0x3400...0x9FFF).contains(v) || (0xF900...0xFAFF).contains(v)
}

// MARK: - Parsed entry

/// One rendered line, pre-styled and ready to drop into a `VStack`.
struct EntryLine: Identifiable {
    let id = UUID()
    let attributed: AttributedString
    let indent: CGFloat
    let topGap: CGFloat
}

struct DictEntry {
    let headword: String
    let pronunciation: String?
    let lines: [EntryLine]

    static func parse(raw: String, queryIsChinese: Bool) -> DictEntry {
        let answerIsChinese = !queryIsChinese
        var headword = ""
        var pronunciation: String?
        var body = ""

        if queryIsChinese {
            // e.g. "水 shuǐ A. noun …" — headword is the leading CJK run; the
            // rest (its pinyin + body) has the pinyin stripped below.
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            var idx = trimmed.startIndex
            while idx < trimmed.endIndex,
                  isCJKIdeograph(trimmed[idx]) || "（）()·　 ".contains(trimmed[idx]) {
                idx = trimmed.index(after: idx)
            }
            headword = String(trimmed[..<idx]).trimmingCharacters(in: .whitespaces)
            body = String(trimmed[idx...])
        } else if let range = raw.range(of: " | ") {
            // e.g. "finance | BrE … AmE … | A. noun …"
            let parts = raw.components(separatedBy: " | ")
            headword = parts[0].trimmingCharacters(in: .whitespaces)
            if parts.count >= 3 {
                pronunciation = parts[1].trimmingCharacters(in: .whitespaces)
                body = parts[2...].joined(separator: " | ")
            } else {
                body = String(raw[range.upperBound...])
            }
        } else {
            // No IPA/pinyin at all: first token is the headword.
            let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if let sp = trimmed.firstIndex(of: " ") {
                headword = String(trimmed[..<sp])
                body = String(trimmed[trimmed.index(after: sp)...])
            } else {
                headword = trimmed
            }
        }

        body = stripPinyin(body)
        body = insertBreaks(body)

        let lines = body
            .split(separator: "\n")
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .enumerated()
            .map { EntryLine(rawLine: $0.element, isFirst: $0.offset == 0, answerIsChinese: answerIsChinese) }

        return DictEntry(headword: headword, pronunciation: pronunciation, lines: lines)
    }

    /// Insert newlines before each structural marker so the blob becomes lines.
    private static func insertBreaks(_ input: String) -> String {
        var s = input

        // Separate any jammed CJK/Latin boundaries the flattening produced
        // (e.g. "金融专家before" → "金融专家 before").
        s = s.replacingOccurrences(of: "([\\x{3400}-\\x{9fff}])([A-Za-z])", with: "$1 $2", options: .regularExpression)
        s = s.replacingOccurrences(of: "([A-Za-z])([\\x{3400}-\\x{9fff}])", with: "$1 $2", options: .regularExpression)

        s = s.replacingOccurrences(of: "PHRASAL VERBS", with: "\nPHRASAL VERBS\n")
        // Part-of-speech sections: " A. noun", " B. finances", …
        s = s.replacingOccurrences(of: " ([A-H])\\. (?=[a-z«‹])", with: "\n$1. ", options: .regularExpression)
        for marker in circledNumbers { s = s.replacingOccurrences(of: String(marker), with: "\n" + String(marker)) }
        s = s.replacingOccurrences(of: "▸", with: "\n▸")
        s = s.replacingOccurrences(of: "→", with: "\n→")
        return s
    }
}

// MARK: - Line styling

private enum RunClass { case answer, source, bracket, neutral }

private extension EntryLine {
    init(rawLine: String, isFirst: Bool, answerIsChinese: Bool) {
        let chars = Array(rawLine)
        let first = chars.first
        let isSection = chars.count >= 2 && first.map { ("A"..."H").contains($0) } == true && chars[1] == "."
        let isPhrasalHeading = rawLine.hasPrefix("PHRASAL VERBS")

        var indent: CGFloat = 0
        var gap: CGFloat = isFirst ? 8 : 6
        if let f = first {
            if f == "▸" || f == "→" { indent = 15; gap = 2 }
            else if isPhrasalHeading { gap = 14 }
            else if isSection { gap = 12 }
            else if circledNumbers.contains(f) { gap = 7 }
        }

        self.init(
            attributed: EntryLine.style(chars: chars, isSection: isSection,
                                        isPhrasalHeading: isPhrasalHeading,
                                        answerIsChinese: answerIsChinese),
            indent: indent,
            topGap: gap
        )
    }

    static func style(chars: [Character], isSection: Bool, isPhrasalHeading: Bool,
                      answerIsChinese: Bool) -> AttributedString {
        if isPhrasalHeading {
            var a = AttributedString("PHRASAL VERBS")
            a.font = .system(size: 10, weight: .bold).width(.expanded)
            a.foregroundColor = .secondary
            return a
        }

        var result = AttributedString()

        // Leading marker (①, ▸, →, or "A.") gets an accent colour.
        var i = 0
        var markerLen = 0
        if let f = chars.first {
            if circledNumbers.contains(f) || f == "▸" || f == "→" { markerLen = 1 }
            else if isSection { markerLen = 2 }
        }
        if markerLen > 0 {
            var m = AttributedString(String(chars[0..<markerLen]))
            m.font = .system(size: 12.5, weight: .semibold)
            m.foregroundColor = .accentColor
            result += m
            i = markerLen
        }

        var depth = 0
        var buffer = ""
        var bufferClass: RunClass = .neutral
        func flush() {
            guard !buffer.isEmpty else { return }
            result += render(buffer, bufferClass, answerIsChinese: answerIsChinese)
            buffer = ""
        }

        while i < chars.count {
            let c = chars[i]; i += 1
            if openBrackets.contains(c) {
                flush(); depth += 1
                result += render(String(c), .bracket, answerIsChinese: answerIsChinese)
                continue
            }
            if closeBrackets.contains(c) {
                flush()
                result += render(String(c), .bracket, answerIsChinese: answerIsChinese)
                depth = max(0, depth - 1)
                continue
            }
            let cls: RunClass
            if depth > 0 { cls = .bracket }
            else if isCJKIdeograph(c) { cls = answerIsChinese ? .answer : .source }
            else if c.isLetter { cls = answerIsChinese ? .source : .answer }
            else { cls = .neutral }
            if cls != bufferClass { flush(); bufferClass = cls }
            buffer.append(c)
        }
        flush()
        return result
    }

    private static func render(_ s: String, _ cls: RunClass, answerIsChinese: Bool) -> AttributedString {
        var a = AttributedString(s)
        switch cls {
        case .answer:
            a.font = answerIsChinese ? .system(size: 15, weight: .medium)
                                     : .system(size: 13.5, weight: .medium)
            a.foregroundColor = .primary
        case .source:
            a.font = .system(size: 12.5)
            a.foregroundColor = .secondary
        case .bracket:
            a.font = .system(size: 11.5)
            a.foregroundColor = Color.secondary.opacity(0.7)
        case .neutral:
            a.font = .system(size: 12.5)
            a.foregroundColor = .secondary
        }
        return a
    }
}

// MARK: - View

struct DictEntryView: View {
    let entry: DictEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(entry.headword)
                .font(.system(size: 21, weight: .semibold))
                .foregroundStyle(.primary)
            if let pronunciation = entry.pronunciation, !pronunciation.isEmpty {
                Text(pronunciation)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .padding(.top, 2)
            }

            ForEach(entry.lines) { line in
                Text(line.attributed)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.leading, line.indent)
                    .padding(.top, line.topGap)
            }
        }
        .textSelection(.enabled)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
