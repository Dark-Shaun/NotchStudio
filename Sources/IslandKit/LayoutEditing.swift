/// The result of dropping a widget onto a layout.
public struct Placement: Equatable, Sendable {
    public let layout: IslandLayout
    /// The id given to the new tile, so the editor can select it.
    public let tileID: String
}

/// Every editor action is a pure function here. Each returns a new valid layout, or `nil` when
/// the action is refused (it would overlap, cover the notch, or the island is full).
/// Positions and sizes snap to the size's grid and are pulled inside the content area.
extension IslandLayout {
    /// Adds a new `widget`. With a drop `point` it is centered there; without one (clicked in the
    /// library) it fills from the top-left, like reading order. If that spot is taken, uses the
    /// nearest free spot, keeping one grid step between tiles. If the default size fits nowhere, it shrinks to the largest size that
    /// fits (keeping its height when it can), down to the widget's minimum.
    public func placing(_ widget: WidgetKind, centeredAt point: GridPoint?, in size: IslandSize) -> Placement? {
        let id = nextTileID(for: widget)
        for tileSize in candidateSizes(for: widget, in: size) {
            let desired =
                point.map { GridPoint(x: $0.x - tileSize.width / 2, y: $0.y - tileSize.height / 2) }
                ?? GridPoint(x: 0, y: 0)
            if let origin = nearestFreeOrigin(for: tileSize, near: desired, in: size) {
                let tile = Tile(
                    id: id,
                    widget: widget,
                    frame: GridRect(origin: origin, size: tileSize),
                    style: .standard
                )
                var copy = self
                copy.tiles.append(tile.withRadiusClamped())
                return Placement(layout: copy, tileID: id)
            }
        }
        return nil
    }

    /// Moves a tile's top-left corner to `origin` (snapped and clamped).
    public func moving(_ id: String, to origin: GridPoint, in size: IslandSize) -> IslandLayout? {
        guard let index = tiles.firstIndex(where: { $0.id == id }) else { return nil }
        let spec = size.spec
        var copy = self
        let frame = tiles[index].frame
        copy.tiles[index].frame.x = origin.x.snapped(to: spec.gridStep).clamped(0, spec.contentSize.width - frame.width)
        copy.tiles[index].frame.y = origin.y.snapped(to: spec.gridStep)
            .clamped(0, spec.contentSize.height - frame.height)
        return IslandValidator.isValid(copy, size: size) ? copy : nil
    }

    /// Resizes a tile from its top-left corner (snapped, at least the widget's minimum, inside
    /// the content area). Shrinks the corner radius if it no longer fits.
    public func resizing(_ id: String, to newSize: GridSize, in size: IslandSize) -> IslandLayout? {
        guard let index = tiles.firstIndex(where: { $0.id == id }) else { return nil }
        let spec = size.spec
        let tile = tiles[index]
        let minimum = tile.widget.minimumSize
        var copy = self
        copy.tiles[index].frame.width = newSize.width.snapped(to: spec.gridStep)
            .clamped(minimum.width, spec.contentSize.width - tile.frame.x)
        copy.tiles[index].frame.height = newSize.height.snapped(to: spec.gridStep)
            .clamped(minimum.height, spec.contentSize.height - tile.frame.y)
        copy.tiles[index] = copy.tiles[index].withRadiusClamped()
        return IslandValidator.isValid(copy, size: size) ? copy : nil
    }

    /// Changes a tile's look. A corner radius too big for the tile is reduced to fit.
    public func restyling(_ id: String, _ style: TileStyle) -> IslandLayout {
        guard let index = tiles.firstIndex(where: { $0.id == id }) else { return self }
        var copy = self
        copy.tiles[index].style = style
        copy.tiles[index] = copy.tiles[index].withRadiusClamped()
        return copy
    }

    /// Deletes a tile. Unknown ids leave the layout unchanged.
    public func removing(_ id: String) -> IslandLayout {
        var copy = self
        copy.tiles.removeAll { $0.id == id }
        return copy
    }

    /// The first unused readable id for a widget: `focusTimer-1`, `focusTimer-2`, …
    public func nextTileID(for widget: WidgetKind) -> String {
        let used = Set(tiles.map(\.id))
        var number = 1
        while used.contains("\(widget.rawValue)-\(number)") { number += 1 }
        return "\(widget.rawValue)-\(number)"
    }

    /// Sizes to try, biggest first: the default, then smaller grid steps down to the minimum.
    /// Equal areas prefer the taller size, so a shrunk tile stays readable.
    private func candidateSizes(for widget: WidgetKind, in size: IslandSize) -> [GridSize] {
        let spec = size.spec
        let preferred = widget.defaultSize(in: size)
        let minimum = widget.minimumSize
        let maxWidth = min(preferred.width, spec.contentSize.width)
        let maxHeight = min(preferred.height, spec.contentSize.height)
        let widths = Set(Array(stride(from: maxWidth, to: minimum.width, by: -spec.gridStep)) + [minimum.width])
        let heights = Set(Array(stride(from: maxHeight, to: minimum.height, by: -spec.gridStep)) + [minimum.height])
        return widths.flatMap { width in heights.map { GridSize(width: width, height: $0) } }
            .sorted { lhs, rhs in
                let (left, right) = (lhs.width * lhs.height, rhs.width * rhs.height)
                return left != right ? left > right : lhs.height > rhs.height
            }
    }

    private func nearestFreeOrigin(for tileSize: GridSize, near desired: GridPoint, in size: IslandSize) -> GridPoint? {
        let spec = size.spec
        let maxX = spec.contentSize.width - tileSize.width
        let maxY = spec.contentSize.height - tileSize.height
        guard maxX >= 0, maxY >= 0 else { return nil }
        // New tiles keep one grid step of space from existing tiles (not from the edges).
        let gap = spec.gridStep
        let blocked =
            tiles.map {
                GridRect(
                    x: $0.frame.x - gap,
                    y: $0.frame.y - gap,
                    width: $0.frame.width + 2 * gap,
                    height: $0.frame.height + 2 * gap
                )
            }
            + [spec.notchExclusion].compactMap { $0 }
        let xs = Set(Array(stride(from: 0, through: maxX, by: spec.gridStep)) + [maxX])
        let ys = Set(Array(stride(from: 0, through: maxY, by: spec.gridStep)) + [maxY])
        let target = GridPoint(
            x: desired.x.snapped(to: spec.gridStep).clamped(0, maxX),
            y: desired.y.snapped(to: spec.gridStep).clamped(0, maxY)
        )
        var best: (origin: GridPoint, distance: Int)?
        for x in xs.sorted() {
            for y in ys.sorted() {
                let frame = GridRect(x: x, y: y, width: tileSize.width, height: tileSize.height)
                guard !blocked.contains(where: { $0.intersects(frame) }) else { continue }
                let distance = (x - target.x) * (x - target.x) + (y - target.y) * (y - target.y)
                if distance < best?.distance ?? Int.max { best = (GridPoint(x: x, y: y), distance) }
            }
        }
        return best?.origin
    }
}

extension Tile {
    fileprivate func withRadiusClamped() -> Tile {
        var copy = self
        copy.style.cornerRadius = style.cornerRadius.clamped(0, min(frame.width, frame.height) / 2)
        return copy
    }
}
