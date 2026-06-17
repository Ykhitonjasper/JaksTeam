import Foundation
import UIKit

enum PhotoComparisonEngine {
    static func similarity(before: Data?, after: Data?) -> Double {
        guard let before, let after,
              let beforeImage = UIImage(data: before),
              let afterImage = UIImage(data: after),
              let beforeFingerprint = fingerprint(for: beforeImage),
              let afterFingerprint = fingerprint(for: afterImage) else {
            return 0
        }

        let distance = zip(beforeFingerprint, afterFingerprint)
            .map { abs($0 - $1) }
            .reduce(0, +) / Double(beforeFingerprint.count)

        return max(0, min(1, 1 - distance))
    }

    private static func fingerprint(for image: UIImage) -> [Double]? {
        let size = CGSize(width: 8, height: 8)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        let resized = renderer.image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        guard let cgImage = resized.cgImage else { return nil }

        let width = cgImage.width
        let height = cgImage.height
        let bytesPerPixel = 4
        let bytesPerRow = bytesPerPixel * width
        var pixels = [UInt8](repeating: 0, count: height * bytesPerRow)

        guard let context = CGContext(
            data: &pixels,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }

        context.draw(cgImage, in: CGRect(x: 0, y: 0, width: width, height: height))
        return stride(from: 0, to: pixels.count, by: 4).map { index in
            Double(pixels[index]) / 255
        }
    }
}
