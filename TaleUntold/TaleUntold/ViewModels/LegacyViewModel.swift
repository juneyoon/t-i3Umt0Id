import SwiftUI

@MainActor
@Observable
final class LegacyViewModel {
    var startDate: Date = Calendar.current.date(byAdding: .month, value: -3, to: Date()) ?? Date()
    var endDate: Date = Date()
    var title: String = "My Legacy"
    var memoirMode: Bool = false
    var previewMarkdown: String = ""
    var exportURL: URL?
    var isGenerating = false
    var showShareSheet = false
    var exportFormat: ExportFormat = .markdown
    var errorMessage: String?

    private let exportService: ExportService
    private let momentRepo: MomentRepository

    enum ExportFormat: String, CaseIterable {
        case markdown = "Markdown"
        case pdf = "PDF"
    }

    init(
        exportService: ExportService,
        momentRepo: MomentRepository
    ) {
        self.exportService = exportService
        self.momentRepo = momentRepo
    }

    convenience init() {
        self.init(exportService: ExportService(), momentRepo: MomentRepository())
    }

    func generatePreview() {
        isGenerating = true
        errorMessage = nil
        
        do {
            let moments = momentRepo.fetchForExport(startDate: startDate, endDate: endDate)
            guard !moments.isEmpty else {
                previewMarkdown = ""
                throw ExportError.noMomentsFound
            }
            
            previewMarkdown = try exportService.generateMarkdown(
                moments: moments,
                title: title,
                memoirMode: memoirMode
            )
        } catch {
            previewMarkdown = ""
            errorMessage = error.localizedDescription
        }
        
        isGenerating = false
    }

    func export() {
        isGenerating = true
        errorMessage = nil

        do {
            switch exportFormat {
            case .markdown:
                exportURL = try exportService.exportMarkdown(
                    startDate: startDate,
                    endDate: endDate,
                    title: title,
                    memoirMode: memoirMode
                )
            case .pdf:
                exportURL = try exportService.exportPDF(
                    startDate: startDate,
                    endDate: endDate,
                    title: title,
                    memoirMode: memoirMode
                )
            }
            showShareSheet = true
        } catch {
            exportURL = nil
            errorMessage = error.localizedDescription
        }

        isGenerating = false
    }
}
