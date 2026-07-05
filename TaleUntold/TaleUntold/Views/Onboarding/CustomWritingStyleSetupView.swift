import SwiftUI

struct CustomWritingStyleSetupView: View {
    let onSave: (WritingStyleProfile) -> Void
    let onCancel: () -> Void

    @State private var displayName = ""
    @State private var validationError: WritingStyleProfileError?
    private let basePersona: PersonaMode

    private let language = AppLanguageStore.current
    
    init(
        basePersona: PersonaMode,
        appState _: AppState,
        onSave: @escaping (WritingStyleProfile) -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.basePersona = basePersona
        self.onSave = onSave
        self.onCancel = onCancel
    }

    private var isAtCustomLimit: Bool {
        ((try? CoreDataWritingStyleProfileRepository().customProfileCount()) ?? 0) >= 10
    }

    private var canSave: Bool {
        let trimmed = displayName.trimmingCharacters(in: .whitespacesAndNewlines)
        return !trimmed.isEmpty && trimmed.count <= 30 && !isAtCustomLimit
    }

    private var trimmedName: String {
        displayName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var previewName: String {
        trimmedName.isEmpty ? L(language, "My Journal", "나의 저널", "Mon journal", "Mi diario", "Il mio diario", "我的日记", "मेरा जर्नल", "私のジャーナル") : trimmedName
    }

    private var baseProfile: WritingStyleProfile {
        WritingStyleProfile.builtIn(for: basePersona)
    }

    var body: some View {
        VStack(spacing: 32) {
            VStack(alignment: .leading, spacing: 12) {
                Text(ls("Give your style a name", "스타일 이름 정하기", "Donnez un nom à votre style", "Ponle un nombre a tu estilo", "Dai un nome al tuo stile", "为你的风格命名", "अपनी शैली को नाम दें", "スタイルに名前を付ける"))
                    .font(.title2.bold())
                
                Text(ls("This name will appear on your home screen and in your timeline.", "이 이름은 홈 화면과 타임라인에 표시됩니다.", "Ce nom apparaîtra sur l’écran d’accueil et dans votre chronologie.", "Este nombre aparecerá en tu pantalla de inicio y en tu línea de tiempo.", "Questo nome apparirà nella Home e nella timeline.", "这个名称会显示在首页和时间线中。", "यह नाम आपके होम स्क्रीन और टाइमलाइन में दिखाई देगा।", "この名前はホーム画面とタイムラインに表示されます。"))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.top, 40)

            VStack(alignment: .leading, spacing: 8) {
                TextField(ls("e.g. My Secret Journal", "예: 나의 비밀 저널", "ex. Mon journal secret", "p. ej. Mi diario secreto", "es. Il mio diario segreto", "例如：我的秘密日记", "जैसे: मेरा निजी जर्नल", "例: ひみつのジャーナル"), text: $displayName)
                    .font(.title3)
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(displayName.count > 30 ? Color.red : Color.clear, lineWidth: 1)
                    )
                
                HStack {
                    if displayName.count > 30 {
                        Text(ls("Name is too long (max 30)", "이름이 너무 깁니다 (최대 30자)", "Le nom est trop long (30 max)", "El nombre es demasiado largo (máx. 30)", "Il nome è troppo lungo (max 30)", "名称过长（最多 30 个字符）", "नाम बहुत लंबा है (अधिकतम 30)", "名前が長すぎます（最大30文字）"))
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                    Spacer()
                    Text("\(displayName.count)/30")
                        .font(.caption2)
                        .foregroundStyle(displayName.count > 30 ? .red : .secondary)
                }
            }

            VStack(alignment: .leading, spacing: 12) {
                Text(ls("Preview", "미리보기", "Aperçu", "Vista previa", "Anteprima", "预览", "पूर्वावलोकन", "プレビュー"))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 4)

                VStack(alignment: .leading, spacing: 8) {
                    Text(previewName)
                        .font(.headline)
                    Text("\(previewName) — \(WritingStyleTone.reflective.displayLabel)")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(ls("New Entry", "새 기록", "Nouvelle entrée", "Nueva entrada", "Nuova voce", "新建记录", "नई प्रविष्टि", "新しい記録"))
                        .font(.caption)
                        .foregroundStyle(.tertiary)
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.secondarySystemBackground))
                .clipShape(RoundedRectangle(cornerRadius: 12))
            }

            if isAtCustomLimit {
                Text(ls("Custom style limit reached (10).", "사용자 스타일 한도(10개)에 도달했습니다.", "Limite de styles personnalisés atteinte (10).", "Se alcanzó el límite de estilos personalizados (10).", "Limite di stili personalizzati raggiunto (10).", "已达到自定义风格上限（10）。", "कस्टम स्टाइल की सीमा (10) पूरी हो गई है।", "カスタムスタイルの上限（10件）に達しました。"))
                    .font(.footnote)
                    .foregroundStyle(.red)
            }

            Spacer()

            Button {
                attemptSave()
            } label: {
                Text(ls("Next", "다음", "Suivant", "Siguiente", "Avanti", "下一步", "अगला", "次へ"))
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(canSave ? Color.accentColor : Color.gray.opacity(0.3))
                    .foregroundStyle(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(!canSave)
            .padding(.bottom, 20)
        }
        .padding(.horizontal, 24)
        .navigationBarBackButtonHidden(true)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) {
                Button {
                    onCancel()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .fontWeight(.semibold)
                        Text(ls("Back", "뒤로", "Retour", "Atrás", "Indietro", "返回", "वापस", "戻る"))
                    }
                }
            }
        }
    }

    // MARK: - Actions

    private func attemptSave() {
        validationError = nil
        let trimmed = trimmedName

        guard !trimmed.isEmpty, trimmed.count <= 30 else {
            validationError = .invalidDisplayName; return
        }

        // Check limit
        let count = (try? CoreDataWritingStyleProfileRepository().customProfileCount()) ?? 0
        if count >= 10 {
            validationError = .limitReached(max: 10); return
        }

        let now = Date()
        let profile = WritingStyleProfile(
            id: UUID(),
            displayName: trimmed,
            basePersona: basePersona,
            purposeSummary: nil,
            entryLabelSingular: localizedLabel(from: baseProfile.entryLabelSingular),
            entryLabelPlural: localizedLabel(from: baseProfile.entryLabelPlural),
            homeTitle: nil,
            promptTone: baseProfile.promptTone,
            isBuiltIn: false,
            isArchived: false,
            createdAt: now,
            updatedAt: now
        )
        onSave(profile)
    }

    private func inlineError(_ message: String) -> some View {
        Text(message)
            .font(.caption)
            .foregroundStyle(.red)
    }

    private func localizedLabel(from englishLabel: String) -> String {
        switch englishLabel {
        case "Scene":
            return L(language, "Scene", "장면", "Scène", "Escena", "Scena", "场景", "दृश्य", "シーン")
        case "Scenes":
            return L(language, "Scenes", "장면들", "Scènes", "Escenas", "Scene", "场景", "दृश्य", "シーン")
        case "Chapter":
            return L(language, "Chapter", "챕터", "Chapitre", "Capítulo", "Capitolo", "章节", "अध्याय", "章")
        case "Chapters":
            return L(language, "Chapters", "챕터들", "Chapitres", "Capítulos", "Capitoli", "章节", "अध्याय", "章")
        default:
            return L(language, "Entry", "기록", "Entrée", "Entrada", "Voce", "记录", "प्रविष्टि", "記録")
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
