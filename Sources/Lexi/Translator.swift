import Foundation
import CDictionary

/// Where a result came from, shown as a small badge in the UI.
enum ResultSource {
    case dictionary
    case translation

    var label: String {
        switch self {
        case .dictionary: return "词典"
        case .translation: return "翻译"
        }
    }
}

/// A single lookup result ready to render.
struct LookupResult {
    let text: String
    let source: ResultSource
    let direction: String
    /// True when the query was Chinese (中 → 英). Drives which language the
    /// formatter emphasises as the "answer".
    var queryIsChinese = false
}

/// Wraps the macOS built-in bilingual dictionary (via the C shim).
enum DictionaryService {
    /// Whether the "简体中文 – English" dictionary is present on this Mac.
    static var bilingualAvailable: Bool {
        cdict_bilingual_available()
    }

    /// Returns the dictionary definition of `term`, or nil if not found.
    static func lookup(_ term: String) -> String? {
        guard let ptr = cdict_lookup(term) else { return nil }
        defer { free(ptr) }
        let text = String(cString: ptr).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        // Guard against pinyin false-matches: an English query like "run" matches
        // the Chinese headword 闰 (pinyin "rùn"). Require the entry's headword to be
        // in the same script as the query; otherwise let the translation fallback
        // handle it.
        if let headwordIsZh = LangUtil.headwordIsChinese(text),
           headwordIsZh != LangUtil.isChinese(term) {
            return nil
        }
        return text
    }
}

/// Small helpers for deciding translation direction from the input text.
enum LangUtil {
    /// True if the string contains any CJK ideographs.
    static func isChinese(_ text: String) -> Bool {
        for scalar in text.unicodeScalars where isCJK(scalar.value) {
            return true
        }
        return false
    }

    private static func isCJK(_ v: UInt32) -> Bool {
        (0x4E00...0x9FFF).contains(v)   // CJK Unified Ideographs
            || (0x3400...0x4DBF).contains(v) // Extension A
            || (0xF900...0xFAFF).contains(v) // Compatibility Ideographs
    }

    /// Looks at a dictionary entry's leading headword and reports whether it's
    /// Chinese (true) or English (false). Returns nil if neither is found.
    /// Used to detect pinyin false-matches (English query → Chinese headword).
    static func headwordIsChinese(_ definition: String) -> Bool? {
        for scalar in definition.unicodeScalars {
            let v = scalar.value
            if isCJK(v) { return true }
            if (0x41...0x5A).contains(v) || (0x61...0x7A).contains(v) { return false } // A-Z a-z
        }
        return nil
    }

    /// Source language for the Apple translation fallback.
    static func sourceLanguage(for text: String) -> Locale.Language {
        isChinese(text)
            ? Locale.Language(identifier: "zh-Hans")
            : Locale.Language(identifier: "en")
    }

    /// Target language for the Apple translation fallback.
    static func targetLanguage(for text: String) -> Locale.Language {
        isChinese(text)
            ? Locale.Language(identifier: "en")
            : Locale.Language(identifier: "zh-Hans")
    }

    /// Human-readable direction badge, e.g. "英 → 中".
    static func directionLabel(for text: String) -> String {
        isChinese(text) ? "中 → 英" : "英 → 中"
    }
}
