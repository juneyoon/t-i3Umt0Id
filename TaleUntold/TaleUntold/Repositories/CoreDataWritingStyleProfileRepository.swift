import CoreData
import Foundation
import os

@MainActor
final class CoreDataWritingStyleProfileRepository: WritingStyleProfileRepository {
    private let persistence: PersistenceController
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "WritingStyleProfileRepository")
    private static let customProfileLimit = 10

    nonisolated init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    private var viewContext: NSManagedObjectContext {
        persistence.container.viewContext
    }

    // MARK: - Bootstrap

    func bootstrapDefaults() {
        let builtIns: [WritingStyleProfile] = [
            .builtInAIWriter,
            .builtInDiaryKeeper,
            .builtInMemoir
        ]
        for profile in builtIns {
            guard (try? fetchProfile(id: profile.id)) == nil else { continue }
            do {
                try insert(profile)
            } catch {
                Self.logger.error("Failed to bootstrap built-in style '\(profile.displayName)': \(error.localizedDescription)")
            }
        }
    }

    // MARK: - Queries

    func customProfileCount() throws -> Int {
        let request: NSFetchRequest<WritingStyleProfileEntity> = WritingStyleProfileEntity.fetchRequest()
        request.predicate = NSPredicate(format: "isBuiltIn == NO AND isArchived == NO")
        return try viewContext.count(for: request)
    }

    func fetchAllProfiles(includeArchived: Bool) throws -> [WritingStyleProfile] {
        let request: NSFetchRequest<WritingStyleProfileEntity> = WritingStyleProfileEntity.fetchRequest()
        if !includeArchived {
            request.predicate = NSPredicate(format: "isArchived == NO")
        }
        request.sortDescriptors = [
            NSSortDescriptor(key: "isBuiltIn", ascending: false),
            NSSortDescriptor(key: "createdAt", ascending: true)
        ]
        let entities = try viewContext.fetch(request)
        return entities.compactMap { map(entity: $0) }
    }

    func fetchProfile(id: UUID) throws -> WritingStyleProfile? {
        let request: NSFetchRequest<WritingStyleProfileEntity> = WritingStyleProfileEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        guard let entity = try viewContext.fetch(request).first else { return nil }
        return map(entity: entity)
    }

    func saveProfile(_ profile: WritingStyleProfile) throws {
        // Validate
        guard profile.isDisplayNameValid else { throw WritingStyleProfileError.invalidDisplayName }
        guard profile.isEntryLabelSingularValid else { throw WritingStyleProfileError.invalidEntryLabel }
        guard profile.isEntryLabelPluralValid else { throw WritingStyleProfileError.invalidEntryLabel }
        guard profile.isPurposeSummaryValid else { throw WritingStyleProfileError.invalidPurposeSummary }
        guard profile.isHomeTitleValid else { throw WritingStyleProfileError.invalidHomeTitle }

        let request: NSFetchRequest<WritingStyleProfileEntity> = WritingStyleProfileEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", profile.id as CVarArg)
        request.fetchLimit = 1

        let existing = try viewContext.fetch(request).first

        if existing == nil && !profile.isBuiltIn {
            let count = try customProfileCount()
            guard count < Self.customProfileLimit else {
                throw WritingStyleProfileError.limitReached(max: Self.customProfileLimit)
            }
        }

        if let entity = existing {
            guard !entity.isBuiltIn else { throw WritingStyleProfileError.duplicateBuiltInProfile }
            populate(entity: entity, from: profile)
        } else {
            try insert(profile)
            return
        }

        do {
            try viewContext.save()
        } catch {
            viewContext.rollback()
            Self.logger.error("saveProfile failed: \(error.localizedDescription)")
            throw WritingStyleProfileError.persistenceFailure
        }
    }

    func archiveProfile(id: UUID) throws {
        let request: NSFetchRequest<WritingStyleProfileEntity> = WritingStyleProfileEntity.fetchRequest()
        request.predicate = NSPredicate(format: "id == %@", id as CVarArg)
        request.fetchLimit = 1
        guard let entity = try viewContext.fetch(request).first else {
            throw WritingStyleProfileError.profileNotFound
        }
        guard !entity.isBuiltIn else { throw WritingStyleProfileError.duplicateBuiltInProfile }
        entity.isArchived = true
        entity.updatedAt = Date()
        do {
            try viewContext.save()
        } catch {
            viewContext.rollback()
            Self.logger.error("archiveProfile failed: \(error.localizedDescription)")
            throw WritingStyleProfileError.persistenceFailure
        }
    }

    // MARK: - Private helpers

    private func insert(_ profile: WritingStyleProfile) throws {
        let entity = WritingStyleProfileEntity(context: viewContext)
        populate(entity: entity, from: profile)
        do {
            try viewContext.save()
        } catch {
            viewContext.rollback()
            Self.logger.error("insert profile failed: \(error.localizedDescription)")
            throw WritingStyleProfileError.persistenceFailure
        }
    }

    private func populate(entity: WritingStyleProfileEntity, from profile: WritingStyleProfile) {
        entity.id = profile.id
        entity.displayName = profile.displayName
        entity.basePersonaRawValue = profile.basePersona.rawValue
        entity.purposeSummary = profile.purposeSummary
        entity.entryLabelSingular = profile.entryLabelSingular
        entity.entryLabelPlural = profile.entryLabelPlural
        entity.homeTitle = profile.homeTitle
        entity.promptToneRawValue = profile.promptTone.rawValue
        entity.isBuiltIn = profile.isBuiltIn
        entity.isArchived = profile.isArchived
        entity.createdAt = profile.createdAt
        entity.updatedAt = Date()
    }

    private func map(entity: WritingStyleProfileEntity) -> WritingStyleProfile? {
        guard
            let id = entity.id,
            let persona = PersonaMode(rawValue: entity.basePersonaRawValue ?? "diary_keeper"),
            let tone = WritingStyleTone(rawValue: entity.promptToneRawValue ?? "reflective"),
            let createdAt = entity.createdAt,
            let updatedAt = entity.updatedAt
        else {
            Self.logger.warning("Skipping malformed WritingStyleProfileEntity")
            return nil
        }

        return WritingStyleProfile(
            id: id,
            displayName: entity.displayName ?? "",
            basePersona: persona,
            purposeSummary: entity.purposeSummary,
            entryLabelSingular: entity.entryLabelSingular ?? "Entry",
            entryLabelPlural: entity.entryLabelPlural ?? "Entries",
            homeTitle: entity.homeTitle,
            promptTone: tone,
            isBuiltIn: entity.isBuiltIn,
            isArchived: entity.isArchived,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}
