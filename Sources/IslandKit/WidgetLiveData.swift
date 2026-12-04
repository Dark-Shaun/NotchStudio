/// What the Now playing tile shows.
public enum MusicDisplay: Equatable, Sendable {
    /// The editor's fixed sample song.
    case sample
    /// In the notch with nothing playing.
    case nothing
    case track(NowPlayingTrack)
}

/// What the Next meeting tile shows.
public enum MeetingDisplay: Equatable, Sendable {
    case sample
    /// Calendar access hasn't been allowed.
    case needsAccess
    case noneToday
    /// `when` is "in 12 min" / "at 3:30 PM" / "now"; `short` is "12m" / "3:30" / "now".
    case meeting(title: String, when: String, short: String)
}

/// What the Word goal tile shows.
public enum WordsDisplay: Equatable, Sendable {
    case sample
    /// No document or goal chosen yet.
    case needsSetup
    /// Words written today and the daily goal.
    case progress(written: Int, goal: Int)
}

/// The values widgets draw. The editor uses `.sample`; the notch runtime passes live values.
public struct WidgetLiveData: Equatable, Sendable {
    /// `18:20`-style remaining time.
    public var timerRemaining: String
    /// Share of the session done, 0...1.
    public var timerProgress: Double
    /// True while the timer is paused, so the widget can dim.
    public var isPaused: Bool
    public var music: MusicDisplay
    public var meeting: MeetingDisplay
    public var words: WordsDisplay

    public init(
        timerRemaining: String,
        timerProgress: Double,
        isPaused: Bool = false,
        music: MusicDisplay = .sample,
        meeting: MeetingDisplay = .sample,
        words: WordsDisplay = .sample
    ) {
        self.timerRemaining = timerRemaining
        self.timerProgress = timerProgress
        self.isPaused = isPaused
        self.music = music
        self.meeting = meeting
        self.words = words
    }

    /// The fixed sample values the editor shows (static, so an idle editor uses no CPU).
    public static let sample = WidgetLiveData(
        timerRemaining: WidgetSample.timerRemaining,
        timerProgress: WidgetSample.timerProgress
    )

    /// Only the part a widget uses, so a tile's inputs change only when its own data does and
    /// SwiftUI can skip redrawing the rest (the timer ticks every second; the rest change rarely).
    public func relevant(to widget: WidgetKind) -> WidgetLiveData {
        var data = Self.sample
        switch widget {
        case .focusTimer:
            data.timerRemaining = timerRemaining
            data.timerProgress = timerProgress
            data.isPaused = isPaused
        case .nowPlaying: data.music = music
        case .nextMeeting: data.meeting = meeting
        case .wordGoal: data.words = words
        }
        return data
    }
}
