import CoreData
import Foundation
import os

@MainActor
final class TelemetryRepository {
    struct LatencyHistogramSummary: Equatable {
        let eventPrefix: String
        let totalSamples: Int64
        let buckets: [String: Int64]
        let estimatedP95Bucket: String?
    }

    private let persistence: PersistenceController
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "TelemetryRepository")

    nonisolated init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    private var viewContext: NSManagedObjectContext {
        persistence.container.viewContext
    }

    func increment(key: String) {
        let counter = findOrCreate(key: key)
        counter.count += 1
        counter.lastIncrementedAt = Date()
        do {
            try viewContext.save()
        } catch {
            Self.logger.error("Telemetry increment save failed for '\(key)': \(error.localizedDescription)")
        }
    }

    func getCount(key: String) -> Int64 {
        findOrCreate(key: key).count
    }

    func counts(matchingPrefix prefix: String) -> [String: Int64] {
        let request: NSFetchRequest<TelemetryCounter> = TelemetryCounter.fetchRequest()
        request.predicate = NSPredicate(format: "key BEGINSWITH %@", prefix)

        do {
            let rows = try viewContext.fetch(request)
            return rows.reduce(into: [String: Int64]()) { partial, counter in
                guard let key = counter.key else { return }
                partial[key] = counter.count
            }
        } catch {
            Self.logger.error("Telemetry prefix fetch failed for '\(prefix)': \(error.localizedDescription)")
            return [:]
        }
    }

    func scriptLatencySummary(eventPrefix: String) -> LatencyHistogramSummary {
        let orderedBuckets = ["lt100ms", "lt300ms", "lt700ms", "lt1500ms", "ge1500ms"]
        let allCounts = counts(matchingPrefix: eventPrefix + "_")

        var bucketCounts: [String: Int64] = [:]
        for bucket in orderedBuckets {
            let key = "\(eventPrefix)_\(bucket)"
            bucketCounts[bucket] = allCounts[key] ?? 0
        }

        let total = bucketCounts.values.reduce(0, +)
        guard total > 0 else {
            return LatencyHistogramSummary(
                eventPrefix: eventPrefix,
                totalSamples: 0,
                buckets: bucketCounts,
                estimatedP95Bucket: nil
            )
        }

        let cutoff = Double(total) * 0.95
        var cumulative: Double = 0
        var estimated: String?
        for bucket in orderedBuckets {
            cumulative += Double(bucketCounts[bucket] ?? 0)
            if cumulative >= cutoff {
                estimated = bucket
                break
            }
        }

        return LatencyHistogramSummary(
            eventPrefix: eventPrefix,
            totalSamples: total,
            buckets: bucketCounts,
            estimatedP95Bucket: estimated
        )
    }

    private func findOrCreate(key: String) -> TelemetryCounter {
        let request: NSFetchRequest<TelemetryCounter> = TelemetryCounter.fetchRequest()
        request.predicate = NSPredicate(format: "key == %@", key)
        request.fetchLimit = 1

        do {
            if let existing = try viewContext.fetch(request).first {
                return existing
            }
        } catch {
            Self.logger.error("Telemetry fetch failed for '\(key)': \(error.localizedDescription)")
        }

        let counter = TelemetryCounter(context: viewContext)
        counter.key = key
        counter.count = 0
        counter.lastIncrementedAt = Date()
        return counter
    }
}
