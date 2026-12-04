import AppKit
import ImageIO
import SwiftUI
import UniformTypeIdentifiers

/// Turns SwiftUI views into images.
@MainActor
enum Rendering {
    /// Fast path for pure SwiftUI (islands, scenes): `ImageRenderer`.
    static func image(_ view: some View, size: CGSize, scale: CGFloat = 2) -> CGImage? {
        let renderer = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        renderer.scale = scale
        renderer.isOpaque = false
        return renderer.cgImage
    }

    /// Slow path for views with AppKit controls (the editor's colour picker): a real hosting view
    /// drawn offscreen, so controls look like they do in the app.
    static func hostedImage(_ view: some View, size: CGSize, scale: CGFloat = 2) -> CGImage? {
        let host = NSHostingView(rootView: view.frame(width: size.width, height: size.height))
        host.frame = CGRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.borderless], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .aqua)
        host.layoutSubtreeIfNeeded()
        guard
            let rep = NSBitmapImageRep(
                bitmapDataPlanes: nil,
                pixelsWide: Int(size.width * scale),
                pixelsHigh: Int(size.height * scale),
                bitsPerSample: 8,
                samplesPerPixel: 4,
                hasAlpha: true,
                isPlanar: false,
                colorSpaceName: .deviceRGB,
                bytesPerRow: 0,
                bitsPerPixel: 0
            )
        else { return nil }
        rep.size = size
        host.cacheDisplay(in: host.bounds, to: rep)
        return rep.cgImage
    }

    static func writePNG(_ image: CGImage, to url: URL) throws {
        try write(image, to: url, type: .png, options: [:])
    }

    /// For photos-like frames (the video poster), where PNG would be large.
    static func writeJPEG(_ image: CGImage, to url: URL) throws {
        try write(image, to: url, type: .jpeg, options: [kCGImageDestinationLossyCompressionQuality: 0.85])
    }

    private static func write(_ image: CGImage, to url: URL, type: UTType, options: [CFString: Any]) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        guard
            let destination = CGImageDestinationCreateWithURL(
                url as CFURL,
                type.identifier as CFString,
                1,
                nil
            )
        else { throw CocoaError(.fileWriteUnknown) }
        CGImageDestinationAddImage(destination, image, options as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }
}
