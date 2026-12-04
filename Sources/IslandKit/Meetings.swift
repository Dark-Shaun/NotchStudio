public import Foundation

/// A calendar event, copied out of EventKit so the rules are testable without it.
public struct CalendarEvent: Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
    public var isAllDay: Bool

    public init(title: String, start: Date, end: Date, isAllDay: Bool) {
        self.title = title
        self.start = start
        self.end = end
        self.isAllDay = isAllDay
    }
}

/// The meeting the Next meeting tile shows.
public struct UpcomingMeeting: Equatable, Sendable {
    public var title: String
    public var start: Date
    public var end: Date
}

/// Picks the next meeting: the soonest timed event today that hasn't ended (one in progress
/// counts). All-day events and anything after today are skipped.
public enum MeetingPicker {
    public static func next(from events: [CalendarEvent], now: Date, timeZone: TimeZone) -> UpcomingMeeting? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = timeZone
        let endOfToday = calendar.startOfDay(for: now).addingTimeInterval(24 * 60 * 60)
        return
            events
            .filter { !$0.isAllDay && $0.end > now && $0.start < endOfToday }
            .min { $0.start < $1.start }
            .map { event in
                let title = event.title.trimmingCharacters(in: .whitespacesAndNewlines)
                return UpcomingMeeting(
                    title: title.isEmpty ? "Meeting" : String(title.prefix(NowPlayingParser.maxTextLength)),
                    start: event.start,
                    end: event.end
                )
            }
    }
}

/// How a meeting's time reads: "now", "in 12 min" (within the hour, rounded up), or "at 3:30 PM".
public struct MeetingFormat: Sendable {
    public var timeZone: TimeZone
    public var locale: Locale

    public init(timeZone: TimeZone = .current, locale: Locale = .current) {
        self.timeZone = timeZone
        self.locale = locale
    }

    /// Within this many minutes the tile counts down; later it shows the clock time.
    public static let countdownMinutes = 60

    public func when(_ meeting: UpcomingMeeting, now: Date) -> String {
        if let minutes = minutesUntil(meeting, now: now) {
            return minutes == 0 ? "now" : "in \(minutes) min"
        }
        return "at \(formatter(template: "jmm").string(from: meeting.start))"
    }

    /// For tiny tiles: "now", "12m" or "3:30".
    public func short(_ meeting: UpcomingMeeting, now: Date) -> String {
        if let minutes = minutesUntil(meeting, now: now) {
            return minutes == 0 ? "now" : "\(minutes)m"
        }
        let full = formatter(template: "jmm")
        full.dateFormat = full.dateFormat.replacingOccurrences(of: "a", with: "")
            .trimmingCharacters(in: .whitespaces.union(CharacterSet(charactersIn: "\u{202F}")))
        return full.string(from: meeting.start)
    }

    /// Minutes until the start (0 when started), or `nil` when it's more than an hour away.
    private func minutesUntil(_ meeting: UpcomingMeeting, now: Date) -> Int? {
        let seconds = meeting.start.timeIntervalSince(now)
        guard seconds > 0 else { return 0 }
        let minutes = Int((seconds / 60).rounded(.up))
        return minutes <= Self.countdownMinutes ? minutes : nil
    }

    private func formatter(template: String) -> DateFormatter {
        let formatter = DateFormatter()
        formatter.locale = locale
        formatter.timeZone = timeZone
        formatter.setLocalizedDateFormatFromTemplate(template)
        return formatter
    }
}
