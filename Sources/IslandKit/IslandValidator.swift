/// One reason an island breaks the format rules.
public enum ValidationIssue: Hashable, Sendable {
    case unsupportedVersion(Int)
    case blankName
    case nameTooLong
    case duplicateTileID(size: IslandSize, tileID: String)
    case outOfBounds(size: IslandSize, tileID: String)
    case coversNotch(tileID: String)
    case overlap(size: IslandSize, firstID: String, secondID: String)
    case belowMinimumSize(size: IslandSize, tileID: String)
    case invalidCornerRadius(size: IslandSize, tileID: String)
}

/// Checks the island format rules (docs/PLAN.md). Files are validated on load and the editor
/// only commits edits that keep a layout valid, so an invalid island is never stored.
public enum IslandValidator {
    /// Longest island name allowed (it shows in menus and window titles).
    public static let maxNameLength = 80

    /// Every rule the document breaks, in size order then tile order. Empty means valid.
    public static func issues(in document: IslandDocument) -> [ValidationIssue] {
        var found: [ValidationIssue] = []
        if document.version != IslandDocument.currentVersion {
            found.append(.unsupportedVersion(document.version))
        }
        if document.name.allSatisfy(\.isWhitespace) {
            found.append(.blankName)
        }
        if document.name.count > maxNameLength {
            found.append(.nameTooLong)
        }
        for size in IslandSize.allCases {
            if let layout = document.layouts[size] {
                found += issues(in: layout, size: size)
            }
        }
        return found
    }

    /// The rules one layout breaks for its size.
    public static func issues(in layout: IslandLayout, size: IslandSize) -> [ValidationIssue] {
        var found: [ValidationIssue] = []
        var seen: Set<String> = []
        for (index, tile) in layout.tiles.enumerated() {
            if !seen.insert(tile.id).inserted {
                found.append(.duplicateTileID(size: size, tileID: tile.id))
            }
            found += issues(for: tile, size: size)
            for other in layout.tiles[(index + 1)...] where tile.frame.intersects(other.frame) {
                found.append(.overlap(size: size, firstID: tile.id, secondID: other.id))
            }
        }
        return found
    }

    /// True when the layout breaks no rule.
    public static func isValid(_ layout: IslandLayout, size: IslandSize) -> Bool {
        issues(in: layout, size: size).isEmpty
    }

    private static func issues(for tile: Tile, size: IslandSize) -> [ValidationIssue] {
        var found: [ValidationIssue] = []
        let spec = size.spec
        if !spec.contentRect.contains(tile.frame) {
            found.append(.outOfBounds(size: size, tileID: tile.id))
        }
        if let notch = spec.notchExclusion, tile.frame.intersects(notch) {
            found.append(.coversNotch(tileID: tile.id))
        }
        let minimum = tile.widget.minimumSize
        if tile.frame.width < minimum.width || tile.frame.height < minimum.height {
            found.append(.belowMinimumSize(size: size, tileID: tile.id))
        }
        let maxRadius = min(tile.frame.width, tile.frame.height) / 2
        if tile.style.cornerRadius < 0 || tile.style.cornerRadius > maxRadius {
            found.append(.invalidCornerRadius(size: size, tileID: tile.id))
        }
        return found
    }
}
