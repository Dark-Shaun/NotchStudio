import IslandKit
import IslandUI
import SwiftUI

/// The editor (20–30 s, local time 0–10): drag four widgets in, make the other sizes, then flip
/// through the sizes. Each editor state is drawn once from the real `EditorView`.
@MainActor
struct EditorScene {
    enum Shot: Hashable {
        case dropped(Int)
        case finished(IslandSize)
    }

    static let editorSize = CGSize(width: 1360, height: 760)
    static let scale: CGFloat = 0.8
    static let origin = CGPoint(x: (Brand.canvas.width - editorSize.width * scale) / 2, y: 22)
    static let duration = 10.0

    let shots: [Shot: Image]

    static func prepare() -> EditorScene {
        var shots: [Shot: Image] = [:]
        let all: [(Shot, EditorState)] =
            (0...4).map { (.dropped($0), Samples.editor(dropped: $0)) }
            + IslandSize.allCases.map { (.finished($0), Samples.editor(finishedAt: $0)) }
        for (shot, state) in all {
            if let image = Rendering.hostedImage(EditorView(state: state, actions: EditorActions()), size: editorSize) {
                shots[shot] = Image(decorative: image, scale: 2)
            }
        }
        return EditorScene(shots: shots)
    }

    // Points in the editor window (from the 1360 × 860 layout).
    private static let libraryRow: [WidgetKind: CGPoint] = [
        .focusTimer: CGPoint(x: 116, y: 103), .wordGoal: CGPoint(x: 116, y: 150),
        .nowPlaying: CGPoint(x: 116, y: 196), .nextMeeting: CGPoint(x: 116, y: 242),
    ]
    private static let dropPoint: [WidgetKind: CGPoint] = [
        .focusTimer: CGPoint(x: 453, y: 233), .nowPlaying: CGPoint(x: 678, y: 176),
        .nextMeeting: CGPoint(x: 678, y: 238), .wordGoal: CGPoint(x: 678, y: 291),
    ]
    private static let names: [WidgetKind: String] = [
        .focusTimer: "Focus timer", .wordGoal: "Word goal", .nowPlaying: "Now playing", .nextMeeting: "Next meeting",
    ]
    private static func dropStart(_ index: Int) -> Double { 0.7 + Double(index) * 1.3 }

    /// Clicks after the drops: (time, point, resulting shot).
    private static let clicks: [(time: Double, point: CGPoint, shot: Shot)] = [
        (6.4, CGPoint(x: 732, y: 82), .finished(.large)),
        (7.15, CGPoint(x: 292, y: 82), .finished(.compact)),
        (7.75, CGPoint(x: 366, y: 82), .finished(.medium)),
        (8.35, CGPoint(x: 490, y: 82), .finished(.wings)),
        (8.95, CGPoint(x: 430, y: 82), .finished(.large)),
    ]

    private static let pointer: PointerPath = {
        var stops: [(Double, CGPoint)] = [(0, CGPoint(x: 900, y: 640))]
        for (index, kind) in Samples.dropOrder.enumerated() {
            let start = dropStart(index)
            let row = libraryRow[kind] ?? .zero
            stops += [
                (start, stops.last?.1 ?? .zero), (start + 0.45, row), (start + 0.55, row),
                (start + 1.05, dropPoint[kind] ?? .zero),
            ]
        }
        for click in clicks {
            stops += [(click.time - 0.55, stops.last?.1 ?? .zero), (click.time - 0.05, click.point)]
        }
        return PointerPath(stops: stops.map { (time: $0.0, point: $0.1) })
    }()

    private func shot(at t: Double) -> Shot {
        if let click = Self.clicks.last(where: { t >= $0.time }) { return click.shot }
        let dropped = (0..<4).filter { t >= Self.dropStart($0) + 1.05 }.count
        return .dropped(dropped)
    }

    /// The widget being dragged right now, if any.
    private func dragging(at t: Double) -> WidgetKind? {
        for (index, kind) in Samples.dropOrder.enumerated() {
            let start = Self.dropStart(index)
            if t >= start + 0.5 && t < start + 1.05 { return kind }
        }
        return nil
    }

    private func isPressed(at t: Double) -> Bool {
        dragging(at: t) != nil || Self.clicks.contains { abs(t - $0.time) < 0.08 }
    }

    func view(at t: Double) -> some View {
        let point = Self.pointer.point(at: t)
        let screen = CGPoint(x: Self.origin.x + point.x * Self.scale, y: Self.origin.y + point.y * Self.scale)
        return ZStack(alignment: .topLeading) {
            Wallpaper()
            window(at: t)
            if let kind = dragging(at: t) {
                ghost(kind).offset(x: screen.x - 20, y: screen.y - 14)
            }
            Pointer(isPressed: isPressed(at: t)).offset(x: screen.x, y: screen.y)
            captions(t)
        }
        .frame(width: Brand.canvas.width, height: Brand.canvas.height, alignment: .topLeading)
        .clipped()
        .opacity(Motion.window(t, 0, Self.duration, fade: 0.4))
    }

    private func window(at t: Double) -> some View {
        (shots[shot(at: t)] ?? Image(systemName: "questionmark"))
            .resizable()
            .frame(width: Self.editorSize.width * Self.scale, height: Self.editorSize.height * Self.scale)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            .shadow(color: .black.opacity(0.5), radius: 30, y: 12)
            .offset(x: Self.origin.x, y: Self.origin.y)
    }

    /// The library row being dragged, like the app's drag preview.
    private func ghost(_ kind: WidgetKind) -> some View {
        Text(Self.names[kind] ?? "")
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(Color.black.opacity(0.85))
            .padding(.horizontal, 14)
            .frame(height: 32)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white))
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.black.opacity(0.12)))
            .shadow(color: .black.opacity(0.25), radius: 8, y: 4)
            .opacity(0.95)
    }

    private func captions(_ t: Double) -> some View {
        ZStack {
            Caption(text: "Drag widgets in. Size and colour them.", size: 30).opacity(Motion.window(t, 0.5, 5.9))
            Caption(text: "Design all four sizes in one place.", size: 30).opacity(Motion.window(t, 5.9, Self.duration))
        }
        .padding(.horizontal, 26)
        .padding(.vertical, 12)
        .background(Capsule().fill(Color.black.opacity(0.72)))
        .frame(width: Brand.canvas.width)
        .offset(y: 646)
    }
}
