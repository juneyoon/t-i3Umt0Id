import CoreData
import Foundation
import UIKit
import os

/// Persists and retrieves image attachments for a LifeMoment.
///
/// Images are saved as JPEG files in the app's Documents directory.
/// `MediaLink.assetLocalIdentifier` stores the filename (not a PHAsset identifier)
/// so no Photos library write permission is required.
@MainActor
final class MediaLinkRepository {
    private let persistence: PersistenceController
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "MediaLinkRepository")

    nonisolated init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    private var viewContext: NSManagedObjectContext {
        persistence.container.viewContext
    }

    // MARK: - Write

    /// Saves a UIImage as a JPEG file and creates a `MediaLink` attached to `moment`.
    /// Returns the created entity, or nil on failure.
    @discardableResult
    func createLink(for image: UIImage, moment: LifeMoment, filename: String? = nil) -> MediaLink? {
        guard let data = image.jpegData(compressionQuality: 0.85) else {
            Self.logger.error("createLink: JPEG encoding failed")
            return nil
        }

        let resolvedFilename = filename ?? UUID().uuidString + ".jpg"
        guard let url = Self.mediaFileURL(for: resolvedFilename) else { return nil }

        do {
            try data.write(to: url, options: .atomic)
        } catch {
            Self.logger.error("createLink: write failed — \(error.localizedDescription)")
            return nil
        }

        let link = MediaLink(context: viewContext)
        link.id = UUID()
    link.assetLocalIdentifier = resolvedFilename
        link.kind = MediaKind.photo.rawValue
        link.createdAt = Date()
        link.moment = moment

        do {
            try viewContext.save()
        } catch {
            Self.logger.error("createLink: Core Data save failed — \(error.localizedDescription)")
            try? FileManager.default.removeItem(at: url)
            return nil
        }

        return link
    }

    // MARK: - Read

    /// Loads the UIImage for an existing MediaLink. Returns nil if the file is missing.
    func image(for link: MediaLink) -> UIImage? {
        guard let filename = link.assetLocalIdentifier, !filename.isEmpty,
              let url = Self.mediaFileURL(for: filename) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    /// All non-deleted media links for a moment, sorted oldest first.
    func links(for moment: LifeMoment) -> [MediaLink] {
        (moment.mediaLinks as? Set<MediaLink>)?
            .sorted { ($0.createdAt ?? .distantPast) < ($1.createdAt ?? .distantPast) } ?? []
    }

    // MARK: - Delete

    /// Removes the MediaLink entity and deletes the backing JPEG file.
    ///
    /// The entity is persisted first; the file is only removed after the save succeeds.
    /// If the save fails the context is rolled back so no broken reference is left behind.
    func delete(_ link: MediaLink) {
        let fileURL = link.assetLocalIdentifier.flatMap { Self.mediaFileURL(for: $0) }
        viewContext.delete(link)
        do {
            try viewContext.save()
            if let fileURL {
                try? FileManager.default.removeItem(at: fileURL)
            }
        } catch {
            Self.logger.error("delete: Core Data save failed — \(error.localizedDescription)")
            viewContext.rollback()
        }
    }

    // MARK: - Private

    static func mediaFileURL(for filename: String) -> URL? {
        guard let docs = FileManager.default
            .urls(for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let dir = docs.appendingPathComponent("MomentMedia", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            do {
                try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            } catch {
                Self.logger.error("mediaFileURL: failed to create MomentMedia directory — \(error.localizedDescription)")
            }
        }
        return dir.appendingPathComponent(filename)
    }
}
