import Foundation

/// Where a song comes from. New sources (for example, anything playing system-wide) plug in here.
public enum NowPlayingSource: String, CaseIterable, Sendable, Hashable {
    case spotify
    case music

    /// Name shown in the menu and for accessibility.
    public var displayName: String {
        switch self {
        case .spotify: "Spotify"
        case .music: "Music"
        }
    }
}

/// The song a source reports.
public struct NowPlayingTrack: Equatable, Sendable {
    public var title: String
    public var artist: String
    public var isPlaying: Bool
    public var source: NowPlayingSource

    public init(title: String, artist: String, isPlaying: Bool, source: NowPlayingSource) {
        self.title = title
        self.artist = artist
        self.isPlaying = isPlaying
        self.source = source
    }
}

/// Reads the announcement Spotify and the Music app post when playback changes
/// ("Name", "Artist", "Player State"). Untrusted input: only strings are read, and they're
/// trimmed and length-limited.
public enum NowPlayingParser {
    /// Longest title or artist kept.
    public static let maxTextLength = 120

    /// The track in an announcement, or `nil` when stopped or there's no song name.
    public static func track(from info: [AnyHashable: Any], source: NowPlayingSource) -> NowPlayingTrack? {
        let state = (info["Player State"] as? String)?.lowercased()
        guard state != "stopped", let title = clean(info["Name"]), !title.isEmpty else { return nil }
        return NowPlayingTrack(
            title: title,
            artist: clean(info["Artist"]) ?? "",
            isPlaying: state == "playing",
            source: source
        )
    }

    private static func clean(_ value: Any?) -> String? {
        guard let text = value as? String else { return nil }
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return String(trimmed.prefix(maxTextLength))
    }
}

/// Keeps the latest track per source and decides what the notch shows: a playing source beats
/// a paused one, the most recent change wins among equals, and stopped sources are dropped.
/// Order is tracked with a counter, not a clock, so it's deterministic.
public struct NowPlayingBoard: Equatable, Sendable {
    private var entries: [NowPlayingSource: (track: NowPlayingTrack, order: Int)] = [:]
    private var counter = 0

    public init() {}

    /// Records a source's latest state; `nil` means it stopped or quit.
    public mutating func update(_ source: NowPlayingSource, with track: NowPlayingTrack?) {
        counter += 1
        entries[source] = track.map { ($0, counter) }
    }

    public var current: NowPlayingTrack? {
        entries.values.max { lhs, rhs in
            if lhs.track.isPlaying != rhs.track.isPlaying { return rhs.track.isPlaying }
            return lhs.order < rhs.order
        }?.track
    }

    public static func == (lhs: NowPlayingBoard, rhs: NowPlayingBoard) -> Bool {
        lhs.current == rhs.current && lhs.entries.keys == rhs.entries.keys
    }
}
