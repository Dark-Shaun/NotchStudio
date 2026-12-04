extension IslandDocument {
    /// Builds Compact, Medium and Wings from the Large design by rule (no AI): tiles go in
    /// priority order (the timer first, then bigger tiles first), each placed from the top-left
    /// at that size's default, shrinking to fit, until the size is full. Colors carry over.
    /// Large is untouched. Returns `nil` when Large has no tiles.
    public func generatingOtherSizes() -> IslandDocument? {
        let source = layout(for: .large).tiles
        guard !source.isEmpty else { return nil }
        let ordered = source.enumerated().sorted { lhs, rhs in
            let (left, right) = (lhs.element, rhs.element)
            if (left.widget == .focusTimer) != (right.widget == .focusTimer) { return left.widget == .focusTimer }
            let (leftArea, rightArea) = (left.frame.width * left.frame.height, right.frame.width * right.frame.height)
            return leftArea != rightArea ? leftArea > rightArea : lhs.offset < rhs.offset
        }
        .map(\.element)

        var copy = self
        for size in [IslandSize.compact, .medium, .wings] {
            var layout = IslandLayout()
            for tile in ordered {
                guard
                    let placement = layout.placing(tile.widget, centeredAt: nil, in: size),
                    let placed = placement.layout.tile(withID: placement.tileID),
                    placed.frame.width * 10 >= tile.widget.defaultSize(in: size).width * Self.comfortableTenths
                else { continue }
                var style = tile.style
                style.cornerRadius = min(style.cornerRadius, Self.smallSizeRadius(for: size))
                layout = placement.layout.restyling(placement.tileID, style)
            }
            copy.layouts[size] = layout
        }
        return copy
    }

    /// A made tile must keep at least 6/10 of its normal width; squeezed tiles get cut off text.
    private static let comfortableTenths = 6

    /// Large tiles use big corner radii; smaller sizes look better with tighter ones.
    private static func smallSizeRadius(for size: IslandSize) -> Int {
        switch size {
        case .wings: 8
        case .compact: 10
        case .medium, .large: 16
        }
    }
}
