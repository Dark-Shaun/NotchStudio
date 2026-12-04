import IslandKit
import IslandUI
import SwiftUI
import Testing

/// A published island in the notch, in each stage and timer state.
@MainActor
@Suite("Runtime snapshots")
struct RuntimeSnapshotTests {
    private func render(_ stage: IslandStage, timer: RuntimeTimerState, data: WidgetLiveData, named name: String) {
        let frame = PreviewGeometry.runtimeFrame(
            for: stage,
            on: ScreenMetrics(
                frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
                safeAreaTop: 38,
                auxiliaryTopLeftArea: CGRect(x: 0, y: 944, width: 662, height: 38),
                auxiliaryTopRightArea: CGRect(x: 850, y: 944, width: 662, height: 38)
            )
        )
        let view = RuntimeIslandView(
            document: IslandTemplates.writer,
            stage: stage,
            liveData: data,
            timer: timer,
            actions: RuntimeActions(),
            onHover: { _ in }
        )
        Snapshot.assertMatches(view, size: frame.size, named: name)
    }

    @Test("Wings with a running timer")
    func wingsRunning() {
        render(
            .wings,
            timer: .running(remaining: "17:30"),
            data: .init(timerRemaining: "17:30", timerProgress: 0.3),
            named: "runtime-wings-running"
        )
    }

    @Test("Expanded with no timer offers the presets")
    func largeIdle() {
        render(
            .large,
            timer: .idle,
            data: .init(timerRemaining: "Ready", timerProgress: 0),
            named: "runtime-large-idle"
        )
    }

    @Test("Expanded while running offers pause and stop")
    func largeRunning() {
        render(
            .large,
            timer: .running(remaining: "17:30"),
            data: .init(timerRemaining: "17:30", timerProgress: 0.3),
            named: "runtime-large-running"
        )
    }

    @Test("Expanded with a real song from Spotify, paused")
    func largeRealSongPaused() {
        let track = NowPlayingTrack(title: "Weightless", artist: "Marconi Union", isPlaying: false, source: .spotify)
        render(
            .large,
            timer: .idle,
            data: .init(timerRemaining: "Ready", timerProgress: 0, music: .track(track)),
            named: "runtime-large-song"
        )
    }

    @Test("Expanded with nothing playing")
    func largeNothingPlaying() {
        render(
            .large,
            timer: .idle,
            data: .init(timerRemaining: "Ready", timerProgress: 0, music: .nothing),
            named: "runtime-large-nomusic"
        )
    }

    @Test("Expanded with a real meeting and today's word progress")
    func largeRealMeetingAndWords() {
        let data = WidgetLiveData(
            timerRemaining: "Ready",
            timerProgress: 0,
            music: .nothing,
            meeting: .meeting(title: "Design review", when: "in 12 min", short: "12m"),
            words: .progress(written: 640, goal: 1_000)
        )
        render(.large, timer: .idle, data: data, named: "runtime-large-meeting-words")
    }

    @Test("Expanded before setup: calendar not allowed, no word goal yet")
    func largeNeedsSetup() {
        let data = WidgetLiveData(
            timerRemaining: "Ready",
            timerProgress: 0,
            music: .nothing,
            meeting: .needsAccess,
            words: .needsSetup
        )
        render(.large, timer: .idle, data: data, named: "runtime-large-setup")
    }
}
