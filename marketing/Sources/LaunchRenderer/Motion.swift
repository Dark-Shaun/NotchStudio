import CoreGraphics

/// Small timing helpers. All times are seconds.
enum Motion {
    static func clamp(_ value: Double) -> Double { min(1, max(0, value)) }

    /// Ease in and out (cubic).
    static func ease(_ value: Double) -> Double {
        let x = clamp(value)
        return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
    }

    /// 0 before `start`, 1 after `end`, eased in between.
    static func progress(_ time: Double, _ start: Double, _ end: Double) -> Double {
        ease((time - start) / (end - start))
    }

    /// Fades in from `start` and out so it's gone at `end`.
    static func window(_ time: Double, _ start: Double, _ end: Double, fade: Double = 0.4) -> Double {
        min(progress(time, start, start + fade), 1 - progress(time, end - fade, end))
    }

    static func mix(_ a: CGFloat, _ b: CGFloat, _ amount: Double) -> CGFloat {
        a + (b - a) * CGFloat(amount)
    }

    static func mix(_ a: CGPoint, _ b: CGPoint, _ amount: Double) -> CGPoint {
        CGPoint(x: mix(a.x, b.x, amount), y: mix(a.y, b.y, amount))
    }

    static func mix(_ a: CGRect, _ b: CGRect, _ amount: Double) -> CGRect {
        CGRect(
            x: mix(a.minX, b.minX, amount),
            y: mix(a.minY, b.minY, amount),
            width: mix(a.width, b.width, amount),
            height: mix(a.height, b.height, amount)
        )
    }
}

/// A pointer path: a list of (time, point) stops, eased between consecutive stops.
struct PointerPath {
    var stops: [(time: Double, point: CGPoint)]

    func point(at time: Double) -> CGPoint {
        guard let first = stops.first else { return .zero }
        var previous = first
        for stop in stops.dropFirst() {
            if time < stop.time {
                return Motion.mix(previous.point, stop.point, Motion.progress(time, previous.time, stop.time))
            }
            previous = stop
        }
        return previous.point
    }
}
