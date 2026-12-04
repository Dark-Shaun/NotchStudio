import AppKit
import Foundation
import IslandKit
import IslandUI
import Observation
import SwiftUI
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "runtime")

/// Keeps the published island in the notch every day, with the built-in focus timer.
/// At rest the island's trigger decides what shows; hover expands to the Large design with the
/// timer controls. No polling: the window changes only on hover, timer or design changes, and
/// the countdown redraws once a second only while a timer runs and the island is visible.
@MainActor
@Observable
final class IslandRuntime {
    private(set) var island: IslandDocument?
    let timer = FocusTimer(time: SystemTime())
    let music = NowPlayingMonitor()
    let calendar = CalendarMonitor()
    let words = WordGoalMonitor()
    private(set) var isHovered = false
    private var isCollapsedByDelay = false
    /// Hidden while "Preview on my Mac" uses the notch.
    private var isSuspended = false

    @ObservationIgnored private var panel: NotchPanel?
    @ObservationIgnored private let store = PublishedIslandStore()
    @ObservationIgnored private var completionTask: Task<Void, Never>?
    @ObservationIgnored private var collapseTask: Task<Void, Never>?
    // App-lifetime observers: never removed because the runtime lives as long as the app.
    @ObservationIgnored private var wakeObserver: (any NSObjectProtocol)?
    @ObservationIgnored private var screenObserver: (any NSObjectProtocol)?

    private static let finishSound = "Glass"

    init() {
        island = store.load()
        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.reconcile() }
        }
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.layout() }
        }
        updateVisibility()
    }

    var isShowing: Bool { panel != nil }

    var stage: IslandStage {
        guard let island else { return .hidden }
        return island.stage(isTimerActive: timer.isActive, isHovered: isHovered, isCollapsedByDelay: isCollapsedByDelay)
    }

    var timerState: RuntimeTimerState {
        switch timer.phase {
        case .idle: .idle
        case .running: .running(remaining: FocusTimer.text(for: timer.remaining))
        case .paused: .paused(remaining: FocusTimer.text(for: timer.remaining))
        case .finished: .finished
        }
    }

    /// Live values for the tiles: the timer plus the song playing in Spotify or Music.
    var liveData: WidgetLiveData {
        var data = timer.liveData
        data.music = music.display
        data.meeting = calendar.display()
        data.words = words.display
        return data
    }

    /// True while a meeting starts within the hour, so its "in N min" needs a per-minute redraw.
    var needsMinuteUpdates: Bool {
        guard let meeting = calendar.meeting else { return false }
        return meeting.start.timeIntervalSinceNow < Double(MeetingFormat.countdownMinutes * 60) && meeting.end > Date()
    }

    var actions: RuntimeActions {
        var actions = RuntimeActions()
        actions.start = { [weak self] in self?.start(minutes: $0) }
        actions.pause = { [weak self] in self?.pause() }
        actions.resume = { [weak self] in self?.resume() }
        actions.stop = { [weak self] in self?.stop() }
        return actions
    }

    // MARK: Island

    /// Saves the island as the one in the notch. Throws when it can't be saved.
    func save(_ document: IslandDocument) throws {
        try store.save(document)
        island = document
    }

    /// Shows the saved island in the notch (no-op while previewing).
    func show() {
        updateVisibility()
        layout()
    }

    func remove() {
        store.remove()
        island = nil
        updateVisibility()
    }

    func setSuspended(_ suspended: Bool) {
        isSuspended = suspended
        updateVisibility()
    }

    // MARK: Timer

    func start(minutes: Int) {
        guard timer.start(minutes: minutes) else { return }
        scheduleCompletion()
    }

    func pause() {
        timer.pause()
        scheduleCompletion()
    }

    func resume() {
        guard timer.resume() else { return }
        scheduleCompletion()
    }

    func stop() {
        timer.stop()
        scheduleCompletion()
    }

    // MARK: Hover

    func setHovered(_ hovered: Bool) {
        guard hovered != isHovered else { return }
        isHovered = hovered
        collapseTask?.cancel()
        isCollapsedByDelay = false
        guard hovered, island?.behavior.collapsesAfterDelay == true else { return }
        collapseTask = Task { [weak self] in
            do { try await Task.sleep(for: .seconds(IslandBehavior.collapseDelaySeconds)) } catch { return }
            self?.isCollapsedByDelay = true
        }
    }

    // MARK: Window

    /// Resizes the notch window to the current stage. Called when the stage changes.
    func layout() {
        guard let panel, let metrics = NSScreen.notchHostMetrics else { return }
        let frame = PreviewGeometry.runtimeFrame(for: stage, on: metrics)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }

    private func updateVisibility() {
        let shouldShow = island != nil && !isSuspended
        if shouldShow, panel == nil {
            let panel = NotchPanel(contentRect: .zero)
            // The hosting view sits inside a plain container, never as the contentView, so
            // SwiftUI doesn't push its size onto the window and fight setFrame.
            let container = NSView()
            let hosting = NSHostingView(rootView: RuntimeRoot(runtime: self))
            hosting.sizingOptions = []
            hosting.autoresizingMask = [.width, .height]
            container.addSubview(hosting)
            panel.contentView = container
            self.panel = panel
            layout()
            hosting.frame = container.bounds
            panel.orderFrontRegardless()
        } else if !shouldShow, let panel {
            panel.orderOut(nil)
            self.panel = nil
            isHovered = false
        }
    }

    // MARK: Completion

    private func reconcile() {
        if timer.refresh() {
            logger.info("Focus session finished")
            NSSound(named: Self.finishSound)?.play()
        }
        scheduleCompletion()
    }

    /// Sleeps until the deadline, then reconciles. Also reconciled on wake.
    private func scheduleCompletion() {
        completionTask?.cancel()
        completionTask = nil
        guard let deadline = timer.deadline else { return }
        completionTask = Task { [weak self] in
            do { try await Task.sleep(until: deadline, clock: .continuous) } catch { return }
            self?.reconcile()
        }
    }
}

