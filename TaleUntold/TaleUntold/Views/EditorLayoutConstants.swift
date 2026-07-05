import CoreFoundation

enum EditorLayoutConstants {
    static let bodyMinHeight: CGFloat = 300
    static let maximumBodyLength = 100_000
    static let approachingBodyLengthThreshold = Int(Double(maximumBodyLength) * 0.9)
}
