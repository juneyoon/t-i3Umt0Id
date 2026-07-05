import SwiftUI

struct WritingStylePickerView: View {
    @Bindable var appState: AppState
    @Environment(\.dismiss) private var dismiss

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            List {
                let builtIns = appState.writingStyles.filter { $0.isBuiltIn }
                let customs = appState.writingStyles.filter { !$0.isBuiltIn }

                if !builtIns.isEmpty {
                    Section(ls("Built-in Styles", "기본 스타일", "Styles intégrés", "Estilos integrados", "Stili integrati", "内置风格", "बिल्ट-इन स्टाइल", "内蔵スタイル")) {
                        ForEach(builtIns) { style in
                            styleRow(style)
                        }
                    }
                }

                if !customs.isEmpty {
                    Section(ls("Custom Styles", "사용자 스타일", "Styles personnalisés", "Estilos personalizados", "Stili personalizzati", "自定义风格", "कस्टम स्टाइल", "カスタムスタイル")) {
                        ForEach(customs) { style in
                            styleRow(style)
                        }
                    }
                }
            }
            .navigationTitle(ls("Writing Style", "글쓰기 스타일", "Style d’écriture", "Estilo de escritura", "Stile di scrittura", "写作风格", "लेखन शैली", "文体"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button(ls("Done", "완료", "Terminé", "Listo", "Fatto", "完成", "पूर्ण", "完了")) { dismiss() }
                }
            }
        }
    }

    private func styleRow(_ style: WritingStyleProfile) -> some View {
        Button {
            appState.setActiveWritingStyle(style)
            dismiss()
        } label: {
            HStack {
                Image(systemName: style.basePersona.icon)
                    .foregroundStyle(style.basePersona.color)
                    .frame(width: 28)
                VStack(alignment: .leading, spacing: 2) {
                    Text(style.localizedDisplayName)
                        .foregroundStyle(.primary)
                    if let summary = style.localizedPurposeSummary {
                        Text(summary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                if appState.activeWritingStyle.id == style.id {
                    Image(systemName: "checkmark")
                        .foregroundStyle(Color.accentColor)
                }
            }
        }
    }

    private func ls(
        _ english: String,
        _ korean: String,
        _ french: String,
        _ spanish: String,
        _ italian: String,
        _ chinese: String,
        _ hindi: String,
        _ japanese: String
    ) -> String {
        L(language, english, korean, french, spanish, italian, chinese, hindi, japanese)
    }
}
