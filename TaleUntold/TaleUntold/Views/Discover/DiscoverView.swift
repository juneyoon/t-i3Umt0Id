import SwiftUI

struct DiscoverView: View {
    @Bindable var appState: AppState
    @State private var viewModel = DiscoverViewModel()
    @State private var selectedAIWriterMoment: LifeMoment?
    @State private var selectedFullScreenMoment: LifeMoment?

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                searchBar

                if !viewModel.hasSearched {
                    allEntriesList
                } else if viewModel.results.isEmpty {
                    emptyResults
                } else {
                    resultsList
                }
            }
            .navigationTitle(ls("Discover", "탐색", "Découvrir", "Descubrir", "Scopri", "发现", "खोज", "見つける"))
            .fullScreenCover(item: $selectedAIWriterMoment) { moment in
                let style = appState.writingStyles.first(where: { $0.id == moment.writingStyleID })
                MomentDetailView(moment: moment, theme: appState.appTheme, styleProfile: style)
            }
            .fullScreenCover(item: $selectedFullScreenMoment) { moment in
                let style = appState.writingStyles.first(where: { $0.id == moment.writingStyleID })
                MomentDetailView(moment: moment, theme: appState.appTheme, styleProfile: style)
            }
            .onAppear {
                viewModel.loadAllMoments()
            }
        }
    }

    // MARK: - Components

    private var allEntriesList: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                suggestedQueriesSection
                
                Divider().padding(.horizontal)
                
                Text(ls("All entries", "모든 기록", "Toutes les entrées", "Todas las entradas", "Tutte le voci", "所有记录", "सभी प्रविष्टियाँ", "すべての記録"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)

                if viewModel.isLoadingAll {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding()
                } else if viewModel.allMoments.isEmpty {
                    Text(ls("No entries found.", "기록을 찾지 못했습니다.", "Aucune entrée trouvée.", "No se encontraron entradas.", "Nessuna voce trovata.", "未找到记录。", "कोई प्रविष्टि नहीं मिली।", "記録が見つかりませんでした。"))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(viewModel.allMoments) { moment in
                            let style = appState.writingStyles.first(where: { $0.id == moment.writingStyleID })
                            MomentRow(moment: moment, customStyle: style)
                                .padding()
                                .background(Color(.secondarySystemBackground))
                                .clipShape(RoundedRectangle(cornerRadius: 12))
                                .contentShape(Rectangle())
                                .onTapGesture {
                                    if moment.writingStyleID == WritingStyleProfile.BuiltInID.aiWriter {
                                        selectedAIWriterMoment = moment
                                    } else {
                                        selectedFullScreenMoment = moment
                                    }
                                }
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.top, 8)
        }
    }

    private var searchBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                TextField(ls("Search by memory, theme, or feeling", "기억, 주제, 감정으로 검색", "Rechercher par souvenir, thème ou émotion", "Buscar por recuerdo, tema o emoción", "Cerca per ricordo, tema o emozione", "按记忆、主题或感受搜索", "याद, विषय या भावना से खोजें", "記憶・テーマ・気持ちで検索"), text: $viewModel.query)
                    .textInputAutocapitalization(.never)
                    .onSubmit { Task { await viewModel.search() } }

                if !viewModel.query.isEmpty {
                    Button {
                        viewModel.query = ""
                        viewModel.results = []
                        viewModel.hasSearched = false
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.tertiary)
                    }
                }
            }
            .padding(12)
            .background(Color(.secondarySystemBackground))
            .clipShape(RoundedRectangle(cornerRadius: 12))

            if viewModel.isSearching {
                ProgressView()
            }
        }
        .padding()
    }

    private var suggestedQueriesSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text(ls("Suggested queries", "추천 검색어", "Requêtes suggérées", "Consultas sugeridas", "Ricerche suggerite", "推荐查询", "सुझावित खोज어", "おすすめ検索"))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            ForEach(viewModel.suggestedQueries(for: appState.personaMode), id: \.self) { suggestion in
                Button {
                    viewModel.query = suggestion
                    Task { await viewModel.search() }
                } label: {
                    HStack {
                        Image(systemName: "sparkle")
                            .foregroundStyle(Color.accentColor)
                        Text(suggestion)
                            .font(.subheadline)
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundStyle(.tertiary)
                    }
                    .padding()
                    .background(Color(.secondarySystemBackground))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                .padding(.horizontal)
            }
        }
    }

    private var emptyResults: some View {
        VStack(spacing: 16) {
            Spacer()
            Image(systemName: "magnifyingglass")
                .font(.system(size: 40))
                .foregroundStyle(.tertiary)
            Text(ls("No strong matches found", "강한 일치 항목이 없습니다", "Aucune correspondance forte trouvée", "No se encontraron coincidencias claras", "Nessuna corrispondenza forte trovata", "没有找到高相关结果", "कोई मजबूत मिलान नहीं मिला", "強い一致は見つかりませんでした"))
                .font(.headline)
            Text(ls("Try a different query or add more entries to build your memory graph.", "다른 검색어를 시도하거나 기록을 더 추가해 보세요.", "Essayez une autre requête ou ajoutez plus d’entrées pour enrichir votre mémoire.", "Prueba otra búsqueda o añade más entradas para construir tu mapa de recuerdos.", "Prova un’altra ricerca o aggiungi più note per arricchire la tua memoria.", "试试别的搜索词，或添加更多记录来建立你的记忆图谱。", "कोई दूसरी खोज आज़माएँ या अपनी मेमोरी ग्राफ़ के लिए और प्रविष्टियाँ जोड़ें।", "別の検索語を試すか、記録を増やして記憶のつながりを育てましょう。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            Spacer()
        }
    }

    private var resultsList: some View {
        List {
            ForEach(Array(viewModel.results.enumerated()), id: \.offset) { _, result in
                let style = appState.writingStyles.first(where: { $0.id == result.moment.writingStyleID })
                ResultCard(result: result, customStyle: style)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if result.moment.writingStyleID == WritingStyleProfile.BuiltInID.aiWriter {
                            selectedAIWriterMoment = result.moment
                        } else {
                            selectedFullScreenMoment = result.moment
                        }
                    }
            }
        }
        .listStyle(.plain)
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

struct ResultCard: View {
    let result: RetrievalResult
    var customStyle: WritingStyleProfile? = nil

    private var resolvedPersona: PersonaMode? {
        result.moment.persona.flatMap { PersonaMode(rawValue: $0) }
    }

    private var iconName: String {
        customStyle?.isBuiltIn == false ? "pencil.and.outline" : (resolvedPersona?.icon ?? "doc.text")
    }

    private var iconColor: Color {
        resolvedPersona?.color ?? .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: iconName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(iconColor)

                if let title = result.moment.title, !title.isEmpty {
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                }
                Spacer()
                Text(result.moment.createdAt ?? Date(), style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(InlineImageContent.strippingTokens(from: result.moment.content ?? ""))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(3)

            HStack(spacing: 6) {
                Image(systemName: reasonIcon)
                    .font(.caption2)
                    .foregroundStyle(Color.accentColor)
                Text(result.reason.text)
                    .font(.caption)
                    .foregroundStyle(Color.accentColor)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(Color.accentColor.opacity(0.1))
            .clipShape(Capsule())
        }
        .padding(.vertical, 4)
    }

    private var reasonIcon: String {
        switch result.reason.type {
        case .theme: return "sparkles"
        case .time: return "clock"
        case .phraseOverlap: return "text.magnifyingglass"
        case .mixed: return "arrow.triangle.merge"
        }
    }
}
