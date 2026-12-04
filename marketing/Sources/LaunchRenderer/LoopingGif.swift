import ImageIO
import IslandKit
import IslandUI
import SwiftUI
import UniformTypeIdentifiers

/// A short looping GIF of the island for the README and for posts where video doesn't autoplay:
/// the notch, then the island with a ticking timer while each widget is highlighted.
@MainActor
enum LoopingGif {
    static let canvas = CGSize(width: 760, height: 350)
    static let fps = 12.0
    static let duration = 8.0
    private static let open = 0.9
    private static let close = 7.3
    private static let kinds: [WidgetKind] = [.focusTimer, .nowPlaying, .nextMeeting, .wordGoal]

    static func render(to url: URL) throws {
        let count = Int(duration * fps)
        guard
            let destination = CGImageDestinationCreateWithURL(
                url as CFURL,
                UTType.gif.identifier as CFString,
                count,
                nil
            )
        else { throw CocoaError(.fileWriteUnknown) }
        let loopForever = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFLoopCount: 0]]
        CGImageDestinationSetProperties(destination, loopForever as CFDictionary)
        let delay = [kCGImagePropertyGIFDictionary: [kCGImagePropertyGIFDelayTime: 1 / fps]]
        for index in 0..<count {
            guard let image = Rendering.image(frame(at: Double(index) / fps), size: canvas, scale: 1.1)
            else { throw CocoaError(.fileWriteUnknown) }
            CGImageDestinationAddImage(destination, image, delay as CFDictionary)
        }
        guard CGImageDestinationFinalize(destination) else { throw CocoaError(.fileWriteUnknown) }
    }

    static func frame(at t: Double) -> some View {
        let isOpen = t >= open && t < close
        let elapsed = 400 + t
        let written = 640 + Int(340 * Motion.progress(t, 5.6, 7.0))
        return ZStack(alignment: .top) {
            Wallpaper().frame(width: canvas.width, height: canvas.height).clipped()
            MenuBar(isCompact: true)
            ZStack(alignment: .topLeading) {
                DesktopIsland(
                    stage: isOpen ? .large : .hidden,
                    data: Samples.live(elapsed: elapsed, written: written),
                    timer: Samples.timer(elapsed: elapsed)
                )
                if isOpen {
                    Spotlight(rect: Spotlight.rect(at: t, start: 1.5, step: 1.4, kinds: kinds))
                        .opacity(Motion.window(t, 1.3, close - 0.1, fade: 0.3))
                }
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .clipped()
    }
}
