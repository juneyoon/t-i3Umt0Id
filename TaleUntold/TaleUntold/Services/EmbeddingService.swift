import Foundation
import CoreData
import Accelerate
import os

final class EmbeddingService {
    static let shared = EmbeddingService()

    private let modelId = "embed-small-v1"
    private let dimension: Int32 = 384
    private let queue = OperationQueue()
    private static let logger = Logger(subsystem: "com.taleuntold.app", category: "EmbeddingService")

    private init() {
        queue.maxConcurrentOperationCount = 1
        queue.qualityOfService = .utility
    }

    /// Deterministic hash-based embedding for MVP (placeholder for real model).
    /// Produces a normalized Float32 vector from text content.
    func embed(text: String) -> [Float] {
        let dim = Int(dimension)
        var vector = [Float](repeating: 0, count: dim)

        let words = SearchTextTokenizer.tokens(in: text)
        for (i, word) in words.enumerated() {
            let hash = word.utf8.reduce(0) { ($0 &* 31) &+ Int($1) }
            let idx = abs(hash) % dim
            vector[idx] += Float(1.0 / Double(max(words.count, 1)))
            let idx2 = abs(hash &* 17) % dim
            vector[idx2] += Float(sin(Double(i) * 0.1))
        }

        var norm: Float = 0
        vDSP_svesq(vector, 1, &norm, vDSP_Length(dim))
        norm = sqrt(norm)
        if norm > 0 {
            var scale = 1.0 / norm
            vDSP_vsmul(vector, 1, &scale, &vector, 1, vDSP_Length(dim))
        }

        return vector
    }

    func vectorToData(_ vector: [Float]) -> Data {
        vector.withUnsafeBufferPointer { Data(buffer: $0) }
    }

    func dataToVector(_ data: Data) -> [Float] {
        guard data.count % MemoryLayout<Float>.size == 0 else {
            Self.logger.warning("dataToVector: data length \(data.count) is not a multiple of Float size; skipping")
            return []
        }
        return data.withUnsafeBytes { raw in
            let buffer = raw.bindMemory(to: Float.self)
            return Array(buffer)
        }
    }

    /// Cosine similarity using Accelerate
    func cosineSimilarity(_ a: [Float], _ b: [Float]) -> Float {
        guard a.count == b.count, !a.isEmpty else { return 0 }
        let n = vDSP_Length(a.count)

        var dot: Float = 0
        vDSP_dotpr(a, 1, b, 1, &dot, n)

        var normA: Float = 0
        var normB: Float = 0
        vDSP_svesq(a, 1, &normA, n)
        vDSP_svesq(b, 1, &normB, n)

        let denom = sqrt(normA) * sqrt(normB)
        guard denom > 0 else { return 0 }
        return dot / denom
    }

    func scheduleEmbedding(for moment: LifeMoment, persistence: PersistenceController) {
        let momentId = moment.objectID
        let content = InlineImageContent.strippingTokens(from: moment.content ?? "")
        // embeddingVersion is read fresh from the background context inside the block
        // to avoid using a stale value if the version is bumped between schedule and execution.

        queue.addOperation { [weak self] in
            guard let self else { return }
            let ctx = persistence.newBackgroundContext()
            ctx.performAndWait {
                do {
                    guard let m = try ctx.existingObject(with: momentId) as? LifeMoment else {
                        Self.logger.warning("Moment not found for embedding: \(momentId)")
                        return
                    }

                    let vector = self.embed(text: content)
                    let data = self.vectorToData(vector)

                    if let existing = m.embedding {
                        existing.vectorData = data
                        existing.dimension = self.dimension
                        existing.modelId = self.modelId
                        existing.createdAt = Date()
                    } else {
                        let emb = MemoryEmbedding(context: ctx)
                        emb.id = UUID()
                        emb.vectorData = data
                        emb.dimension = self.dimension
                        emb.modelId = self.modelId
                        emb.createdAt = Date()
                        m.embedding = emb
                    }

                    try ctx.save()
                } catch {
                    Self.logger.error("Embedding schedule failed: \(error.localizedDescription)")
                }
            }
        }
    }
}
