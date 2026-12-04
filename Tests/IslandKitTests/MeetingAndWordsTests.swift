import Foundation
import IslandKit
import Testing

private let utc = TimeZone(identifier: "UTC") ?? .current
private let english = Locale(identifier: "en_US")

/// 2026-11-27 10:00 UTC.
private let now = Date(timeIntervalSince1970: 1_795_773_600)

private func event(
    _ title: String,
    startsIn minutes: Double,
    lasts length: Double = 30,
    allDay: Bool = false
)
    -> CalendarEvent
{
    CalendarEvent(
        title: title,
        start: now.addingTimeInterval(minutes * 60),
        end: now.addingTimeInterval((minutes + length) * 60),
        isAllDay: allDay
    )
}

@Suite("Next meeting")
struct MeetingTests {
    @Test("The soonest meeting that hasn't ended is next")
    func picksSoonest() {
        let next = MeetingPicker.next(
            from: [event("Later", startsIn: 90), event("Soon", startsIn: 12)],
            now: now,
            timeZone: utc
        )
        #expect(next?.title == "Soon")
    }

    @Test("A meeting in progress counts; finished and all-day ones don't")
    func ongoingCountsOthersDont() {
        let events = [
            event("Done", startsIn: -60, lasts: 30), event("Holiday", startsIn: -600, lasts: 1440, allDay: true),
            event("Now", startsIn: -10, lasts: 30),
        ]
        #expect(MeetingPicker.next(from: events, now: now, timeZone: utc)?.title == "Now")
    }

    @Test("Meetings after today are left for tomorrow")
    func onlyToday() {
        #expect(MeetingPicker.next(from: [event("Tomorrow", startsIn: 15 * 60)], now: now, timeZone: utc) == nil)
    }

    @Test("A meeting with no title gets a plain one")
    func untitled() {
        #expect(MeetingPicker.next(from: [event("  ", startsIn: 5)], now: now, timeZone: utc)?.title == "Meeting")
    }

    @Test("When text: now, in N min (rounded up), or the clock time")
    func whenText() throws {
        let format = MeetingFormat(timeZone: utc, locale: english)
        let ongoing = try #require(MeetingPicker.next(from: [event("A", startsIn: -5)], now: now, timeZone: utc))
        #expect(format.when(ongoing, now: now) == "now")
        let soon = try #require(MeetingPicker.next(from: [event("A", startsIn: 11.5)], now: now, timeZone: utc))
        #expect(format.when(soon, now: now) == "in 12 min")
        #expect(format.short(soon, now: now) == "12m")
        let later = try #require(MeetingPicker.next(from: [event("A", startsIn: 330)], now: now, timeZone: utc))
        #expect(format.when(later, now: now) == "at 3:30\u{202F}PM")
        #expect(format.short(later, now: now) == "3:30")
    }
}

@Suite("Word goal")
struct WordGoalTests {
    @Test("Words are runs of letters or digits; punctuation and markdown marks aren't words")
    func counting() {
        #expect(WordCounter.count("Hello, world!  It's 2026.") == 4)
        #expect(WordCounter.count("# Title\n\n- one\n- two *three*") == 4)
        #expect(WordCounter.count("   \n\t ") == 0)
        #expect(WordCounter.count("café naïve 東京") == 3)
    }

    @Test("The first count of the day becomes today's starting point")
    func firstCountOfDay() {
        let progress = DailyWords.update(count: 5_000, on: "2026-11-27", previous: nil)
        #expect(progress == DailyWords(day: "2026-11-27", startCount: 5_000, written: 0))
    }

    @Test("Later counts the same day show words written today")
    func sameDay() {
        let start = DailyWords(day: "2026-11-27", startCount: 5_000, written: 0)
        #expect(DailyWords.update(count: 5_340, on: "2026-11-27", previous: start).written == 340)
    }

    @Test("Deleting below the starting point shows zero, not negative")
    func neverNegative() {
        let start = DailyWords(day: "2026-11-27", startCount: 5_000, written: 0)
        #expect(DailyWords.update(count: 4_800, on: "2026-11-27", previous: start).written == 0)
    }

    @Test("A new day starts again from the current count")
    func newDay() {
        let yesterday = DailyWords(day: "2026-11-26", startCount: 1_000, written: 900)
        #expect(
            DailyWords.update(count: 1_900, on: "2026-11-27", previous: yesterday)
                == DailyWords(day: "2026-11-27", startCount: 1_900, written: 0)
        )
    }
}
