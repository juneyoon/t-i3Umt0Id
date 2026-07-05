import SwiftUI

/// A sheet that presents AI-generated text for the user to accept or discard.
struct AIActionPreviewSheet: View {
    let action: AIWriterAction
    let generatedText: String
    let theme: AppTheme
    let onApply: () -> Void
    let onDismiss: () -> Void

    private var palette: ThemePalette { theme.palette }
    private var language: ScenarioLanguage { AppLanguageStore.current }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 0) {
                actionLabel
                    .padding(.horizontal)
                    .padding(.top, 20)
                    .padding(.bottom, 12)

                Divider()

                ScrollView {
                    Text(generatedText)
                        .font(.body)
                        .foregroundStyle(palette.text)
                        .lineSpacing(5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                }

                Divider()

                applyBar
            }
            .background(palette.background.ignoresSafeArea())
            .navigationBarHidden(true)
            .preferredColorScheme(theme.colorScheme)
        }
        .presentationDetents([.medium, .large])
        .presentationDragIndicator(.visible)
    }

    // MARK: - Sub-views

    private var actionLabel: some View {
        HStack(spacing: 8) {
            Image(systemName: action.icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Color.accentColor)
            Text(action.label)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(palette.mutedText)
            Spacer()
            Text(action.appendsToContent
                ? ls("Appends to entry", "기록에 이어 붙이기", "Ajouter à l’entrée", "Añadir a la entrada", "Aggiunge alla voce", "追加到记录中", "प्रविष्टि में जोड़ता है", "記録に追記")
                : ls("Replaces entry", "기록 교체", "Remplacer l’entrée", "Reemplaza la entrada", "Sostituisce la voce", "替换记录", "प्रविष्टि को बदलता है", "記録を置き換え"))
                .font(.caption2)
                .foregroundStyle(palette.mutedText)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(palette.surface)
                .overlay(Capsule().stroke(palette.divider, lineWidth: 1))
                .clipShape(Capsule())
        }
    }

    private var applyBar: some View {
        HStack(spacing: 12) {
            Button(action: onDismiss) {
                Text(ls("Dismiss", "닫기", "Fermer", "Descartar", "Chiudi", "关闭", "बंद करें", "閉じる"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(palette.surface)
                    .foregroundStyle(palette.text)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14)
                            .stroke(palette.divider, lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)

            Button(action: onApply) {
                Text(ls("Apply", "적용", "Appliquer", "Aplicar", "Applica", "应用", "लागू करें", "適用"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.accentColor)
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal)
        .padding(.vertical, 16)
        .background(palette.background)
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
