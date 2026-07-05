import SwiftUI
import CoreData

struct MomentsView: View {
    let theme: AppTheme
    @Bindable var appState: AppState

    @Environment(\.managedObjectContext) private var viewContext

    private var momentsRequest: FetchRequest<LifeMoment>

    init(theme: AppTheme, appState: AppState) {
        self.theme = theme
        self.appState = appState
        
        let predicate = NSPredicate(format: "isSoftDeleted == NO AND writingStyleID == %@", appState.activeWritingStyle.id as CVarArg)
        self.momentsRequest = FetchRequest<LifeMoment>(
            entity: LifeMoment.entity(),
            sortDescriptors: [NSSortDescriptor(keyPath: \LifeMoment.createdAt, ascending: false)],
            predicate: predicate,
            animation: .default
        )
    }

    private var moments: FetchedResults<LifeMoment> {
        momentsRequest.wrappedValue
    }

    @State private var selectedAIWriterMoment: LifeMoment?
    @State private var selectedFullScreenMoment: LifeMoment?
    @State private var deleteError: String?

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            Group {
                if moments.isEmpty {
                    emptyState
                } else {
                    momentsList
                }
            }
            .navigationTitle(appState.activeWritingStyle.localizedDisplayName)
            .fullScreenCover(item: $selectedAIWriterMoment) { moment in
                let style = appState.writingStyles.first(where: { $0.id == moment.writingStyleID })
                MomentDetailView(moment: moment, theme: theme, styleProfile: style, presentationMode: .modal)
            }
            .fullScreenCover(item: $selectedFullScreenMoment) { moment in
                let style = appState.writingStyles.first(where: { $0.id == moment.writingStyleID })
                MomentDetailView(moment: moment, theme: theme, styleProfile: style, presentationMode: .modal)
            }
            .alert(ls("Error", "오류", "Erreur", "Error", "Errore", "错误", "त्रुटि", "エラー"), isPresented: Binding(
                get: { deleteError != nil },
                set: { if !$0 { deleteError = nil } }
            )) {
                Button(ls("OK", "확인", "OK", "OK", "OK", "确定", "ठीक है", "OK"), role: .cancel) {}
            } message: {
                Text(deleteError ?? ls("An unknown error occurred.", "알 수 없는 오류가 발생했습니다.", "Une erreur inconnue s’est produite.", "Ocurrió un error desconocido.", "Si è verificato un errore sconosciuto.", "发生了未知错误。", "एक अज्ञात त्रुटि हुई।", "不明なエラーが発生しました。"))
            }
        }
    }

    private var momentsList: some View {
        List {
            ForEach(moments) { moment in
                MomentRow(moment: moment, customStyle: appState.activeWritingStyle)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        if moment.writingStyleID == WritingStyleProfile.BuiltInID.aiWriter {
                            selectedAIWriterMoment = moment
                        } else {
                            selectedFullScreenMoment = moment
                        }
                    }
            }
            .onDelete(perform: softDelete)
        }
        .listStyle(.plain)
    }

    private var emptyState: some View {
        VStack(spacing: 16) {
            Image(systemName: "text.book.closed")
                .font(.system(size: 48))
                .foregroundStyle(.tertiary)
            Text(ls("No moments yet", "아직 기록이 없습니다", "Aucun moment pour l’instant", "Aún no hay momentos", "Nessun momento per ora", "还没有记录", "अभी तक कोई पल नहीं", "まだ記録がありません"))
                .font(.title3.weight(.medium))
            Text(ls("Start writing from Home to capture your first memory.", "홈에서 글쓰기를 시작해 첫 기억을 남겨보세요.", "Commencez à écrire depuis l’accueil pour garder votre premier souvenir.", "Empieza a escribir desde Inicio para guardar tu primer recuerdo.", "Inizia a scrivere dalla Home per custodire il tuo primo ricordo.", "从首页开始写下你的第一段回忆。", "होम से लिखना शुरू करें और अपनी पहली याद सहेजें।", "ホームから書き始めて、最初の思い出を残しましょう。"))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
        }
    }

    private func softDelete(at offsets: IndexSet) {
        let repo = MomentRepository()
        for index in offsets {
            do {
                try repo.softDelete(moments[index])
            } catch {
                deleteError = error.localizedDescription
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

struct MomentRow: View {
    @ObservedObject var moment: LifeMoment
    var customStyle: WritingStyleProfile? = nil

    private var language: ScenarioLanguage {
        AppLanguageStore.current
    }

    private var resolvedPersona: PersonaMode? {
        moment.persona.flatMap { PersonaMode(rawValue: $0) }
    }

    private var iconName: String {
        customStyle?.isBuiltIn == false ? "pencil.and.outline" : (resolvedPersona?.icon ?? "doc.text")
    }

    private var iconColor: Color {
        resolvedPersona?.color ?? .secondary
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Image(systemName: iconName)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(iconColor)
                    .accessibilityLabel(resolvedPersona?.displayName ?? L(language, "Moment", "기록", "Moment", "Momento", "Momento", "记录", "पल", "記録"))
                
                if let title = moment.title, !title.isEmpty {
                    Text(title)
                        .font(.headline)
                        .lineLimit(1)
                }
                Spacer()
                Text(moment.createdAt ?? Date(), style: .date)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Text(InlineImageContent.strippingTokens(from: moment.content ?? ""))
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .padding(.vertical, 4)
    }
}
