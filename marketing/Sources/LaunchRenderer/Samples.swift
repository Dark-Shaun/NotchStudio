import IslandKit
import IslandUI

/// Believable made-up data, so nobody's real calendar or music appears.
enum Samples {
    static let track = NowPlayingTrack(title: "Night Drive", artist: "Lofi Studio", isPlaying: true, source: .spotify)
    static let sessionSeconds = 25 * 60

    /// The island while a 25-minute focus session runs, `elapsed` seconds in.
    static func live(elapsed: Double, written: Int = 640) -> WidgetLiveData {
        WidgetLiveData(
            timerRemaining: clock(remaining: Double(sessionSeconds) - elapsed),
            timerProgress: elapsed / Double(sessionSeconds),
            music: .track(track),
            meeting: .meeting(title: "Design review", when: "in 12 min", short: "12m"),
            words: .progress(written: written, goal: 1000)
        )
    }

    static func timer(elapsed: Double) -> RuntimeTimerState {
        .running(remaining: clock(remaining: Double(sessionSeconds) - elapsed))
    }

    static func clock(remaining: Double) -> String {
        let seconds = max(0, Int(remaining.rounded(.up)))
        return String(format: "%d:%02d", seconds / 60, seconds % 60)
    }

    /// Order in which the video drags widgets onto the empty island.
    static let dropOrder: [WidgetKind] = [.focusTimer, .nowPlaying, .nextMeeting, .wordGoal]

    /// The editor after `count` widgets have been dropped (the newest one selected).
    /// Below four, the other sizes aren't designed yet, as in a fresh island.
    static func editor(dropped count: Int) -> EditorState {
        var document = IslandTemplates.writer
        let tiles = document.layout(for: .large).tiles
        let kept = dropOrder.prefix(count).compactMap { kind in tiles.first { $0.widget == kind } }
        document.layouts = [.large: IslandLayout(tiles: kept)]
        document.name = "My island"
        return EditorState(
            document: document,
            size: .large,
            selectedTileID: kept.last?.id,
            canUndo: count > 0,
            fileName: "My island"
        )
    }

    /// The finished island in one of its sizes, nothing selected.
    static func editor(finishedAt size: IslandSize, selecting widget: WidgetKind? = nil) -> EditorState {
        var document = IslandTemplates.writer
        document.name = "My island"
        let selected = widget.flatMap { kind in document.layout(for: size).tiles.first { $0.widget == kind }?.id }
        return EditorState(
            document: document,
            size: size,
            selectedTileID: selected,
            canUndo: true,
            fileName: "My island"
        )
    }
}
