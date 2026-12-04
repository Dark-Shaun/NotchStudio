/// Something an island's widgets need the user to allow before they can show real data.
public enum AccessKind: CaseIterable, Sendable, Hashable {
    /// Next meeting: read today's calendar events.
    case calendar
    /// Word goal: the document to count.
    case wordDocument
    /// Now playing: control Music and Spotify (play/pause/skip).
    case musicControl

    /// Title in the Publish checklist.
    public var title: String {
        switch self {
        case .calendar: "Calendar"
        case .wordDocument: "Word goal document"
        case .musicControl: "Music controls"
        }
    }

    /// Why it's needed, in plain words.
    public var reason: String {
        switch self {
        case .calendar: "Shows your next meeting. Meeting details stay on your Mac."
        case .wordDocument: "Counts the words you write today in the document you choose."
        case .musicControl: "Lets the play, pause and skip buttons control Music and Spotify."
        }
    }
}

/// Which access an island needs: one entry per kind its widgets use (in any size), in a fixed
/// order. Asked for at Publish time, so nothing is requested until it's actually used.
public enum AccessNeeds {
    public static func required(for document: IslandDocument) -> [AccessKind] {
        let widgets = Set(document.layouts.values.flatMap { $0.tiles.map(\.widget) })
        return AccessKind.allCases.filter { kind in
            switch kind {
            case .calendar: widgets.contains(.nextMeeting)
            case .wordDocument: widgets.contains(.wordGoal)
            case .musicControl: widgets.contains(.nowPlaying)
            }
        }
    }
}
