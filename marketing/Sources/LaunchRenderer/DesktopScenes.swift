import IslandKit
import IslandUI
import SwiftUI

/// Scenes on the desktop: the empty notch, the island appearing, the widget tour (0–20 s),
/// and Wings then hover (30–35.5 s).
@MainActor
enum DesktopScenes {
    static let islandX = (Brand.canvas.width - CGFloat(IslandSize.large.spec.islandSize.width)) / 2
    static let captionY: CGFloat = 520
    static let appear = 4.4

    // MARK: 0–20 s

    static func opening(_ t: Double) -> some View {
        let elapsed = 400 + max(0, t - appear)
        let written = 640 + Int(340 * Motion.progress(t, 17.6, 19.4))
        let zoom = Motion.mix(1, 1.18, Motion.progress(t, 9.4, 10.3) - Motion.progress(t, 19.4, 20))
        return ZStack(alignment: .top) {
            Wallpaper()
            MenuBar()
            ZStack(alignment: .top) {
                glow(t)
                DesktopIsland(
                    stage: t < appear ? .hidden : .large,
                    data: Samples.live(elapsed: elapsed, written: written),
                    timer: Samples.timer(elapsed: elapsed)
                )
                spotlight(t)
            }
            .scaleEffect(Motion.mix(1, 1.04, Motion.progress(t, 0, 4)) * zoom, anchor: .top)
            openingCaptions(t)
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height)
        .clipped()
    }

    /// A soft teal light that blooms when the island appears.
    private static func glow(_ t: Double) -> some View {
        let strength = Motion.progress(t, appear, appear + 0.3) * (1 - Motion.progress(t, appear + 0.4, appear + 2.2))
        return Ellipse()
            .fill(Brand.teal.opacity(0.35 * strength))
            .frame(width: 700, height: 260)
            .blur(radius: 70)
            .offset(y: 200)
            .allowsHitTesting(false)
    }

    private static let tour: [(kind: WidgetKind, title: String, line: String)] = [
        (.focusTimer, "FOCUS TIMER", "Start a 15, 25 or 50 minute session from the notch."),
        (.nowPlaying, "NOW PLAYING", "Spotify or Apple Music, with play, pause and skip."),
        (.nextMeeting, "NEXT MEETING", "Your next event from Calendar, at a glance."),
        (.wordGoal, "WORD GOAL", "Today's words in the document you're writing."),
    ]
    private static let tourStart = 9.8
    private static let tourStep = 2.45

    private static func tourIndex(_ t: Double) -> Double { (t - tourStart) / tourStep }

    /// Dims the island except one widget, moving smoothly between widgets.
    private static func spotlight(_ t: Double) -> some View {
        let index = tourIndex(t)
        let current = min(tour.count - 1, max(0, Int(index)))
        let next = min(tour.count - 1, current + 1)
        let move = Motion.progress(index - Double(current), 0.85, 1)
        let rect = Motion.mix(TileGeometry.rect(of: tour[current].kind), TileGeometry.rect(of: tour[next].kind), move)
            .offsetBy(dx: islandX, dy: 0)
        let visible = Motion.window(t, tourStart - 0.1, tourStart + tourStep * Double(tour.count) - 0.1, fade: 0.35)
        let island = CGRect(x: islandX, y: 0, width: 540, height: 306)
        return ZStack(alignment: .topLeading) {
            Path { path in
                path.addRoundedRect(in: island, cornerSize: CGSize(width: 30, height: 30))
                path.addRoundedRect(in: rect, cornerSize: CGSize(width: 16, height: 16))
            }
            .fill(Color.black.opacity(0.62), style: FillStyle(eoFill: true))
            RoundedRectangle(cornerRadius: 16)
                .stroke(Brand.teal, lineWidth: 2)
                .shadow(color: Brand.teal.opacity(0.8), radius: 10)
                .frame(width: rect.width + 6, height: rect.height + 6)
                .offset(x: rect.minX - 3, y: rect.minY - 3)
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height, alignment: .topLeading)
        .opacity(visible)
    }

    private static func openingCaptions(_ t: Double) -> some View {
        let index = tourIndex(t)
        let current = min(tour.count - 1, max(0, Int(index)))
        let stepStart = tourStart + Double(current) * tourStep
        return ZStack {
            Caption(text: "Your MacBook has a notch.").opacity(Motion.window(t, 0.6, 2.4))
            Caption(text: "What if it did something?").opacity(Motion.window(t, 2.4, 4.2))
            Caption(text: "Meet Notch Studio.", size: 58).opacity(Motion.window(t, 4.8, 6.9))
            Caption(text: "Design what lives in your notch.").opacity(Motion.window(t, 6.9, 9.4))
            VStack(spacing: 10) {
                Text(tour[current].title)
                    .font(.system(size: 16, weight: .bold)).tracking(2).foregroundStyle(Brand.teal)
                Caption(text: tour[current].line, size: 34)
            }
            .opacity(t < tourStart ? 0 : Motion.window(t, stepStart, stepStart + tourStep, fade: 0.3))
        }
        .offset(y: t < tourStart ? captionY - 360 : 610 - 360)
        .frame(width: Brand.canvas.width, height: Brand.canvas.height)
    }

    // MARK: 30–35.5 s (local time 0–5.5)

    static func hover(_ t: Double) -> some View {
        let elapsed = 430 + t
        let opened = t >= 3.3
        let pointer = PointerPath(stops: [
            (0, CGPoint(x: 1010, y: 640)), (2.3, CGPoint(x: 1010, y: 640)), (3.2, CGPoint(x: 646, y: 18)),
        ])
        return ZStack(alignment: .topLeading) {
            DesktopScene(
                stage: opened ? .large : .wings,
                data: Samples.live(elapsed: elapsed, written: 980),
                timer: Samples.timer(elapsed: elapsed)
            ) { EmptyView() }
            Pointer().offset(x: pointer.point(at: t).x, y: pointer.point(at: t).y)
            ZStack {
                Caption(text: "Keep it slim beside the notch…").opacity(Motion.window(t, 0.3, 3.3))
                Caption(text: "…and hover for everything.").opacity(Motion.window(t, 3.4, 5.5))
            }
            .frame(width: Brand.canvas.width)
            .offset(y: opened ? 560 : captionY - 30)
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height, alignment: .topLeading)
        .opacity(Motion.window(t, 0, 5.5, fade: 0.35))
    }
}
