import CoreGraphics
import Foundation
import ImageIO
import SwiftUI
import Testing
import UniformTypeIdentifiers

/// Minimal image snapshot testing on top of Swift Testing.
///
/// Renders a SwiftUI view with `ImageRenderer` and compares it pixel by pixel with a
/// reference PNG in `__Snapshots__/` next to the test file.
/// - Missing reference: the image is recorded and the test **fails**, so a new snapshot is
///   never accepted silently. Review the PNG, then rerun.
/// - Re-record everything: run with `SNAPSHOT_RECORD=1`.
/// - On mismatch, the actual image is written to a temp folder and its path is reported.
///
/// We don't use pointfreeco/swift-snapshot-testing because it imports XCTest, which isn't
/// available with Command Line Tools only (see AGENTS.md §6).
@MainActor
enum Snapshot {
    /// Scale factor for rendering: matches Retina displays.
    static let renderScale: CGFloat = 2
    /// A pixel counts as different when any channel differs by more than this (0–255).
    static let channelTolerance = 8
    /// The test fails when more than this fraction of pixels differ.
    static let maxDifferingFraction = 0.001

    static func assertMatches(
        _ view: some View,
        size: CGSize,
        named name: String,
        filePath: String = #filePath,
        sourceLocation: SourceLocation = #_sourceLocation
    ) {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = renderScale
        guard let actual = renderer.cgImage else {
            Issue.record("ImageRenderer produced no image for \(name)", sourceLocation: sourceLocation)
            return
        }

        let referenceURL = URL(fileURLWithPath: filePath)
            .deletingLastPathComponent()
            .appendingPathComponent("__Snapshots__")
            .appendingPathComponent("\(name).png")
        let shouldRecord = ProcessInfo.processInfo.environment["SNAPSHOT_RECORD"] == "1"

        guard !shouldRecord, let reference = loadPNG(at: referenceURL) else {
            writePNG(actual, to: referenceURL)
            Issue.record(
                "Recorded snapshot \(name). Review \(referenceURL.path), then rerun.",
                sourceLocation: sourceLocation
            )
            return
        }

        if let failure = difference(actual, reference) {
            let failureURL = FileManager.default.temporaryDirectory
                .appendingPathComponent("NotchStudioSnapshots")
                .appendingPathComponent("\(name).actual.png")
            writePNG(actual, to: failureURL)
            Issue.record(
                "Snapshot \(name) differs: \(failure). Actual: \(failureURL.path)",
                sourceLocation: sourceLocation
            )
        }
    }

    /// Describes how the images differ, or returns `nil` when they match within tolerance.
    private static func difference(_ lhs: CGImage, _ rhs: CGImage) -> String? {
        guard lhs.width == rhs.width, lhs.height == rhs.height else {
            return "size \(lhs.width)×\(lhs.height) vs reference \(rhs.width)×\(rhs.height)"
        }
        guard let left = rgbaBytes(lhs), let right = rgbaBytes(rhs) else {
            return "could not decode pixels"
        }
        var differing = 0
        for pixel in stride(from: 0, to: left.count, by: 4) {
            for channel in 0..<4 where abs(Int(left[pixel + channel]) - Int(right[pixel + channel])) > channelTolerance
            {
                differing += 1
                break
            }
        }
        let fraction = Double(differing) / Double(lhs.width * lhs.height)
        guard fraction > maxDifferingFraction else { return nil }
        return String(format: "%.2f%% of pixels differ (limit %.2f%%)", fraction * 100, maxDifferingFraction * 100)
    }

    /// Draws an image into a known RGBA8 sRGB buffer so the comparison ignores encoding.
    private static func rgbaBytes(_ image: CGImage) -> [UInt8]? {
        let bytesPerRow = image.width * 4
        var bytes = [UInt8](repeating: 0, count: bytesPerRow * image.height)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = bytes.withUnsafeMutableBytes { buffer -> Bool in
            guard
                let context = CGContext(
                    data: buffer.baseAddress,
                    width: image.width,
                    height: image.height,
                    bitsPerComponent: 8,
                    bytesPerRow: bytesPerRow,
                    space: space,
                    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
                )
            else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
            return true
        }
        return drawn ? bytes : nil
    }

    private static func loadPNG(at url: URL) -> CGImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }

    private static func writePNG(_ image: CGImage, to url: URL) {
        try? FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard
            let destination = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil)
        else { return }
        CGImageDestinationAddImage(destination, image, nil)
        CGImageDestinationFinalize(destination)
    }
}
