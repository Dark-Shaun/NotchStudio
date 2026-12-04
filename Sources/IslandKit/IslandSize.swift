/// The four island sizes. Each size is designed separately in a document.
public enum IslandSize: String, CaseIterable, Codable, CodingKeyRepresentable, Sendable {
    case compact
    case medium
    case large
    case wings

    /// Label shown in the size switcher.
    public var displayName: String {
        switch self {
        case .compact: "Compact"
        case .medium: "Medium"
        case .large: "Large"
        case .wings: "Wings"
        }
    }

    /// Geometry for this size. The numbers are the v1 format's contract (docs/PLAN.md).
    public var spec: IslandSizeSpec {
        switch self {
        case .compact:
            IslandSizeSpec(
                islandSize: GridSize(width: 300, height: 70),
                insets: EdgeInsets(top: 34, leading: 10, bottom: 6, trailing: 10),
                cornerRadius: 20,
                gridStep: 10
            )
        case .medium:
            IslandSizeSpec(
                islandSize: GridSize(width: 400, height: 150),
                insets: EdgeInsets(top: 38, leading: 15, bottom: 12, trailing: 15),
                cornerRadius: 26,
                gridStep: 10
            )
        case .large:
            IslandSizeSpec(
                islandSize: GridSize(width: 540, height: 250),
                insets: EdgeInsets(top: 44, leading: 20, bottom: 16, trailing: 20),
                cornerRadius: 30,
                gridStep: 10
            )
        case .wings:
            IslandSizeSpec(
                islandSize: GridSize(width: 400, height: 32),
                insets: EdgeInsets(top: 4, leading: 8, bottom: 4, trailing: 8),
                cornerRadius: 12,
                gridStep: 4,
                notchExclusionWidth: 200
            )
        }
    }
}

/// Insets in whole points.
public struct EdgeInsets: Hashable, Sendable {
    public var top: Int
    public var leading: Int
    public var bottom: Int
    public var trailing: Int

    public init(top: Int, leading: Int, bottom: Int, trailing: Int) {
        self.top = top
        self.leading = leading
        self.bottom = bottom
        self.trailing = trailing
    }
}

/// The geometry of one island size: outer size, where tiles may go, and the snap grid.
public struct IslandSizeSpec: Hashable, Sendable {
    /// The whole black island, including the part hidden behind the notch.
    public let islandSize: GridSize
    /// Distance from the island's edges to the content area that holds tiles.
    public let insets: EdgeInsets
    /// Radius of the island's two bottom corners.
    public let cornerRadius: Int
    /// Tiles snap to multiples of this many points.
    public let gridStep: Int
    /// The notch area inside the content area that tiles must leave empty (Wings only).
    public let notchExclusion: GridRect?

    init(islandSize: GridSize, insets: EdgeInsets, cornerRadius: Int, gridStep: Int, notchExclusionWidth: Int? = nil) {
        self.islandSize = islandSize
        self.insets = insets
        self.cornerRadius = cornerRadius
        self.gridStep = gridStep
        let content = GridSize(
            width: islandSize.width - insets.leading - insets.trailing,
            height: islandSize.height - insets.top - insets.bottom
        )
        self.notchExclusion = notchExclusionWidth.map { width in
            GridRect(x: (content.width - width) / 2, y: 0, width: width, height: content.height)
        }
    }

    /// The area tiles live in, in content coordinates.
    public var contentSize: GridSize {
        GridSize(
            width: islandSize.width - insets.leading - insets.trailing,
            height: islandSize.height - insets.top - insets.bottom
        )
    }

    /// The content area as a rectangle at the origin.
    public var contentRect: GridRect { GridRect(origin: GridPoint(x: 0, y: 0), size: contentSize) }
}

/// The nominal notch drawn in the editor (MacBook Pro 14", in points). The runtime reads the real one.
public enum NominalNotch {
    public static let size = GridSize(width: 190, height: 32)
}
