public import Foundation

/// Whether Notch Studio opens when the user logs in, as macOS reports it. Copied out of
/// `SMAppService` so the rules below are testable without the system.
public enum LoginItemState: Sendable, Equatable {
    /// Not set up (or removed).
    case off
    /// Opens at login.
    case on
    /// Set up, but the user has to allow it in System Settings → General → Login Items.
    case needsApproval

    /// The menu's checkmark: only a login item that will actually open the app counts.
    public var isOn: Bool { self == .on }
}

/// When Open at Login turns on by itself. A published island is meant to be in the notch every
/// day, which only works if the app comes back after a restart, so Publish turns it on. A user
/// who turned it off by hand has decided, and Publish never overrides that.
public enum LoginItemPolicy {
    /// Whether Publish should turn on Open at Login. Never while macOS is waiting for the user's
    /// approval, so Publish doesn't nag.
    public static func enablesOnPublish(state: LoginItemState, isTurnedOffByUser: Bool) -> Bool {
        state == .off && !isTurnedOffByUser
    }

    /// What to remember after the user flips the menu switch: turning it off is a decision to
    /// keep; turning it back on clears it.
    public static func isTurnedOffByUser(afterChoosing isOn: Bool) -> Bool {
        !isOn
    }
}

/// Whether this start of the app happened because the user logged in. Then the app starts
/// quietly: the island goes back in the notch and the editor window stays closed. macOS gives
/// a sandboxed app no reliable "opened at login" signal, so a start close to when the desktop
/// (the Dock) started counts as one. Login apps start alongside the Dock, sometimes a moment
/// before it; both login items and macOS's "reopen windows" restore do.
public enum LoginLaunchPolicy {
    /// How close to the desktop's start a launch still counts as part of logging in. Slow
    /// Macs can take a while to start login items; opening the app by hand this early is rare,
    /// and a click on its icon still opens the editor.
    public static let window: TimeInterval = 60

    /// True for a start close to when the desktop started; false when that time is unknown.
    public static func isLoginLaunch(appStart: Date, desktopStart: Date?) -> Bool {
        guard let desktopStart else { return false }
        let delay = appStart.timeIntervalSince(desktopStart)
        return abs(delay) <= window
    }
}
