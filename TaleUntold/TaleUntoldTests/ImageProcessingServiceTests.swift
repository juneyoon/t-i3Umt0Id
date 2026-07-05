import Foundation
import Testing
import UIKit
@testable import TaleUntold

struct ImageProcessingServiceTests {
    @Test func prepareDisplayImageDownsamplesLargeFile() throws {
        let size = CGSize(width: 2400, height: 1800)
        let image = UIGraphicsImageRenderer(size: size).image { context in
            UIColor.blue.setFill()
            context.fill(CGRect(origin: .zero, size: size))
        }
        let data = try #require(image.jpegData(compressionQuality: 0.9))

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(UUID().uuidString)
            .appendingPathExtension("jpg")
        try data.write(to: url)
        defer { try? FileManager.default.removeItem(at: url) }

        let thumbnail = try #require(
            ImageProcessingService.prepareDisplayImage(fromFileAt: url, maxPixelSize: 240)
        )

        #expect(max(thumbnail.size.width, thumbnail.size.height) <= 240)
    }
}