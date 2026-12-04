import AppKit
import IslandKit

/// Borderless, transparent, non-activating panel above the menu bar (never steals focus).
final class NotchPanel: NSPanel {
    private static let level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)

    init(contentRect: NSRect) {
        super.init(
            contentRect: contentRect,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        isFloatingPanel = true
        level = Self.level
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        backgroundColor = .clear
        isOpaque = false
        hasShadow = false
        isMovable = false
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        acceptsMouseMovedEvents = true
        isReleasedWhenClosed = false
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

extension ScreenMetrics {
    init(_ screen: NSScreen) {
        self.init(
            frame: screen.frame,
            safeAreaTop: screen.safeAreaInsets.top,
            auxiliaryTopLeftArea: screen.auxiliaryTopLeftArea,
            auxiliaryTopRightArea: screen.auxiliaryTopRightArea
        )
    }
}

extension NSScreen {
    /// The first display with a notch, otherwise the main one.
    static var notchHost: NSScreen? {
        screens.first { $0.safeAreaInsets.top > 0 } ?? main ?? screens.first
    }

    /// The host screen's metrics. Launch with `-pretendNoNotch YES` to see the no-notch look
    /// on a MacBook (a testing switch; it changes nothing else).
    static var notchHostMetrics: ScreenMetrics? {
        guard let screen = notchHost else { return nil }
        let metrics = ScreenMetrics(screen)
        return UserDefaults.standard.bool(forKey: "pretendNoNotch") ? metrics.withoutNotch : metrics
    }
}
