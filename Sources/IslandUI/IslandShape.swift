public import SwiftUI

/// The island outline: flat top (it hangs from the screen edge) and rounded bottom corners.
public struct IslandShape: Shape {
    public var bottomRadius: CGFloat

    public init(bottomRadius: CGFloat) {
        self.bottomRadius = bottomRadius
    }

    public func path(in rect: CGRect) -> Path {
        let radius = min(bottomRadius, rect.height / 2, rect.width / 2)
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY - radius))
        path.addQuadCurve(
            to: CGPoint(x: rect.maxX - radius, y: rect.maxY),
            control: CGPoint(x: rect.maxX, y: rect.maxY)
        )
        path.addLine(to: CGPoint(x: rect.minX + radius, y: rect.maxY))
        path.addQuadCurve(
            to: CGPoint(x: rect.minX, y: rect.maxY - radius),
            control: CGPoint(x: rect.minX, y: rect.maxY)
        )
        path.closeSubpath()
        return path
    }
}

/// A progress ring drawn with shapes (AppKit-backed `ProgressView` doesn't snapshot).
struct ProgressRing: View {
    let progress: Double
    let accent: Color
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(IslandInk.track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(accent, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
    }
}

/// A thin horizontal progress bar.
struct ProgressBar: View {
    let progress: Double
    let accent: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(IslandInk.track)
                Capsule().fill(accent).frame(width: proxy.size.width * progress)
            }
        }
        .frame(height: 4)
    }
}
