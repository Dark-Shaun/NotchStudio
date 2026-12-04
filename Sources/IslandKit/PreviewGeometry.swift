public import CoreGraphics

/// The facts about one display that the notch preview needs, copied out of `NSScreen` so the
/// math is testable without AppKit. AppKit global coordinates (origin bottom-left, y up).
public struct ScreenMetrics: Equatable, Sendable {
    public var frame: CGRect
    /// `NSScreen.safeAreaInsets.top`: non-zero only on displays with a camera housing.
    public var safeAreaTop: CGFloat
    /// `NSScreen.auxiliaryTopLeftArea`: the menu bar strip left of the notch.
    public var auxiliaryTopLeftArea: CGRect?
    /// `NSScreen.auxiliaryTopRightArea`: the menu bar strip right of the notch.
    public var auxiliaryTopRightArea: CGRect?

    public init(frame: CGRect, safeAreaTop: CGFloat, auxiliaryTopLeftArea: CGRect?, auxiliaryTopRightArea: CGRect?) {
        self.frame = frame
        self.safeAreaTop = safeAreaTop
        self.auxiliaryTopLeftArea = auxiliaryTopLeftArea
        self.auxiliaryTopRightArea = auxiliaryTopRightArea
    }
}

extension ScreenMetrics {
    /// True on a screen with a camera housing (a MacBook notch).
    public var hasNotch: Bool { PreviewGeometry.notchRect(for: self) != nil }

    /// The same screen as if it had no notch: used to test the no-notch look on a notched Mac.
    public var withoutNotch: ScreenMetrics {
        ScreenMetrics(frame: frame, safeAreaTop: 0, auxiliaryTopLeftArea: nil, auxiliaryTopRightArea: nil)
    }
}

/// Where and what "Preview on my Mac" shows. Resting, the island shows its Wings design beside
/// the notch; hovered, it expands to the size being edited (Large when editing Wings).
public enum PreviewGeometry {
    /// The hardware notch in global coordinates, or `nil` without one. Width is the screen width
    /// minus both menu bar areas, so it doesn't depend on how AppKit reports those rects.
    public static func notchRect(for screen: ScreenMetrics) -> CGRect? {
        guard
            screen.safeAreaTop > 0,
            let left = screen.auxiliaryTopLeftArea,
            let right = screen.auxiliaryTopRightArea
        else { return nil }
        let width = screen.frame.width - left.width - right.width
        guard width > 0 else { return nil }
        return CGRect(
            x: screen.frame.minX + left.width,
            y: screen.frame.maxY - screen.safeAreaTop,
            width: width,
            height: screen.safeAreaTop
        )
    }

    /// The preview window's frame: the island hanging from the top edge, centered on the notch
    /// (or the screen). Showing nothing gives a notch-sized hover target.
    public static func panelFrame(showing size: IslandSize?, on screen: ScreenMetrics) -> CGRect {
        let notch = notchRect(for: screen)
        guard let size else {
            return notch ?? restingTarget(on: screen)
        }
        let island = size.spec.islandSize
        let centerX = notch?.midX ?? screen.frame.midX
        return CGRect(
            x: centerX - CGFloat(island.width) / 2,
            y: screen.frame.maxY - CGFloat(island.height),
            width: CGFloat(island.width),
            height: CGFloat(island.height)
        )
    }

    /// Which island size the preview shows right now, or `nil` for just the notch.
    public static func shownSize(isHovered: Bool, editing: IslandSize, in document: IslandDocument) -> IslandSize? {
        if isHovered {
            return editing == .wings ? .large : editing
        }
        // The preview acts as if a timer is running, so "While a timer runs" shows Wings.
        return document.stage(isTimerActive: true, isHovered: false) == .wings ? .wings : nil
    }

    /// Height of the timer controls strip under the Large design when an island runs in the notch.
    public static let controlsHeight: CGFloat = 56

    /// The notch window's frame for a running island's stage (see `IslandDocument.stage`).
    public static func runtimeFrame(for stage: IslandStage, on screen: ScreenMetrics) -> CGRect {
        switch stage {
        case .hidden:
            return panelFrame(showing: nil, on: screen)
        case .wings:
            return panelFrame(showing: .wings, on: screen)
        case .large:
            var frame = panelFrame(showing: .large, on: screen)
            frame.size.height += controlsHeight
            frame.origin.y -= controlsHeight
            return frame
        }
    }

    private static func restingTarget(on screen: ScreenMetrics) -> CGRect {
        let size = NominalNotch.size
        return CGRect(
            x: screen.frame.midX - CGFloat(size.width) / 2,
            y: screen.frame.maxY - CGFloat(size.height),
            width: CGFloat(size.width),
            height: CGFloat(size.height)
        )
    }
}
