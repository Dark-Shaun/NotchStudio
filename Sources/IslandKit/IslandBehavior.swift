/// When a published island shows in the notch (set per island in Notch Studio).
public enum IslandTrigger: String, CaseIterable, Codable, Sendable {
    /// Wings only during a focus session.
    case whileTimerRuns
    /// Wings beside the notch all the time.
    case always
    /// Invisible until the pointer reaches the notch.
    case hoverOnly

    /// Label in the properties panel.
    public var displayName: String {
        switch self {
        case .whileTimerRuns: "While a timer runs"
        case .always: "Always"
        case .hoverOnly: "Only on hover"
        }
    }
}

/// An island's display behavior. Saved in the file from format version 2.
public struct IslandBehavior: Hashable, Sendable, Codable {
    public var trigger: IslandTrigger
    /// When true, an expanded island folds back to its resting stage after
    /// `collapseDelaySeconds`, even if the pointer stays on it.
    public var collapsesAfterDelay: Bool

    public init(trigger: IslandTrigger, collapsesAfterDelay: Bool) {
        self.trigger = trigger
        self.collapsesAfterDelay = collapsesAfterDelay
    }

    /// What version 1 files and new islands get.
    public static let standard = IslandBehavior(trigger: .whileTimerRuns, collapsesAfterDelay: false)
    /// The auto-collapse delay, in seconds.
    public static let collapseDelaySeconds = 3
}

/// What the notch shows for a published island at a moment in time.
public enum IslandStage: Sendable, Equatable {
    /// Nothing beyond the hardware notch.
    case hidden
    /// The Wings layout beside the notch.
    case wings
    /// The Large layout hanging from the notch.
    case large
}

extension IslandDocument {
    /// The display rule shared by the notch runtime and the preview. Hover expands to Large unless the
    /// auto-collapse delay has passed; at rest the trigger decides. Undesigned sizes fall back
    /// (no Wings rests hidden; no Large expands to Wings).
    public func stage(isTimerActive: Bool, isHovered: Bool, isCollapsedByDelay: Bool = false) -> IslandStage {
        let hasWings = !layout(for: .wings).tiles.isEmpty
        let hasLarge = !layout(for: .large).tiles.isEmpty
        let resting: IslandStage =
            switch behavior.trigger {
            case .whileTimerRuns: isTimerActive && hasWings ? .wings : .hidden
            case .always: hasWings ? .wings : .hidden
            case .hoverOnly: .hidden
            }
        guard isHovered, !isCollapsedByDelay else { return resting }
        if hasLarge { return .large }
        return hasWings ? .wings : resting
    }
}
