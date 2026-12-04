public import Observation

/// Where the timer reads the time. The app uses the real clock; tests use one they move by hand.
@MainActor
public protocol TimeSource: AnyObject {
    var now: ContinuousClock.Instant { get }
}

/// The real clock. `ContinuousClock` keeps counting while the Mac sleeps and ignores
/// wall-clock changes, so a countdown stays right across sleep and time-zone changes.
@MainActor
public final class SystemTime: TimeSource {
    public init() {}
    public var now: ContinuousClock.Instant { ContinuousClock.now }
}

/// Every state the focus timer can be in.
public enum FocusTimerPhase: Equatable, Sendable {
    case idle
    /// Counting down to `endsAt`.
    case running(endsAt: ContinuousClock.Instant, total: Duration)
    case paused(remaining: Duration, total: Duration)
    case finished(total: Duration)
}

/// The focus timer behind the Focus timer widget when an island runs in the notch.
/// It stores the deadline, never a counter: remaining time is always `endsAt - now`, so missed
/// screen refreshes or sleep can't make it wrong. Invalid actions return `false`, never crash.
@MainActor
@Observable
public final class FocusTimer {
    public private(set) var phase: FocusTimerPhase = .idle
    @ObservationIgnored private let time: any TimeSource

    public init(time: any TimeSource) {
        self.time = time
    }

    /// The end time while running (used to schedule the finish).
    public var deadline: ContinuousClock.Instant? {
        if case .running(let endsAt, _) = phase { endsAt } else { nil }
    }

    public var isRunning: Bool { deadline != nil }
    public var isPaused: Bool { if case .paused = phase { true } else { false } }
    public var isFinished: Bool { if case .finished = phase { true } else { false } }
    /// A session exists (running, paused or finished).
    public var isActive: Bool { phase != .idle }

    public var remaining: Duration {
        switch phase {
        case .idle, .finished: .zero
        case .paused(let remaining, _): remaining
        case .running(let endsAt, _): max(.zero, endsAt - time.now)
        }
    }

    /// Share of the session done, 0...1.
    public var progress: Double {
        switch phase {
        case .idle: 0
        case .finished: 1
        case .running(_, let total), .paused(_, let total):
            total > .zero ? min(1, max(0, 1 - remaining / total)) : 0
        }
    }

    @discardableResult
    public func start(minutes: Int) -> Bool {
        guard minutes > 0 else { return false }
        switch phase {
        case .idle, .finished:
            let total = Duration.seconds(minutes * 60)
            phase = .running(endsAt: time.now + total, total: total)
            return true
        case .running, .paused:
            return false
        }
    }

    @discardableResult
    public func pause() -> Bool {
        guard case .running(_, let total) = phase else { return false }
        phase = .paused(remaining: remaining, total: total)
        return true
    }

    @discardableResult
    public func resume() -> Bool {
        guard case .paused(let remaining, let total) = phase else { return false }
        phase = .running(endsAt: time.now + remaining, total: total)
        return true
    }

    /// Stops a session or dismisses a finished one.
    public func stop() {
        phase = .idle
    }

    /// Brings the phase up to date with the clock. Returns `true` exactly once, when the
    /// session finishes. Safe to call any number of times (on a tick, on wake).
    @discardableResult
    public func refresh() -> Bool {
        guard case .running(let endsAt, let total) = phase, time.now >= endsAt else { return false }
        phase = .finished(total: total)
        return true
    }

    /// What the Focus timer widget shows.
    public var liveData: WidgetLiveData {
        switch phase {
        case .idle: WidgetLiveData(timerRemaining: "Ready", timerProgress: 0)
        case .finished: WidgetLiveData(timerRemaining: "Done", timerProgress: 1)
        case .running, .paused:
            WidgetLiveData(timerRemaining: Self.text(for: remaining), timerProgress: progress, isPaused: isPaused)
        }
    }

    /// `m:ss`, or `h:mm:ss` from an hour; partial seconds round up so it never shows 0:00 early.
    public nonisolated static func text(for duration: Duration) -> String {
        let components = duration.components
        let wholeSeconds = Int(components.seconds) + (components.attoseconds > 0 ? 1 : 0)
        let hours = wholeSeconds / 3600
        let minutes = (wholeSeconds % 3600) / 60
        let seconds = wholeSeconds % 60
        func two(_ value: Int) -> String { value < 10 ? "0\(value)" : "\(value)" }
        return hours > 0 ? "\(hours):\(two(minutes)):\(two(seconds))" : "\(minutes):\(two(seconds))"
    }
}
