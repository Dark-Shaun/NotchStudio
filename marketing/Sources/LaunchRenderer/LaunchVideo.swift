import AppKit
import SwiftUI

/// The launch video: 45 seconds, 1920 × 1080, 30 fps, silent (captions tell the story).
@MainActor
enum LaunchVideo {
    static let fps: Int32 = 30
    static let duration = 45.0
    static let pixelScale: CGFloat = 1.5

    static func render(to url: URL) async throws {
        let editor = EditorScene.prepare()
        let icon = Stills.appIcon()
        let size = CGSize(width: Brand.canvas.width * pixelScale, height: Brand.canvas.height * pixelScale)
        let writer = try VideoWriter(url: url, size: size, fps: fps, bitRate: 4_000_000)
        let frames = Int(duration * Double(fps))
        for index in 0..<frames {
            try autoreleasepool {
                let time = Double(index) / Double(fps)
                guard
                    let image = Rendering.image(
                        frame(at: time, editor: editor, icon: icon),
                        size: Brand.canvas,
                        scale: pixelScale
                    )
                else { throw CocoaError(.fileWriteUnknown) }
                try writer.append(image)
            }
            if index % 150 == 0 { print("frame \(index)/\(frames)") }
        }
        try await writer.finish()
        if let poster = Rendering.image(
            frame(at: 13, editor: editor, icon: icon),
            size: Brand.canvas,
            scale: pixelScale
        ) {
            try Rendering.writeJPEG(poster, to: url.deletingPathExtension().appendingPathExtension("jpg"))
        }
    }

    /// Frames from every scene, for checking without rendering the whole video.
    static func previewFrames(into folder: URL) throws {
        let editor = EditorScene.prepare()
        let icon = Stills.appIcon()
        for time in [1.5, 3.3, 5.5, 8.0, 11.0, 13.6, 16.0, 18.7, 21.2, 23.6, 27.3, 29.0, 31.5, 34.5, 38.6, 42.5] {
            guard let image = Rendering.image(frame(at: time, editor: editor, icon: icon), size: Brand.canvas, scale: 1)
            else { continue }
            try Rendering.writePNG(image, to: folder.appendingPathComponent(String(format: "t%05.1f.png", time)))
        }
    }

    /// One frame of the video.
    static func frame(at t: Double, editor: EditorScene, icon: NSImage?) -> some View {
        ZStack {
            Color.black
            switch t {
            case ..<20: DesktopScenes.opening(t)
            case ..<30: editor.view(at: t - 20)
            case ..<35.5: DesktopScenes.hover(t - 30)
            case ..<40: EndScenes.privacy(t - 35.5)
            default: EndScenes.endCard(t - 40, icon: icon)
            }
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height)
    }
}
