import CoreGraphics
import IslandKit
import Testing

/// A 14" MacBook Pro-like screen: 1512 × 982 pt, 188 pt notch, 38 pt tall.
private let notched = ScreenMetrics(
    frame: CGRect(x: 0, y: 0, width: 1512, height: 982),
    safeAreaTop: 38,
    auxiliaryTopLeftArea: CGRect(x: 0, y: 944, width: 662, height: 38),
    auxiliaryTopRightArea: CGRect(x: 850, y: 944, width: 662, height: 38)
)

private let plain = ScreenMetrics(
    frame: CGRect(x: 0, y: 0, width: 1920, height: 1080),
    safeAreaTop: 0,
    auxiliaryTopLeftArea: nil,
    auxiliaryTopRightArea: nil
)

@Suite("Preview geometry")
struct PreviewGeometryTests {
    @Test("The notch is the gap between the two menu bar areas")
    func notchRect() {
        #expect(PreviewGeometry.notchRect(for: notched) == CGRect(x: 662, y: 944, width: 188, height: 38))
    }

    @Test("A screen without a camera housing has no notch")
    func noNotch() {
        #expect(PreviewGeometry.notchRect(for: plain) == nil)
    }

    @Test("The island hangs from the top edge, centered on the notch")
    func panelFrameOnNotch() {
        let frame = PreviewGeometry.panelFrame(showing: .large, on: notched)
        #expect(frame == CGRect(x: 486, y: 732, width: 540, height: 250))
    }

    @Test("Without a notch the island is centered at the top of the screen")
    func panelFrameWithoutNotch() {
        let frame = PreviewGeometry.panelFrame(showing: .wings, on: plain)
        #expect(frame == CGRect(x: 760, y: 1048, width: 400, height: 32))
    }

    @Test("Showing nothing leaves just a notch-sized hover target")
    func restingTarget() {
        #expect(PreviewGeometry.panelFrame(showing: nil, on: notched) == CGRect(x: 662, y: 944, width: 188, height: 38))
    }
}

@Suite("Preview rules")
struct PreviewRuleTests {
    @Test("Resting shows the Wings design when there is one")
    func restingWings() {
        #expect(PreviewGeometry.shownSize(isHovered: false, editing: .large, in: IslandTemplates.writer) == .wings)
    }

    @Test("Resting with no Wings design shows nothing but the notch")
    func restingEmpty() {
        #expect(PreviewGeometry.shownSize(isHovered: false, editing: .large, in: .empty(named: "X")) == nil)
    }

    @Test("An island set to show only on hover rests hidden in the preview")
    func restingHoverOnly() {
        var doc = IslandTemplates.writer
        doc.behavior.trigger = .hoverOnly
        #expect(PreviewGeometry.shownSize(isHovered: false, editing: .large, in: doc) == nil)
    }

    @Test("Hovering expands to the size being edited")
    func hoveredShowsEditedSize() {
        #expect(PreviewGeometry.shownSize(isHovered: true, editing: .medium, in: IslandTemplates.writer) == .medium)
    }

    @Test("Hovering while editing Wings expands to Large")
    func hoveredFromWings() {
        #expect(PreviewGeometry.shownSize(isHovered: true, editing: .wings, in: IslandTemplates.writer) == .large)
    }
}

@Suite("Runtime geometry")
struct RuntimeGeometryTests {
    @Test("Hidden is a notch-sized hover target")
    func hidden() {
        #expect(
            PreviewGeometry.runtimeFrame(for: .hidden, on: notched) == CGRect(x: 662, y: 944, width: 188, height: 38)
        )
    }

    @Test("Wings is the Wings design centered on the notch")
    func wings() {
        #expect(
            PreviewGeometry.runtimeFrame(for: .wings, on: notched) == CGRect(x: 556, y: 950, width: 400, height: 32)
        )
    }

    @Test("Expanded is the Large design plus the timer controls strip")
    func large() {
        let height = 250 + PreviewGeometry.controlsHeight
        #expect(
            PreviewGeometry.runtimeFrame(for: .large, on: notched)
                == CGRect(x: 486, y: 982 - height, width: 540, height: height)
        )
    }
}

@Suite("Screens with and without a notch")
struct NotchPresenceTests {
    @Test("A MacBook screen with a camera housing has a notch")
    func withNotch() {
        #expect(notched.hasNotch)
    }

    @Test("An external or older screen has none")
    func withoutNotch() {
        #expect(!plain.hasNotch)
    }

    @Test("Pretending there is no notch (for testing) removes it but keeps the screen size")
    func pretendNoNotch() {
        let pretend = notched.withoutNotch
        #expect(!pretend.hasNotch)
        #expect(pretend.frame == notched.frame)
    }
}
