/// How a tile looks.
public struct TileStyle: Hashable, Sendable, Codable {
    /// Tile background.
    public var fill: HexColor
    /// Highlight color: the timer ring, progress bars, icons.
    public var accent: HexColor
    /// Corner radius in points, at most half the tile's shorter side.
    public var cornerRadius: Int

    public init(fill: HexColor, accent: HexColor, cornerRadius: Int) {
        self.fill = fill
        self.accent = accent
        self.cornerRadius = cornerRadius
    }

    /// The style a newly dropped tile gets.
    public static let standard = TileStyle(fill: .tileDefault, accent: .accentDefault, cornerRadius: 12)
}

/// One widget placed on an island.
public struct Tile: Hashable, Sendable, Codable, Identifiable {
    /// Unique within its layout. Readable (`focusTimer-2`) so JSON diffs stay clear.
    public var id: String
    public var widget: WidgetKind
    /// Position and size in the content area, in points.
    public var frame: GridRect
    public var style: TileStyle

    public init(id: String, widget: WidgetKind, frame: GridRect, style: TileStyle) {
        self.id = id
        self.widget = widget
        self.frame = frame
        self.style = style
    }
}

/// The tiles for one island size.
public struct IslandLayout: Hashable, Sendable, Codable {
    public var tiles: [Tile]

    public init(tiles: [Tile] = []) {
        self.tiles = tiles
    }

    public func tile(withID id: String) -> Tile? {
        tiles.first { $0.id == id }
    }
}

/// A complete island design: one layout per designed size. This is what `.island` files hold.
public struct IslandDocument: Hashable, Sendable, Codable {
    /// The format version this build writes. v2 added `behavior`.
    public static let currentVersion = 2
    /// The oldest version this build can open (and migrate).
    public static let oldestSupportedVersion = 1

    public var version: Int
    public var name: String
    /// A missing size means "not designed yet".
    public var layouts: [IslandSize: IslandLayout]
    /// When the island shows in the notch.
    public var behavior: IslandBehavior

    public init(name: String, layouts: [IslandSize: IslandLayout], behavior: IslandBehavior = .standard) {
        self.version = Self.currentVersion
        self.name = name
        self.layouts = layouts
        self.behavior = behavior
    }

    private enum CodingKeys: String, CodingKey {
        case version, name, layouts, behavior
    }

    /// Reads v1 and v2. A v1 file has no `behavior`; it gets the standard one and becomes v2.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.version = Self.currentVersion
        self.name = try container.decode(String.self, forKey: .name)
        self.layouts = try container.decode([IslandSize: IslandLayout].self, forKey: .layouts)
        self.behavior = try container.decodeIfPresent(IslandBehavior.self, forKey: .behavior) ?? .standard
    }

    /// A new, empty island.
    public static func empty(named name: String) -> IslandDocument {
        IslandDocument(name: name, layouts: [:])
    }

    /// The layout for a size, empty when that size isn't designed yet.
    public func layout(for size: IslandSize) -> IslandLayout {
        layouts[size] ?? IslandLayout()
    }
}
