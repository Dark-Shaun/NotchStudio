import IslandKit
import IslandUI
import SwiftUI

/// Colours and sizes shared by the pictures and the video. The video canvas is a 1280 × 720 pt
/// "screen" rendered at 1.5× (1920 × 1080), so the island is shown at its real size.
enum Brand {
    static let canvas = CGSize(width: 1280, height: 720)
    static let teal = Color(red: 0x5D / 255, green: 0xCA / 255, blue: 0xA5 / 255)
    static let ink = Color(red: 0x14 / 255, green: 0x14 / 255, blue: 0x13 / 255)
    static let paper = Color(red: 0xF1 / 255, green: 0xEF / 255, blue: 0xE8 / 255)
    static let muted = Color(red: 0xB4 / 255, green: 0xB2 / 255, blue: 0xA9 / 255)
    static let menuBarHeight: CGFloat = 32

    /// A notched screen the width of the canvas, for `PreviewGeometry`.
    static func screen(width: CGFloat) -> ScreenMetrics {
        let notch = CGFloat(NominalNotch.size.width)
        let side = (width - notch) / 2
        return ScreenMetrics(
            frame: CGRect(x: 0, y: 0, width: width, height: 720),
            safeAreaTop: menuBarHeight,
            auxiliaryTopLeftArea: CGRect(x: 0, y: 720 - menuBarHeight, width: side, height: menuBarHeight),
            auxiliaryTopRightArea: CGRect(x: side + notch, y: 720 - menuBarHeight, width: side, height: menuBarHeight)
        )
    }
}

/// A calm dark wallpaper with soft teal and warm light.
struct Wallpaper: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(red: 0.06, green: 0.10, blue: 0.09), Color(red: 0.09, green: 0.09, blue: 0.08)],
                startPoint: .top,
                endPoint: .bottom
            )
            Circle().fill(Brand.teal.opacity(0.22)).frame(width: 760).blur(radius: 160).offset(x: -360, y: 260)
            Circle().fill(Color.orange.opacity(0.10)).frame(width: 640).blur(radius: 160).offset(x: 420, y: 300)
        }
    }
}

/// A plain menu bar with the notch gap in the middle.
struct MenuBar: View {
    /// For narrow (vertical video) canvases: only the clock and status icons.
    var isCompact = false

    var body: some View {
        HStack(spacing: 22) {
            if isCompact {
                Text("9:41").monospacedDigit()
            } else {
                Text("Notch Studio").fontWeight(.bold)
                ForEach(["File", "Edit", "View", "Window", "Help"], id: \.self) { Text($0) }
            }
            Spacer()
            Image(systemName: "wifi")
            Image(systemName: "battery.75percent")
            if !isCompact { Text("Thu 9:41").monospacedDigit() }
        }
        .font(.system(size: 13, weight: .medium))
        .foregroundStyle(Color.white.opacity(0.92))
        .padding(.horizontal, isCompact ? 12 : 18)
        .frame(height: Brand.menuBarHeight)
        .background(Color.black.opacity(0.28))
    }
}

/// The published island exactly as the app draws it, hanging from the top centre.
struct DesktopIsland: View {
    var stage: IslandStage
    var data: WidgetLiveData
    var timer: RuntimeTimerState
    var document: IslandDocument = IslandTemplates.writer

    var body: some View {
        let frame = PreviewGeometry.runtimeFrame(for: stage, on: Brand.screen(width: Brand.canvas.width))
        RuntimeIslandView(
            document: document,
            stage: stage,
            liveData: data,
            timer: timer,
            actions: RuntimeActions(),
            onHover: { _ in }
        )
        .frame(width: frame.width, height: frame.height)
    }
}

/// Wallpaper + menu bar + island, the top of a MacBook screen.
struct DesktopScene<Overlay: View>: View {
    var stage: IslandStage
    var data: WidgetLiveData
    var timer: RuntimeTimerState
    @ViewBuilder var overlay: () -> Overlay

