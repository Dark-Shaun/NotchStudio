import AppKit
import IslandKit
import IslandUI
import SwiftUI

/// The 9:16 cut for Shorts, Reels and TikTok: 23 s, 1080 × 1920, silent, captions in the middle.
@MainActor
enum VerticalVideo {
    static let canvas = CGSize(width: 720, height: 1280)
    static let duration = 23.0
    static let islandScale: CGFloat = 1.15
    private static let appear = 2.6
    private static let tourStart = 5.0
    private static let tourStep = 2.0
    private static let editorStart = 13.0
    private static let hoverStart = 16.6
    private static let endStart = 19.6

    private static let tour: [(kind: WidgetKind, title: String, line: String)] = [
        (.focusTimer, "FOCUS TIMER", "Focus sessions,\nright in the notch."),
        (.nowPlaying, "NOW PLAYING", "Spotify or Apple Music,\nwith controls."),
        (.nextMeeting, "NEXT MEETING", "Your next event\nat a glance."),
        (.wordGoal, "WORD GOAL", "Today's words\ntoward your goal."),
    ]

    static func render(to url: URL) async throws {
        let editor = EditorScene.prepare()
        let icon = Stills.appIcon()
        let writer = try VideoWriter(
            url: url,
            size: CGSize(width: canvas.width * 1.5, height: canvas.height * 1.5),
            fps: LaunchVideo.fps,
            bitRate: 3_000_000
        )
        for index in 0..<Int(duration * Double(LaunchVideo.fps)) {
            try autoreleasepool {
                let time = Double(index) / Double(LaunchVideo.fps)
                guard let image = Rendering.image(frame(at: time, editor: editor, icon: icon), size: canvas, scale: 1.5)
                else { throw CocoaError(.fileWriteUnknown) }
                try writer.append(image)
            }
        }
        try await writer.finish()
    }

    /// One frame per scene, to check by eye.
    static func previewFrames(into folder: URL) throws {
        let editor = EditorScene.prepare()
        let icon = Stills.appIcon()
        for time in [1.5, 4.0, 6.0, 8.0, 12.0, 14.5, 17.0, 18.8, 22.5] {
            guard let image = Rendering.image(frame(at: time, editor: editor, icon: icon), size: canvas, scale: 0.75)
            else { continue }
            try Rendering.writePNG(image, to: folder.appendingPathComponent(String(format: "v%04.1f.png", time)))
        }
    }

    static func frame(at t: Double, editor: EditorScene, icon: NSImage?) -> some View {
        ZStack(alignment: .top) {
            Color.black
            if t < endStart {
                Wallpaper().frame(width: canvas.width, height: canvas.height).clipped()
                MenuBar(isCompact: true)
                if t >= editorStart && t < hoverStart {
                    editorShot(t - editorStart, editor: editor)
                } else {
                    island(t)
                }
                captions(t)
                Text("dark-shaun.github.io/NotchStudio")
                    .font(.system(size: 22, weight: .semibold)).foregroundStyle(Brand.teal.opacity(0.9))
                    .offset(y: 1190)
            } else {
                EndScenes.endCard(t - endStart, icon: icon, canvas: canvas)
            }
        }
        .frame(width: canvas.width, height: canvas.height)
        .clipped()
    }

    private static func island(_ t: Double) -> some View {
        let elapsed = 400 + max(0, t - appear)
        let hovering = t >= hoverStart
        let stage: IslandStage = t < appear ? .hidden : (hovering && t < hoverStart + 1.6 ? .wings : .large)
        return ZStack(alignment: .topLeading) {
            DesktopIsland(
                stage: stage,
                data: Samples.live(elapsed: elapsed, written: 640 + Int(340 * Motion.progress(t, 11.2, 12.8))),
                timer: Samples.timer(elapsed: elapsed)
            )
            if stage == .large && !hovering { spotlight(t) }
        }
        .background(alignment: .top) {
            Ellipse().fill(Brand.teal.opacity(0.35 * Motion.window(t, appear, appear + 2.2, fade: 0.5)))
                .frame(width: 640, height: 240).blur(radius: 70).offset(y: 200)
        }
        .scaleEffect(islandScale, anchor: .top)
        .overlay(alignment: .topLeading) {
            if hovering && t < hoverStart + 1.7 {
                let move = Motion.progress(t, hoverStart + 0.5, hoverStart + 1.4)
                Pointer().offset(x: Motion.mix(470, 268, move), y: Motion.mix(480, 6, move))
            }
        }
    }

    private static func spotlight(_ t: Double) -> some View {
        Spotlight(rect: Spotlight.rect(at: t, start: tourStart, step: tourStep, kinds: tour.map(\.kind)))
            .opacity(Motion.window(t, tourStart - 0.1, editorStart - 0.1, fade: 0.35))
    }

    /// The finished editor flipping through the sizes, zoomed in on the stage and size switcher
    /// (the whole window is unreadable at phone size).
    private static func editorShot(_ t: Double, editor: EditorScene) -> some View {
        let order: [IslandSize] = [.large, .compact, .medium, .wings, .large]
        let size = order[min(order.count - 1, Int(t / 0.75))]
        let crop = CGRect(x: 280, y: 66, width: 772, height: 444)
        let width: CGFloat = 690
        let scale = width / crop.width
        return (editor.shots[.finished(size)] ?? Image(systemName: "questionmark"))
            .resizable()
            .frame(width: EditorScene.editorSize.width * scale, height: EditorScene.editorSize.height * scale)
            .offset(x: -crop.minX * scale, y: -crop.minY * scale)
            .frame(width: width, height: crop.height * scale, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.5), radius: 24, y: 10)
            .offset(y: 140)
            .opacity(Motion.window(t, 0, hoverStart - editorStart, fade: 0.3))
    }

    private static func captions(_ t: Double) -> some View {
        let index = (t - tourStart) / tourStep
        let current = min(tour.count - 1, max(0, Int(index)))
        let stepStart = tourStart + Double(current) * tourStep
        return ZStack {
            Caption(text: "Your MacBook\nhas a notch.", size: 56).opacity(Motion.window(t, 0.3, appear))
            Caption(text: "Meet\nNotch Studio.", size: 64).opacity(Motion.window(t, appear + 0.3, tourStart))
            if t >= tourStart && t < editorStart {
                VStack(spacing: 14) {
                    Text(tour[current].title).font(.system(size: 20, weight: .bold)).tracking(2)
                        .foregroundStyle(Brand.teal)
                    Caption(text: tour[current].line, size: 46)
                }
                .opacity(Motion.window(t, stepStart, stepStart + tourStep, fade: 0.25))
            }
            Caption(text: "Design it yourself.\nFour sizes.", size: 50)
                .opacity(Motion.window(t, editorStart, hoverStart, fade: 0.3))
                .offset(y: 220)
            Caption(text: "Hover the notch\nfor everything.", size: 52)
                .opacity(Motion.window(t, hoverStart + 0.2, endStart, fade: 0.3))
        }
        .frame(width: canvas.width)
        .offset(y: 600)
    }
}
