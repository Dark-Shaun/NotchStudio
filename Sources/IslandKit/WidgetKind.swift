/// The closed widget catalog. A file naming any other widget is refused, so nothing
/// (a person or, later, the AI) can invent widgets the runtime can't draw.
public enum WidgetKind: String, CaseIterable, Codable, Sendable {
    case focusTimer
    case wordGoal
    case nowPlaying
    case nextMeeting

    /// Name shown in the widget library and properties panel.
    public var displayName: String {
        switch self {
        case .focusTimer: "Focus timer"
        case .wordGoal: "Word goal"
        case .nowPlaying: "Now playing"
        case .nextMeeting: "Next meeting"
        }
    }

    /// SF Symbol name for the library and tiles. Plain strings keep Core free of SwiftUI.
    public var symbolName: String {
        switch self {
        case .focusTimer: "timer"
        case .wordGoal: "text.alignleft"
        case .nowPlaying: "music.note"
        case .nextMeeting: "calendar"
        }
    }

    /// Smallest tile that still shows something readable (the tiny density).
    public var minimumSize: GridSize {
        switch self {
        case .focusTimer: GridSize(width: 40, height: 24)
        case .wordGoal, .nowPlaying: GridSize(width: 60, height: 24)
        case .nextMeeting: GridSize(width: 70, height: 24)
        }
    }

    /// The size a freshly dropped tile gets in each island size.
    public func defaultSize(in size: IslandSize) -> GridSize {
        switch (size, self) {
        case (.compact, .focusTimer): GridSize(width: 100, height: 30)
        case (.compact, _): GridSize(width: 140, height: 30)
        case (.medium, .focusTimer): GridSize(width: 100, height: 100)
        case (.medium, _): GridSize(width: 200, height: 45)
        case (.large, .focusTimer): GridSize(width: 200, height: 190)
        case (.large, _): GridSize(width: 240, height: 60)
        case (.wings, .focusTimer): GridSize(width: 80, height: 24)
        case (.wings, _): GridSize(width: 88, height: 24)
        }
    }
}

/// How much a widget shows, chosen from its tile's size so one widget works from Wings to Large.
public enum WidgetDensity: Sendable, Equatable {
    /// One line: icon and a value.
    case tiny
    /// A compact row or two.
    case small
    /// The full layout (for the timer: the big ring).
    case regular

    /// Density thresholds in points.
    public static let smallMinimumHeight = 40
    public static let regularMinimumHeight = 90
    public static let regularMinimumWidth = 90

    public init(for size: GridSize) {
        if size.height < Self.smallMinimumHeight {
            self = .tiny
        } else if size.height < Self.regularMinimumHeight || size.width < Self.regularMinimumWidth {
            self = .small
        } else {
            self = .regular
        }
    }
}