/// Bridges the runtime into the pure `RuntimeIslandView`, redrawing once a second only while a
/// timer runs and something is visible.
private struct RuntimeRoot: View {
    let runtime: IslandRuntime

    var body: some View {
        let stage = runtime.stage
        Group {
            if runtime.timer.isRunning, stage != .hidden {
                TimelineView(.periodic(from: .now, by: 1)) { _ in content(stage) }
            } else if runtime.needsMinuteUpdates, stage != .hidden {
                // "in 12 min" counts down: redraw once a minute, only while a meeting is near.
                TimelineView(.everyMinute) { _ in content(stage) }
            } else {
                content(stage)
            }
        }
        .onChange(of: stage) { _, _ in runtime.layout() }
    }

    @ViewBuilder
    private func content(_ stage: IslandStage) -> some View {
        if let island = runtime.island {
            RuntimeIslandView(
                document: island,
                stage: stage,
                liveData: runtime.liveData,
                timer: runtime.timerState,
                actions: runtime.actions,
                widgetActions: runtime.music.actions,
                hasNotch: NSScreen.notchHostMetrics?.hasNotch ?? true
            ) { runtime.setHovered($0) }
        }
    }
}

/// The island kept in the notch, saved in the app's sandbox container.
private struct PublishedIslandStore {
    private let url: URL?

    init(fileManager: FileManager = .default) {
        let folder = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Notch Studio", isDirectory: true)
        if let folder {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        url = folder?.appendingPathComponent("published.island")
    }

    func load() -> IslandDocument? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? IslandCodec.decode(data)
    }

    func save(_ document: IslandDocument) throws {
        guard let url else { throw CocoaError(.fileNoSuchFile) }
        try IslandCodec.encode(document).write(to: url, options: .atomic)
    }

    func remove() {
        guard let url else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
