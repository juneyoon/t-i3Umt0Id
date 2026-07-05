import CoreData
import os

/// Wraps `NSPersistentContainer`. Declared as `final class` (not struct) so all callers
/// share a single container instance — copying a value type wrapping a reference type
/// would produce misleading semantics.
final class PersistenceController {
    static let shared = PersistenceController()

    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "Persistence")

    @MainActor
    static let preview: PersistenceController = {
        let result = PersistenceController(inMemory: true)
        let ctx = result.container.viewContext
        let now = Date()

        for i in 0..<5 {
            let m = LifeMoment(context: ctx)
            m.id = UUID()
            m.createdAt = Calendar.current.date(byAdding: .day, value: -i, to: now)
            m.updatedAt = m.createdAt
            m.content = "Sample moment \(i + 1) — a meaningful reflection about life."
            m.inputMode = "text"
            m.isSoftDeleted = false
            m.embeddingVersion = 1
        }

        do { try ctx.save() } catch {
            logger.error("Preview seed error: \(error.localizedDescription)")
        }
        return result
    }()

    let container: NSPersistentContainer
    private(set) var loadError: Error?

    init(inMemory: Bool = false) {
        container = NSPersistentContainer(name: "TaleUntold")

        if inMemory {
            if let description = container.persistentStoreDescriptions.first {
                description.url = URL(fileURLWithPath: "/dev/null")
            }
        } else {
            if let description = container.persistentStoreDescriptions.first {
                description.setOption(
                    FileProtectionType.completeUntilFirstUserAuthentication as NSObject,
                    forKey: NSPersistentStoreFileProtectionKey
                )
                description.shouldMigrateStoreAutomatically = true
                description.shouldInferMappingModelAutomatically = true
            }
        }

        var capturedError: Error?
        container.loadPersistentStores { _, error in
            if let error {
                Self.logger.critical("Core Data store load error: \(error.localizedDescription)")
                capturedError = error
            }
        }
        self.loadError = capturedError

        container.viewContext.automaticallyMergesChangesFromParent = true
        container.viewContext.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
    }

    var isStoreLoaded: Bool { loadError == nil }

    func newBackgroundContext() -> NSManagedObjectContext {
        let ctx = container.newBackgroundContext()
        ctx.mergePolicy = NSMergeByPropertyObjectTrumpMergePolicy
        return ctx
    }
}
