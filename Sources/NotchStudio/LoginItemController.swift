import AppKit
import IslandKit
import Observation
import ServiceManagement
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "login")

/// Open at Login: lets the published island come back after a restart. Publish turns it on
/// (see `LoginItemPolicy`); the menu bar switch turns it on or off, and turning it off is
/// remembered so Publish never turns it back on.
@MainActor
@Observable
final class LoginItemController {
    private(set) var state: LoginItemState
    @ObservationIgnored private let defaults: UserDefaults
    private static let turnedOffKey = "openAtLoginTurnedOffByUser"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        self.state = Self.currentState()
    }

    /// Called when an island is published. Failing here never fails Publish: the island is in
    /// the notch either way, and the menu switch can still turn this on.
    func turnOnForPublish() {
        refresh()
        let isTurnedOff = defaults.bool(forKey: Self.turnedOffKey)
        guard LoginItemPolicy.enablesOnPublish(state: state, isTurnedOffByUser: isTurnedOff) else { return }
        do {
            try SMAppService.mainApp.register()
            logger.info("Open at Login turned on by Publish")
        } catch {
            logger.error("Open at Login on Publish failed: \(error.localizedDescription, privacy: .public)")
        }
        refresh()
    }

    /// The menu bar switch.
    func choose(isOn: Bool) {
        defaults.set(LoginItemPolicy.isTurnedOffByUser(afterChoosing: isOn), forKey: Self.turnedOffKey)
        do {
            if isOn {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            logger.error("Open at Login change failed: \(error.localizedDescription, privacy: .public)")
            let alert = NSAlert()
            alert.messageText = "Couldn't change Open at Login"
            alert.informativeText =
                "Move Notch Studio to your Applications folder and try again, or turn it on in System Settings → General → Login Items."
            alert.runModal()
        }
        refresh()
    }

    /// Re-reads macOS, which the user can change in System Settings at any time.
    func refresh() {
        state = Self.currentState()
    }

    private static func currentState() -> LoginItemState {
        switch SMAppService.mainApp.status {
        case .enabled: .on
        case .requiresApproval: .needsApproval
        default: .off
        }
    }
}
