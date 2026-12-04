import AppKit
import CoreServices
import EventKit
import Foundation
import IslandKit
import IslandUI
import Observation

/// Checks and requests the access an island's widgets need, at Publish time. Nothing here asks
/// macOS for anything until the user clicks a button in the Publish checklist.
@MainActor
@Observable
final class AccessCoordinator {
    /// Whether Notch Studio may control each music app (refreshed on demand; never asks).
    private var musicStatus: [String: OSStatus] = [:]
    @ObservationIgnored private let runtime: IslandRuntime
    // App-lifetime observer: never removed because the coordinator lives as long as the app.
    @ObservationIgnored private var launchObserver: (any NSObjectProtocol)?

    private static let musicApps = ["com.apple.Music", "com.spotify.client"]

    init(runtime: IslandRuntime) {
        self.runtime = runtime
        launchObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didLaunchApplicationNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshMusic() }
        }
    }

    /// True when this access is already allowed (Publish then skips the checklist).
    func isGranted(_ kind: AccessKind) -> Bool {
        if case .granted = status(of: kind) { true } else { false }
    }

    func items(for kinds: [AccessKind]) -> [AccessItem] {
        kinds.map { AccessItem(kind: $0, status: status(of: $0)) }
    }

    func refresh() {
        runtime.calendar.refreshAuthorization()
        refreshMusic()
    }

    func request(_ kind: AccessKind) {
        switch kind {
        case .calendar:
            if status(of: .calendar) == .denied { openSettings(kind) } else { runtime.calendar.requestAccess() }
        case .wordDocument:
            runtime.words.chooseDocument()
        case .musicControl:
            requestMusic()
        }
    }

    func openSettings(_ kind: AccessKind) {
        let pane = kind == .calendar ? "Privacy_Calendars" : "Privacy_Automation"
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?\(pane)") {
            NSWorkspace.shared.open(url)
        }
    }

    private func status(of kind: AccessKind) -> AccessStatus {
        switch kind {
        case .calendar:
            // Read the monitor's observable flag first so the checklist updates the moment the
            // user answers the prompt.
            if runtime.calendar.isAllowed { return .granted(detail: "Allowed") }
            switch EKEventStore.authorizationStatus(for: .event) {
            case .fullAccess: return .granted(detail: "Allowed")
            case .notDetermined: return .needed
            default: return .denied
            }
        case .wordDocument:
            guard let name = runtime.words.documentName else { return .needed }
            return .granted(detail: "Counting: \(name) \u{00B7} goal \(WidgetSample.grouped(runtime.words.goal))")
        case .musicControl:
            return musicAccessStatus
        }
    }

    private var installedMusicApps: [String] {
        Self.musicApps.filter { NSWorkspace.shared.urlForApplication(withBundleIdentifier: $0) != nil }
    }

    private var musicAccessStatus: AccessStatus {
        let statuses = installedMusicApps.compactMap { id in musicStatus[id].map { (id, $0) } }
        let allowed = statuses.filter { $0.1 == noErr }.map { $0.0 == "com.apple.Music" ? "Music" : "Spotify" }
        if !allowed.isEmpty { return .granted(detail: "Allowed for \(allowed.joined(separator: " and "))") }
        if statuses.contains(where: { $0.1 == OSStatus(errAEEventNotPermitted) }) { return .denied }
        if statuses.contains(where: { $0.1 == OSStatus(errAEEventWouldRequireUserConsent) }) { return .needed }
        return .waiting(hint: "Open Music or Spotify first, then click Allow.")
    }

    /// Checks without asking (no prompt).
    private func refreshMusic() {
        for id in installedMusicApps {
            Task.detached { [weak self] in
                let status = Self.automationStatus(for: id, ask: false)
                await self?.setMusicStatus(status, for: id)
            }
        }
    }

    /// Shows macOS's own prompt for each running music app; opens Music when none is running.
    private func requestMusic() {
        let running = installedMusicApps.filter { id in
            !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty
        }
        guard !running.isEmpty else {
            if let music = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Music") {
                NSWorkspace.shared.openApplication(at: music, configuration: NSWorkspace.OpenConfiguration())
            }
            return
        }
        if musicAccessStatus == .denied { return openSettings(.musicControl) }
        for id in running {
            // Asking the app for something harmless (its play state) is what reliably makes
            // macOS show its "wants to control" question; the permission check alone may not.
            var error: NSDictionary?
            NSAppleScript(source: "tell application id \"\(id)\" to get player state")?.executeAndReturnError(&error)
            // Trust the real answer: no error means macOS allowed it.
            let code = (error?[NSAppleScript.errorNumber] as? Int).map(OSStatus.init) ?? noErr
            setMusicStatus(code, for: id)
        }
    }

    private func setMusicStatus(_ status: OSStatus, for id: String) {
        musicStatus[id] = status
    }

    /// Asks macOS whether Apple Events to `bundleID` are allowed; with `ask`, shows the prompt.
    /// Runs off the main thread because the prompt blocks until the user answers.
    nonisolated private static func automationStatus(for bundleID: String, ask: Bool) -> OSStatus {
        let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        guard let desc = target.aeDesc else { return OSStatus(procNotFound) }
        return AEDeterminePermissionToAutomateTarget(desc, typeWildCard, typeWildCard, ask)
    }
}
