/// A point in whole points, relative to an island's content area (top-left is 0, 0).
///
/// Whole numbers keep the JSON readable and make snapping exact.
public struct GridPoint: Hashable, Sendable, Codable {
    public var x: Int
    public var y: Int

    public init(x: Int, y: Int) {
        self.x = x
        self.y = y
    }
}

/// A width and height in whole points.
public struct GridSize: Hashable, Sendable, Codable {
    public var width: Int
    public var height: Int

    public init(width: Int, height: Int) {
        self.width = width
        self.height = height
    }
}

/// A rectangle in whole points. Edges that touch do not intersect.
public struct GridRect: Hashable, Sendable, Codable {
    public var x: Int
    public var y: Int
    public var width: Int
    public var height: Int

    public init(x: Int, y: Int, width: Int, height: Int) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public init(origin: GridPoint, size: GridSize) {
        self.init(x: origin.x, y: origin.y, width: size.width, height: size.height)
    }

    public var origin: GridPoint { GridPoint(x: x, y: y) }
    public var size: GridSize { GridSize(width: width, height: height) }
    public var maxX: Int { x + width }
    public var maxY: Int { y + height }
    public var midX: Int { x + width / 2 }
    public var midY: Int { y + height / 2 }

    /// True when the two rectangles share some area (touching edges don't count).
    public func intersects(_ other: GridRect) -> Bool {
        x < other.maxX && other.x < maxX && y < other.maxY && other.y < maxY
    }

    /// True when `other` lies completely inside this rectangle.
    public func contains(_ other: GridRect) -> Bool {
        other.x >= x && other.y >= y && other.maxX <= maxX && other.maxY <= maxY
    }
}

extension Int {
    /// Rounds to the nearest multiple of `step` (halfway rounds up).
    func snapped(to step: Int) -> Int {
        guard step > 1 else { return self }
        let floorValue = Int((Double(self) / Double(step)).rounded(.down)) * step
        return self - floorValue >= (step + 1) / 2 ? floorValue + step : floorValue
    }

    func clamped(_ lower: Int, _ upper: Int) -> Int {
        Swift.min(Swift.max(self, lower), Swift.max(lower, upper))
    }
}
