import AppKit
import EventKit
import Foundation
import IslandKit
import Observation
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "calendar")

/// Reads today's events from the Calendar app (read-only) for the Next meeting widget.
/// Asks for access only when an island with that widget runs. No polling: it re-reads when the
/// calendar changes, on wake, and when the current meeting ends. Meeting names are never logged.
@MainActor
@Observable
final class CalendarMonitor {
    private(set) var meeting: UpcomingMeeting?
    private(set) var isAllowed = false
    private(set) var hasAsked = false

    @ObservationIgnored private let store = EKEventStore()
    @ObservationIgnored private var refreshTask: Task<Void, Never>?
    // App-lifetime observers: never removed because the monitor lives as long as the app.
    @ObservationIgnored private var tokens: [any NSObjectProtocol] = []

    init() {
        isAllowed = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        hasAsked = EKEventStore.authorizationStatus(for: .event) != .notDetermined
        tokens.append(
            NotificationCenter.default.addObserver(forName: .EKEventStoreChanged, object: store, queue: .main) {
                [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            }
        )
        tokens.append(
            NSWorkspace.shared.notificationCenter.addObserver(
                forName: NSWorkspace.didWakeNotification,
                object: nil,
                queue: .main
            ) { [weak self] _ in
                MainActor.assumeIsolated { self?.reload() }
            }
        )
        reload()
    }

    /// What the tile shows, formatted for right now.
    func display(now: Date = Date()) -> MeetingDisplay {
        guard isAllowed else { return .needsAccess }
        guard let meeting, meeting.end > now else { return .noneToday }
        let format = MeetingFormat()
        return .meeting(
            title: meeting.title,
            when: format.when(meeting, now: now),
            short: format.short(meeting, now: now)
        )
    }

    /// Asks macOS for calendar access (from the Publish checklist's Allow button).
    func requestAccess() {
        hasAsked = true
        Task { [weak self] in
            guard let self else { return }
            do {
                isAllowed = try await store.requestFullAccessToEvents()
            } catch {
                logger.error("Calendar access request failed")
            }
            reload()
        }
    }

    /// Re-reads whether access is allowed (it can change in System Settings at any time).
    func refreshAuthorization() {
        reload()
    }

    private func reload() {
        isAllowed = EKEventStore.authorizationStatus(for: .event) == .fullAccess
        guard isAllowed else {
            meeting = nil
            return
        }
        let now = Date()
        let calendar = Calendar.current
        let endOfDay = calendar.startOfDay(for: now).addingTimeInterval(24 * 60 * 60)
        let predicate = store.predicateForEvents(
            withStart: now.addingTimeInterval(-12 * 60 * 60),
            end: endOfDay,
            calendars: nil
        )
        let events = store.events(matching: predicate).map {
            CalendarEvent(title: $0.title ?? "", start: $0.startDate, end: $0.endDate, isAllDay: $0.isAllDay)
        }
        meeting = MeetingPicker.next(from: events, now: now, timeZone: .current)
        scheduleRefresh()
    }

    /// Re-reads when the current meeting ends (so the next one appears), or at midnight.
    private func scheduleRefresh() {
        refreshTask?.cancel()
        let now = Date()
        let midnight = Calendar.current.startOfDay(for: now).addingTimeInterval(24 * 60 * 60)
        let next = min(meeting?.end ?? midnight, midnight)
        let seconds = max(1, next.timeIntervalSince(now) + 1)
        refreshTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
            self?.reload()
        }
    }
}
