import IslandKit
import Testing

/// A clock the test moves by hand, so no test sleeps or depends on real time.
@MainActor
private final class ManualClock: TimeSource {
    var now = ContinuousClock.now
    func advance(by duration: Duration) { now = now.advanced(by: duration) }
}

@MainActor
@Suite("Focus timer")
struct FocusTimerTests {
    private let clock = ManualClock()

    @Test("A new timer is idle with nothing remaining")
    func idle() {
        let timer = FocusTimer(time: clock)
        #expect(timer.phase == .idle)
        #expect(timer.remaining == .zero)
        #expect(timer.progress == 0)
    }

    @Test("Running counts down from the deadline, not a counter")
    func countsDown() {
        let timer = FocusTimer(time: clock)
        #expect(timer.start(minutes: 25))
        clock.advance(by: .seconds(7 * 60 + 30))
        #expect(timer.remaining == .seconds(17 * 60 + 30))
        #expect(abs(timer.progress - 0.3) < 0.0001)
    }

    @Test("Time passing while the Mac sleeps still counts (the deadline is fixed)")
    func survivesSleep() {
        let timer = FocusTimer(time: clock)
        timer.start(minutes: 15)
        clock.advance(by: .seconds(60 * 60))
        #expect(timer.remaining == .zero)
        #expect(timer.refresh())
        #expect(timer.isFinished)
    }

    @Test("Pausing freezes the remaining time; resuming continues from there")
    func pauseResume() {
        let timer = FocusTimer(time: clock)
        timer.start(minutes: 10)
        clock.advance(by: .seconds(60))
        #expect(timer.pause())
        clock.advance(by: .seconds(600))
        #expect(timer.remaining == .seconds(9 * 60))
        #expect(timer.resume())
        clock.advance(by: .seconds(60))
        #expect(timer.remaining == .seconds(8 * 60))
    }

    @Test("Invalid actions are refused, never crash")
    func invalidActions() {
        let timer = FocusTimer(time: clock)
        #expect(!timer.pause())
        #expect(!timer.resume())
        timer.start(minutes: 5)
        #expect(!timer.start(minutes: 5))
        #expect(!timer.resume())
    }

    @Test("Stop returns to idle from any state")
    func stop() {
        let timer = FocusTimer(time: clock)
        timer.start(minutes: 5)
        timer.stop()
        #expect(timer.phase == .idle)
        timer.start(minutes: 5)
        clock.advance(by: .seconds(600))
        timer.refresh()
        timer.stop()
        #expect(timer.phase == .idle)
    }

    @Test("Refresh reports finishing exactly once")
    func finishesOnce() {
        let timer = FocusTimer(time: clock)
        timer.start(minutes: 1)
        clock.advance(by: .seconds(61))
        #expect(timer.refresh())
        #expect(!timer.refresh())
    }

    @Test("Display values: countdown text and the widget's live data")
    func displayValues() {
        let timer = FocusTimer(time: clock)
        #expect(timer.liveData == WidgetLiveData(timerRemaining: "Ready", timerProgress: 0))
        timer.start(minutes: 25)
        clock.advance(by: .seconds(5))
        #expect(timer.liveData.timerRemaining == "24:55")
        timer.start(minutes: 25)
        clock.advance(by: .seconds(25 * 60))
        timer.refresh()
        #expect(timer.liveData == WidgetLiveData(timerRemaining: "Done", timerProgress: 1))
    }

    @Test("A paused timer tells the widget to dim")
    func pausedDims() {
        let timer = FocusTimer(time: clock)
        timer.start(minutes: 10)
        #expect(!timer.liveData.isPaused)
        timer.pause()
        #expect(timer.liveData.isPaused)
    }

    @Test("Countdown text rounds partial seconds up and shows hours when needed")
    func formatting() {
        #expect(FocusTimer.text(for: .milliseconds(59_100)) == "1:00")
        #expect(FocusTimer.text(for: .seconds(65 * 60)) == "1:05:00")
        #expect(FocusTimer.text(for: .zero) == "0:00")
    }
}