    var body: some View {
        ZStack(alignment: .top) {
            Wallpaper()
            MenuBar()
            DesktopIsland(stage: stage, data: data, timer: timer)
            overlay()
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height)
        .clipped()
    }
}

/// Big centred words for the video.
struct Caption: View {
    var text: String
    var size: CGFloat = 46
    var color: Color = .white

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .semibold))
            .tracking(-0.5)
            .foregroundStyle(color)
            .multilineTextAlignment(.center)
            .shadow(color: .black.opacity(0.4), radius: 18)
    }
}

/// The macOS pointer: black arrow with a white edge.
struct Pointer: View {
    var isPressed = false

    var body: some View {
        let arrow = Path { path in
            path.move(to: .zero)
            path.addLine(to: CGPoint(x: 0, y: 17))
            path.addLine(to: CGPoint(x: 4, y: 13.2))
            path.addLine(to: CGPoint(x: 6.8, y: 19.6))
            path.addLine(to: CGPoint(x: 9.6, y: 18.4))
            path.addLine(to: CGPoint(x: 6.9, y: 12.2))
            path.addLine(to: CGPoint(x: 12, y: 12.2))
            path.closeSubpath()
        }
        ZStack(alignment: .topLeading) {
            arrow.fill(Color.black)
            arrow.stroke(Color.white, style: StrokeStyle(lineWidth: 1.4, lineJoin: .round))
        }
        .frame(width: 13, height: 21, alignment: .topLeading)
        .scaleEffect(isPressed ? 1.25 : 1.4, anchor: .topLeading)
        .shadow(color: .black.opacity(0.35), radius: 2, y: 1)
    }
}

/// The writer island's Large tiles, in island coordinates, for spotlighting one widget.
enum TileGeometry {
    static func rect(of widget: WidgetKind, in document: IslandDocument = IslandTemplates.writer) -> CGRect {
        let insets = IslandSize.large.spec.insets
        guard let tile = document.layout(for: .large).tiles.first(where: { $0.widget == widget }) else {
            return .zero
        }
        return CGRect(
            x: CGFloat(insets.leading + tile.frame.x),
            y: CGFloat(insets.top + tile.frame.y),
            width: CGFloat(tile.frame.width),
            height: CGFloat(tile.frame.height)
        )
    }
}

/// Dims the Large island except one rectangle (a widget), with a teal outline around it.
/// Drawn in island coordinates (540 × 306 with the timer strip).
struct Spotlight: View {
    var rect: CGRect

    var body: some View {
        ZStack(alignment: .topLeading) {
            Path { path in
                path.addRoundedRect(
                    in: CGRect(x: 0, y: 0, width: 540, height: 306),
                    cornerSize: CGSize(width: 30, height: 30)
                )
                path.addRoundedRect(in: rect, cornerSize: CGSize(width: 16, height: 16))
            }
            .fill(Color.black.opacity(0.62), style: FillStyle(eoFill: true))
            RoundedRectangle(cornerRadius: 16).stroke(Brand.teal, lineWidth: 2)
                .shadow(color: Brand.teal.opacity(0.8), radius: 10)
                .frame(width: rect.width + 6, height: rect.height + 6)
                .offset(x: rect.minX - 3, y: rect.minY - 3)
        }
        .frame(width: 540, height: 306, alignment: .topLeading)
    }

    /// The spotlight rectangle while touring `kinds`, `step` seconds each from `start`,
    /// gliding to the next widget at the end of each step.
    static func rect(at t: Double, start: Double, step: Double, kinds: [WidgetKind]) -> CGRect {
        let index = (t - start) / step
        let current = min(kinds.count - 1, max(0, Int(index)))
        let next = min(kinds.count - 1, current + 1)
        return Motion.mix(
            TileGeometry.rect(of: kinds[current]),
            TileGeometry.rect(of: kinds[next]),
            Motion.progress(index - Double(current), 0.85, 1)
        )
    }
}
