import SwiftUI
import Translation
import AppKit

struct ContentView: View {
    var isMenuBarMode: Bool = true

    @State private var query = ""
    @State private var result: LookupResult?
    @State private var errorText: String?
    @State private var isTranslating = false
    @State private var bilingualAvailable = true
    @FocusState private var focused: Bool

    // Plumbing for the Apple on-device translation fallback. The Translation
    // framework hands us a session through the `.translationTask` view modifier,
    // so the actual translate call lives in `runTranslation(_:)` below.
    @State private var config: TranslationSession.Configuration?
    @State private var pendingText: String?
    @State private var pendingDirection = ""

    var body: some View {
        VStack(spacing: 0) {
            inputBar
            Divider()
            resultArea
            Divider()
            footer
        }
        .frame(width: isMenuBarMode ? 340 : nil)
        .translationTask(config) { session in
            await runTranslation(session)
        }
        .onAppear {
            bilingualAvailable = DictionaryService.bilingualAvailable
            // Focus the field once the popover is on screen.
            DispatchQueue.main.async { focused = true }
        }
    }

    // MARK: - Sections

    private var inputBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
            TextField("输入中文或英文单词…", text: $query)
                .textFieldStyle(.plain)
                .font(.system(size: 15))
                .focused($focused)
                .onSubmit(runLookup)
            if !query.isEmpty {
                Button {
                    query = ""
                    result = nil
                    errorText = nil
                    isTranslating = false
                    pendingText = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private var resultArea: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                if let errorText {
                    Label(errorText, systemImage: "exclamationmark.triangle")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                } else if isTranslating {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("翻译中…").foregroundStyle(.secondary)
                    }
                } else if let result {
                    HStack(spacing: 6) {
                        Text(result.direction)
                        Text(result.source.label)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(
                                (result.source == .dictionary
                                    ? Color.accentColor.opacity(0.15)
                                    : Color.secondary.opacity(0.18)),
                                in: Capsule()
                            )
                    }
                    .font(.caption)
                    .foregroundStyle(.secondary)

                    if result.source == .dictionary {
                        DictEntryView(entry: DictEntry.parse(raw: result.text,
                                                             queryIsChinese: result.queryIsChinese))
                    } else {
                        // Apple translation fallback: a single plain phrase.
                        Text(result.text)
                            .font(.system(size: 17, weight: .medium))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                } else {
                    Text("输入一个单词,按回车查询。\n中英文自动识别。")
                        .font(.callout)
                        .foregroundStyle(.tertiary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
        }
        .frame(minHeight: isMenuBarMode ? 240 : 300,
               maxHeight: isMenuBarMode ? 460 : .infinity)
    }

    private var footer: some View {
        HStack(spacing: 6) {
            if !bilingualAvailable {
                Image(systemName: "info.circle").font(.caption2)
                Text("在「词典」App 启用「简体中文–English」可获得完整释义")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            if isMenuBarMode {
                Button("退出") { NSApplication.shared.terminate(nil) }
                    .buttonStyle(.plain)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Actions

    private func runLookup() {
        errorText = nil
        isTranslating = false
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else {
            result = nil
            pendingText = nil
            return
        }
        let direction = LangUtil.directionLabel(for: term)
        let queryIsChinese = LangUtil.isChinese(term)

        // Try the built-in bilingual dictionary (rich definition).
        if let def = DictionaryService.lookup(term) {
            result = LookupResult(text: def, source: .dictionary, direction: direction,
                                  queryIsChinese: queryIsChinese)
            pendingText = nil
            return
        }
        // Word not found in the built-in dictionary. Inform the user directly.
        result = nil
        pendingText = nil
        errorText = "词典中未查到“\(term)”。"
    }

    private func requestTranslation(_ text: String, direction: String) {
        pendingText = text
        pendingDirection = direction
        result = nil
        isTranslating = true
        errorText = nil

        let source = LangUtil.sourceLanguage(for: text)
        let target = LangUtil.targetLanguage(for: text)
        if let existing = config, existing.source == source && existing.target == target {
            // Same language pair as last time — nudge the task to run again.
            var updated = existing
            updated.invalidate()
            config = updated
        } else {
            config = TranslationSession.Configuration(source: source, target: target)
        }
    }

    private func runTranslation(_ session: TranslationSession) async {
        guard let text = pendingText else { return }
        do {
            let response = try await session.translate(text)
            guard pendingText == text, isTranslating else { return }
            result = LookupResult(text: response.targetText,
                                  source: .translation,
                                  direction: pendingDirection)
            errorText = nil
        } catch is CancellationError {
            return
        } catch {
            guard pendingText == text, isTranslating else { return }
            result = nil
            errorText = "翻译不可用。可在「系统设置 › 翻译语言」中下载中/英语言包后重试。"
        }
        if pendingText == text {
            isTranslating = false
        }
    }
}
