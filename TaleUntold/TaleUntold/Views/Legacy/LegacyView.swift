import SwiftUI

struct LegacyView: View {
    @Bindable var appState: AppState
    @State private var viewModel = LegacyViewModel()

    private var language: ScenarioLanguage {
        appState.scenarioLanguage
    }

    var body: some View {
        NavigationStack {
            Form {
                Section(ls("Date Range", "기간", "Plage de dates", "Rango de fechas", "Intervallo date", "日期范围", "तिथि सीमा", "日付範囲")) {
                    DatePicker(ls("From", "시작", "De", "Desde", "Da", "开始", "से", "開始"), selection: $viewModel.startDate, displayedComponents: .date)
                    DatePicker(ls("To", "종료", "À", "Hasta", "A", "结束", "तक", "終了"), selection: $viewModel.endDate, displayedComponents: .date)
                }

                Section(ls("Options", "옵션", "Options", "Opciones", "Opzioni", "选项", "विकल्प", "オプション")) {
                    TextField(appState.personaMode == .memoir ? ls("Memoir Title", "회고록 제목", "Titre des mémoires", "Título de memorias", "Titolo memorie", "回忆录标题", "संस्मरण शीर्षक", "回想録タイトル") : ls("Title", "제목", "Titre", "Título", "Titolo", "标题", "शीर्षक", "タイトル"), text: $viewModel.title)

                    if appState.personaMode == .memoir {
                        Toggle(ls("Organize as Memoir Chapters", "회고록 장으로 정리", "Organiser en chapitres de mémoires", "Organizar como capítulos de memorias", "Organizza come capitoli di memorie", "按回忆录章节整理", "संस्मरण अध्यायों में व्यवस्थित करें", "回想録の章として整理"), isOn: $viewModel.memoirMode)
                    }

                    Picker(ls("Format", "형식", "Format", "Formato", "Formato", "格式", "फॉर्मेट", "形式"), selection: $viewModel.exportFormat) {
                        ForEach(LegacyViewModel.ExportFormat.allCases, id: \.self) { format in
                            Text(format == .markdown ? ls("Markdown", "마크다운", "Markdown", "Markdown", "Markdown", "Markdown", "Markdown", "Markdown") : ls("PDF", "PDF", "PDF", "PDF", "PDF", "PDF", "PDF", "PDF")).tag(format)
                        }
                    }

                    Picker(ls("Language", "언어", "Langue", "Idioma", "Lingua", "语言", "भाषा", "言語"), selection: Binding(
                        get: { appState.scenarioLanguage },
                        set: { appState.setScenarioLanguage($0) }
                    )) {
                        ForEach(ScenarioLanguage.allCases) { language in
                            Text(language.displayName).tag(language)
                        }
                    }
                }

                Section {
                    Button {
                        viewModel.generatePreview()
                    } label: {
                        Label(ls("Generate Preview", "미리보기 생성", "Générer un aperçu", "Generar vista previa", "Genera anteprima", "生成预览", "पूर्वावलोकन बनाएं", "プレビューを生成"), systemImage: "doc.text.magnifyingglass")
                    }

                    Button {
                        viewModel.export()
                    } label: {
                        Label(ls("Export", "내보내기", "Exporter", "Exportar", "Esporta", "导出", "निर्यात करें", "書き出す"), systemImage: "square.and.arrow.up")
                    }
                    .disabled(viewModel.isGenerating)
                }

                if !viewModel.previewMarkdown.isEmpty {
                    Section(ls("Preview", "미리보기", "Aperçu", "Vista previa", "Anteprima", "预览", "पूर्वावलोकन", "プレビュー")) {
                        Text(viewModel.previewMarkdown)
                            .font(.system(.caption, design: .monospaced))
                            .foregroundStyle(.secondary)
                            .lineLimit(20)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
            }
            .navigationTitle(ls("Legacy", "레거시", "Héritage", "Legado", "Eredità", "传承", "विरासत", "レガシー"))
            .overlay {
                if viewModel.isGenerating {
                    ProgressView(ls("Processing...", "처리 중...", "Traitement...", "Procesando...", "Elaborazione...", "处理中...", "प्रोसेस हो रहा है...", "処理中..."))
                        .padding()
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .sheet(isPresented: $viewModel.showShareSheet) {
                if let url = viewModel.exportURL {
                    ShareSheet(items: [url])
                }
            }
            .alert(ls("Export Error", "내보내기 오류", "Erreur d’export", "Error de exportación", "Errore di esportazione", "导出错误", "निर्यात त्रुटि", "書き出しエラー"), isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )) {
                Button(ls("OK", "확인", "OK", "OK", "OK", "确定", "ठीक है", "OK"), role: .cancel) {}
            } message: {
                Text(viewModel.errorMessage ?? ls("An unknown error occurred.", "알 수 없는 오류가 발생했습니다.", "Une erreur inconnue s’est produite.", "Ocurrió un error desconocido.", "Si è verificato un errore sconosciuto.", "发生了未知错误。", "एक अज्ञात त्रुटि हुई।", "不明なエラーが発生しました。"))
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

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
