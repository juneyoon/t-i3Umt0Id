import SwiftUI

struct HomeView: View {
    @Bindable var appState: AppState
    @State private var viewModel = HomeViewModel()
    @State private var showAIWriterComposer = false
    @State private var showFullScreenComposer = false

    private var palette: ThemePalette {
        appState.appTheme.palette
    }

    private var topGradientColor: Color {
        switch appState.appTheme {
        case .paper:       return palette.divider
        case .nightStudio: return palette.accent
        case .warmJournal: return palette.divider
        }
    }

    private var topGradientOpacity: Double {
        appState.appTheme == .nightStudio ? 0.08 : 0.45
    }

    private var scenarioLanguage: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 28) {
                    privacyBadge
                    promptCard

                    if let followUp = viewModel.currentPrompt?.optionalFollowUp {
                        followUpCard(followUp)
                    }

                    writeButton
                }
                .padding()
            }
            .background(
                ZStack(alignment: .top) {
                    palette.background.ignoresSafeArea()
                    LinearGradient(
                        colors: [topGradientColor.opacity(topGradientOpacity), .clear],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 140)
                    .ignoresSafeArea(edges: .top)
                }
            )
            .navigationTitle("")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    personaPicker
                }
            }
            .fullScreenCover(isPresented: $showAIWriterComposer, onDismiss: handleComposerClosed) {
                AIWriterComposerView(
                    prompt: viewModel.currentPrompt,
                    theme: appState.appTheme,
                    onSave: {
                        showAIWriterComposer = false
                        viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
                        appState.currentTab = .moments
                    }
                )
            }
            .fullScreenCover(isPresented: $showFullScreenComposer, onDismiss: handleComposerClosed) {
                ComposerView(
                    prompt: viewModel.currentPrompt,
                    persona: appState.personaMode,
                    styleProfile: appState.activeWritingStyle,
                    theme: appState.appTheme,
                    onSave: {
                        showFullScreenComposer = false
                        viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
                        appState.currentTab = .moments
                    }
                )
            }
            .onAppear {
                if viewModel.currentPrompt == nil {
                    viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
                }
            }
            .onChange(of: appState.personaMode) { _, newValue in
                viewModel.loadPrompt(persona: newValue, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
            }
            .onChange(of: appState.activeWritingStyle.id) { _, _ in
                viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
            }
            .onChange(of: scenarioLanguage) { _, newValue in
                viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: newValue)
            }
        }
    }

    // MARK: - Components

    private var privacyBadge: some View {
        HStack(spacing: 6) {
            Image(systemName: "lock.shield.fill")
                .font(.caption)
            Text(
                ls(
                    "Private on this iPhone",
                    "이 iPhone 안에서만 보관",
                    "Privé sur cet iPhone",
                    "Privado en este iPhone",
                    "Privato su questo iPhone",
                    "仅保存在这部 iPhone 上",
                    "सिर्फ इस iPhone पर निजी",
                    "このiPhone内だけで保管"
                )
            )
                .font(.caption.weight(.medium))
        }
        .foregroundStyle(.green)
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(palette.surface)
        .overlay(Capsule().stroke(palette.divider, lineWidth: 1))
        .clipShape(Capsule())
    }

    private var promptCard: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Image(systemName: appState.activeWritingStyle.isBuiltIn ? appState.personaMode.icon : "pencil.and.outline")
                    .foregroundStyle(appState.personaMode.color)
                VStack(alignment: .leading, spacing: 2) {
                    Text(appState.activeWritingStyle.localizedDisplayName)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(palette.mutedText)
                    if let homeTitle = appState.activeWritingStyle.localizedHomeTitle {
                        Text(homeTitle)
                            .font(.caption2)
                            .foregroundStyle(palette.mutedText)
                    } else {
                        Text(appState.personaMode.tagline)
                            .font(.caption2)
                            .foregroundStyle(palette.mutedText)
                    }
                }
                Spacer()
            }

            if viewModel.isLoading {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else if let prompt = viewModel.currentPrompt {
                Text(prompt.primaryPrompt)
                    .font(.title3.weight(.medium))
                    .lineSpacing(4)
            }

            HStack {
                Button {
                    viewModel.refreshPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
                } label: {
                    Label(
                        ls("Refresh", "새로고침", "Actualiser", "Actualizar", "Aggiorna", "刷新", "रीफ्रेश", "更新"),
                        systemImage: "arrow.clockwise"
                    )
                        .font(.subheadline)
                }

                Spacer()

                Text("\(viewModel.refreshCount)/\(viewModel.refreshTotalCount)")
                    .font(.caption2)
                    .foregroundStyle(palette.mutedText)
            }
        }
        .padding(20)
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
    }

    private func followUpCard(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(ls("Go deeper", "더 깊게", "Aller plus loin", "Profundizar", "Approfondisci", "深入一些", "और गहराई में", "さらに深める"))
                .font(.caption.weight(.semibold))
                .foregroundStyle(palette.mutedText)
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.primary)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(palette.surface)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(palette.divider, lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private var writeButton: some View {
        let writeLabel = localizedNewEntryLabel(appState.activeWritingStyle.localizedEntryLabelSingular)
        return Button {
            if appState.activeWritingStyle.id == WritingStyleProfile.BuiltInID.aiWriter {
                showAIWriterComposer = true
            } else {
                showFullScreenComposer = true
            }
        } label: {
            Label(writeLabel, systemImage: "pencil.line")
                .font(.headline)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.accentColor)
                .foregroundStyle(.white)
                .clipShape(RoundedRectangle(cornerRadius: 14))
        }
        .accessibilityLabel(writeLabel)
        .accessibilityHint(
            ls(
                "Open editor to write a new entry.",
                "새 항목 작성을 위해 에디터를 엽니다.",
                "Ouvrir l’éditeur pour écrire une nouvelle entrée.",
                "Abre el editor para escribir una nueva entrada.",
                "Apri l’editor per scrivere una nuova voce.",
                "打开编辑器来写一条新内容。",
                "नई प्रविष्टि लिखने के लिए संपादक खोलें।",
                "新しい記録を書くためにエディタを開きます。"
            )
        )
    }

    private var personaPicker: some View {
        let builtIns = appState.writingStyles.filter { $0.isBuiltIn && !$0.isArchived }
        let customs = appState.writingStyles.filter { !$0.isBuiltIn && !$0.isArchived }

        return Menu {
            if !builtIns.isEmpty {
                Section(ls("Built-in Styles", "기본 스타일", "Styles intégrés", "Estilos integrados", "Stili integrati", "内置风格", "बिल्ट-इन स्टाइल", "内蔵スタイル")) {
                    ForEach(builtIns) { style in
                        styleMenuButton(style)
                    }
                }
            }

            if !customs.isEmpty {
                Section(ls("Custom Styles", "사용자 스타일", "Styles personnalisés", "Estilos personalizados", "Stili personalizzati", "自定义风格", "कस्टम स्टाइल", "カスタムスタイル")) {
                    ForEach(customs) { style in
                        styleMenuButton(style)
                    }
                }
            }
        } label: {
            Image(systemName: appState.activeWritingStyle.isBuiltIn ? appState.personaMode.icon : "pencil.and.outline")
                .foregroundStyle(appState.personaMode.color)
        }
    }

    private func styleMenuButton(_ style: WritingStyleProfile) -> some View {
        Button {
            appState.setActiveWritingStyle(style)
            viewModel.loadPrompt(
                persona: style.basePersona,
                styleProfile: style,
                language: scenarioLanguage
            )
        } label: {
            HStack {
                Label(style.localizedDisplayName, systemImage: style.isBuiltIn ? style.basePersona.icon : "pencil.and.outline")
                if appState.activeWritingStyle.id == style.id {
                    Spacer()
                    Image(systemName: "checkmark")
                }
            }
        }
        .tint(style.basePersona.color)
    }

    private func handleComposerClosed() {
        viewModel.loadPrompt(persona: appState.personaMode, styleProfile: appState.activeWritingStyle, language: scenarioLanguage)
    }

    private func localizedNewEntryLabel(_ entryLabel: String) -> String {
        L(
            scenarioLanguage,
            "New \(entryLabel)",
            "\(entryLabel) 작성",
            "Nouveau \(entryLabel)",
            "Nuevo \(entryLabel)",
            "Nuovo \(entryLabel)",
            "新建\(entryLabel)",
            "नया \(entryLabel)",
            "新しい\(entryLabel)"
        )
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
        L(scenarioLanguage, english, korean, french, spanish, italian, chinese, hindi, japanese)
    }
}
