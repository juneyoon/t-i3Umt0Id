import CoreData
import Foundation
import os

@MainActor
final class MomentRepository {
    private let persistence: PersistenceController
    private let telemetry: TelemetryRepository
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "MomentRepository")

    nonisolated init(
        persistence: PersistenceController = .shared,
        telemetry: TelemetryRepository? = nil
    ) {
        self.persistence = persistence
        self.telemetry = telemetry ?? TelemetryRepository(persistence: persistence)
    }

    private var viewContext: NSManagedObjectContext {
        persistence.container.viewContext
    }

    // MARK: - Create

    @discardableResult
    func create(
        content: String,
        title: String? = nil,
        inputMode: InputMode = .text,
        sourceContext: String? = nil,
        persona: String? = nil,
        writingStyleID: UUID? = nil,
        writingStyleName: String? = nil,
        allowEmptyContent: Bool = false
    ) throws -> LifeMoment {
        let trimmedContent = content.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedTitle = title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        
        guard allowEmptyContent || !trimmedContent.isEmpty || !trimmedTitle.isEmpty else {
            throw RepositoryError.validationFailed("Entry must have either a title or content")
        }

        let ctx = viewContext
        let moment = LifeMoment(context: ctx)
        moment.id = UUID()
        moment.createdAt = Date()
        moment.updatedAt = moment.createdAt
        moment.content = content
        moment.title = title.flatMap { $0.prefix(120).isEmpty ? nil : String($0.prefix(120)) }
        moment.inputMode = inputMode.rawValue
        moment.sourceContext = sourceContext
        moment.persona = persona
        moment.writingStyleID = writingStyleID
        moment.writingStyleName = writingStyleName
        moment.isSoftDeleted = false
        moment.embeddingVersion = 1

        try ctx.save()
        telemetry.increment(key: "entry_saved")
        return moment
    }

    // MARK: - Read

    func fetchTimeline(limit: Int = 50, offset: Int = 0) -> [LifeMoment] {
        let request: NSFetchRequest<LifeMoment> = LifeMoment.fetchRequest()
        request.predicate = NSPredicate(format: "isSoftDeleted == NO")
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: false)]
        request.fetchLimit = limit
        request.fetchOffset = offset
        do {
            return try viewContext.fetch(request)
        } catch {
            Self.logger.error("fetchTimeline failed: \(error.localizedDescription)")
            return []
        }
    }

    func fetch(by id: UUID) -> LifeMoment? {
        let request: NSFetchRequest<LifeMoment> = LifeMoment.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        do {
            return try viewContext.fetch(request).first
        } catch {
            Self.logger.error("fetch(by:) failed: \(error.localizedDescription)")
            return nil
        }
    }

    func fetchRetrievalCandidates(
        modelId: String,
        dimension: Int32,
        embeddingVersion: Int16,
        monthsBack: Int = 24
    ) -> [LifeMoment] {
        let cutoff = Calendar.current.date(byAdding: .month, value: -monthsBack, to: Date()) ?? Date()
        let request: NSFetchRequest<LifeMoment> = LifeMoment.fetchRequest()
        request.predicate = NSPredicate(
            format: "isSoftDeleted == NO AND embedding != nil AND createdAt >= %@ AND embedding.modelId == %@ AND embedding.dimension == %d AND embeddingVersion == %d",
            cutoff as NSDate, modelId, dimension, embeddingVersion
        )
        request.relationshipKeyPathsForPrefetching = ["embedding"]
        do {
            return try viewContext.fetch(request)
        } catch {
            Self.logger.error("fetchRetrievalCandidates failed: \(error.localizedDescription)")
            return []
        }
    }

    func fetchForExport(startDate: Date, endDate: Date) -> [LifeMoment] {
        let request: NSFetchRequest<LifeMoment> = LifeMoment.fetchRequest()
        request.predicate = NSPredicate(
            format: "isSoftDeleted == NO AND createdAt >= %@ AND createdAt <= %@",
            startDate as NSDate, endDate as NSDate
        )
        request.sortDescriptors = [NSSortDescriptor(key: "createdAt", ascending: true)]
        request.relationshipKeyPathsForPrefetching = ["mediaLinks"]
        do {
            return try viewContext.fetch(request)
        } catch {
            Self.logger.error("fetchForExport failed: \(error.localizedDescription)")
            return []
        }
    }

    func count() -> Int {
        let request: NSFetchRequest<LifeMoment> = LifeMoment.fetchRequest()
        request.predicate = NSPredicate(format: "isSoftDeleted == NO")
        do {
            return try viewContext.count(for: request)
        } catch {
            Self.logger.error("count failed: \(error.localizedDescription)")
            return 0
        }
    }

    // MARK: - Update

    func update(_ moment: LifeMoment, content: String? = nil, title: String? = nil) throws {
        let newContent = content ?? moment.content ?? ""
        let newTitle = title ?? moment.title ?? ""
        
        guard !newContent.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || 
              !newTitle.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw RepositoryError.validationFailed("Entry must have either a title or content")
        }
        
        if let content = content {
            moment.content = content
        }
        if let title = title {
            let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
            moment.title = trimmed.isEmpty ? nil : String(trimmed.prefix(120))
        }
        moment.updatedAt = Date()
        try viewContext.save()
    }

    // MARK: - Soft Delete

    func softDelete(_ moment: LifeMoment) throws {
        moment.isSoftDeleted = true
        moment.updatedAt = Date()
        try viewContext.save()
    }

    // MARK: - Delete All

    func deleteAll() throws {
        let entityNames = ["LifeMoment", "MemoryEmbedding", "MediaLink", "PromptRecord", "TelemetryCounter", "AppSetting"]
        let bgCtx = persistence.newBackgroundContext()
        let mainCtx = viewContext // capture @MainActor reference before entering performAndWait
        var thrownError: Error?
        bgCtx.performAndWait {
            for entityName in entityNames {
                let fetchRequest = NSFetchRequest<NSFetchRequestResult>(entityName: entityName)
                let batchDelete = NSBatchDeleteRequest(fetchRequest: fetchRequest)
                batchDelete.resultType = .resultTypeObjectIDs
                do {
                    let result = try bgCtx.execute(batchDelete) as? NSBatchDeleteResult
                    if let objectIDs = result?.result as? [NSManagedObjectID] {
                        let changes = [NSDeletedObjectsKey: objectIDs]
                        NSManagedObjectContext.mergeChanges(fromRemoteContextSave: changes, into: [mainCtx])
                    }
                } catch {
                    Self.logger.error("deleteAll failed for \(entityName): \(error.localizedDescription)")
                    thrownError = RepositoryError.deletionFailed("Failed to delete \(entityName): \(error.localizedDescription)")
                    return
                }
            }
        }
        if let error = thrownError { throw error }
        Self.logger.info("All data deleted successfully")
    }
}

enum RepositoryError: LocalizedError {
    case validationFailed(String)
    case deletionFailed(String)
    case saveFailed(String)

    var errorDescription: String? {
        switch self {
        case .validationFailed(let msg): return msg
        case .deletionFailed(let msg): return msg
        case .saveFailed(let msg): return msg
        }
    }
}
