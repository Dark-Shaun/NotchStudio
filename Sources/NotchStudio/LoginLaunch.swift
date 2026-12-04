import AppKit
import IslandKit
import SwiftUI
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "login")

/// Notices when macOS opened the app at login, so it can start quietly: the island goes back
/// in the notch and the app waits in the menu bar, without opening the editor window.
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var isLoginLaunch = false

    func applicationWillFinishLaunching(_ notification: Notification) {
        // macOS gives no usable "opened at login" signal this early (no open event yet, and
        // the sandbox hides the Dock's launch date), so compare process start times instead.
        // See LoginLaunchPolicy.
        let dock = NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock").first
        isLoginLaunch = LoginLaunchPolicy.isLoginLaunch(
            appStart: Self.startDate(of: getpid()) ?? .now,
            desktopStart: dock.flatMap { Self.startDate(of: $0.processIdentifier) }
        )
        logger.notice("Launch: login start \(self.isLoginLaunch, privacy: .public)")
    }

    /// When a process started, from the kernel. Readable inside the sandbox.
    private static func startDate(of pid: pid_t) -> Date? {
        var info = kinfo_proc()
        var size = MemoryLayout<kinfo_proc>.stride
        var request: [Int32] = [CTL_KERN, KERN_PROC, KERN_PROC_PID, pid]
        guard sysctl(&request, u_int(request.count), &info, &size, nil, 0) == 0, size > 0 else { return nil }
        let start = info.kp_proc.p_starttime
        return Date(timeIntervalSince1970: TimeInterval(start.tv_sec) + TimeInterval(start.tv_usec) / 1_000_000)
    }

    /// True once, for the editor window that opens with a login launch. Opening the editor
    /// later from the menu bar works as usual.
    func takeLoginLaunch() -> Bool {
        defer { isLoginLaunch = false }
        return isLoginLaunch
    }
}

/// Closes the editor window right away when the app was opened at login, including a window
/// that macOS reopened by itself after a restart.
struct QuietLoginLaunch: ViewModifier {
    let appDelegate: AppDelegate
    @Environment(\.dismissWindow) private var dismissWindow

    func body(content: Content) -> some View {
        content.onAppear {
            if appDelegate.takeLoginLaunch() {
                dismissWindow(id: "editor")
                NSApplication.shared.setActivationPolicy(.accessory)
            } else {
                NSApplication.shared.setActivationPolicy(.regular)
            }
        }
    }
}
