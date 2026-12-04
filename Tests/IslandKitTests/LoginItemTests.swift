import Foundation
import IslandKit
import Testing

@Suite("Open at login")
struct LoginItemTests {
    @Test("Publishing turns on Open at Login when it's off and the user never turned it off")
    func publishTurnsItOn() {
        #expect(LoginItemPolicy.enablesOnPublish(state: .off, isTurnedOffByUser: false))
    }

    @Test("Publishing leaves it alone when the user turned it off")
    func respectsTheUser() {
        #expect(!LoginItemPolicy.enablesOnPublish(state: .off, isTurnedOffByUser: true))
    }

    @Test("Publishing does nothing when it's already on")
    func alreadyOn() {
        #expect(!LoginItemPolicy.enablesOnPublish(state: .on, isTurnedOffByUser: false))
    }

    @Test("Publishing doesn't ask again while macOS waits for approval in System Settings")
    func waitingForApproval() {
        #expect(!LoginItemPolicy.enablesOnPublish(state: .needsApproval, isTurnedOffByUser: false))
    }

    @Test("Turning it off by hand is remembered; turning it on forgets that")
    func remembersTheChoice() {
        #expect(LoginItemPolicy.isTurnedOffByUser(afterChoosing: false))
        #expect(!LoginItemPolicy.isTurnedOffByUser(afterChoosing: true))
    }

    @Test("Only a working login item counts as on in the menu")
    func menuCheckmark() {
        #expect(LoginItemState.on.isOn)
        #expect(!LoginItemState.off.isOn)
        #expect(!LoginItemState.needsApproval.isOn)
    }
}

@Suite("Starting quietly at login")
struct LoginLaunchTests {
    private let login = Date(timeIntervalSinceReferenceDate: 1_000_000)

    @Test("Starting together with the desktop after login is a login start")
    func startsWithTheDesktop() {
        #expect(LoginLaunchPolicy.isLoginLaunch(appStart: login, desktopStart: login))
        #expect(
            LoginLaunchPolicy.isLoginLaunch(
                appStart: login.addingTimeInterval(45),
                desktopStart: login
            )
        )
    }

    @Test("Opening the app later by hand is not a login start")
    func openedLaterByHand() {
        #expect(
            !LoginLaunchPolicy.isLoginLaunch(
                appStart: login.addingTimeInterval(LoginLaunchPolicy.window + 1),
                desktopStart: login
            )
        )
    }

    @Test("Without the desktop's start time it is not a login start")
    func unknownDesktopStart() {
        #expect(!LoginLaunchPolicy.isLoginLaunch(appStart: login, desktopStart: nil))
    }

    @Test("Starting a moment before the desktop is a login start (seen on a real restart)")
    func startJustBeforeDesktop() {
        #expect(
            LoginLaunchPolicy.isLoginLaunch(
                appStart: login.addingTimeInterval(-1),
                desktopStart: login
            )
        )
    }

    @Test("Starting long before the desktop (the Dock restarted later) is not a login start")
    func startLongBeforeDesktop() {
        #expect(
            !LoginLaunchPolicy.isLoginLaunch(
                appStart: login.addingTimeInterval(-(LoginLaunchPolicy.window + 1)),
                desktopStart: login
            )
        )
    }
}
