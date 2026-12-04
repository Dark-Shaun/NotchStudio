import AppKit
import IslandKit
import IslandUI
import Observation
import SwiftUI

/// Shows the island being designed in the real notch ("Preview on my Mac"). Resting it shows
/// the Wings design; hovering expands it to the size being edited. No timers: the window only
/// changes when the hover state or the design changes.
@MainActor
@Observable
final class PreviewController {
    @ObservationIgnored private var panel: NotchPanel?
    private(set) var isShowing = false
    private var isHovered = false
    @ObservationIgnored private let model: StudioModel
    @ObservationIgnored private let runtime: IslandRuntime

    init(model: StudioModel, runtime: IslandRuntime) {
        self.model = model
        self.runtime = runtime
    }

    func toggle() {
        isShowing ? stop() : start()
    }

    func start() {
        guard panel == nil, let screen = NSScreen.notchHost else { return }
        // The published island steps aside while the preview uses the notch.
        runtime.setSuspended(true)
        let panel = NotchPanel(contentRect: .zero)
        // The hosting view lives inside a plain container, never as the window's contentView:
        // as contentView SwiftUI pushes its size onto the window and fights our setFrame
        // (a known AppKit crash when the window is resized).
        let container = NSView()
        let hosting = NSHostingView(rootView: PreviewRoot(model: model, controller: self))
        hosting.autoresizingMask = [.width, .height]
        container.addSubview(hosting)
        panel.contentView = container
        self.panel = panel
        isShowing = true
        isHovered = false
        layout(on: screen)
        hosting.frame = container.bounds
        panel.orderFrontRegardless()
    }

    func stop() {
        panel?.orderOut(nil)
        panel = nil
        runtime.setSuspended(false)
        isShowing = false
        isHovered = false
    }

    /// What the notch shows right now (used by the SwiftUI root).
    var shownSize: IslandSize? {
        PreviewGeometry.shownSize(isHovered: isHovered, editing: model.size, in: model.document)
    }

    func setHovered(_ hovered: Bool) {
        if hovered != isHovered { isHovered = hovered }
    }

    /// Resizes the window to the current island; called on hover changes and design changes.
    func layout(on screen: NSScreen) {
        guard let panel else { return }
        let metrics = NSScreen.notchHostMetrics ?? ScreenMetrics(screen)
        let frame = PreviewGeometry.panelFrame(showing: shownSize, on: metrics)
        if panel.frame != frame { panel.setFrame(frame, display: true) }
    }
}

/// Reads the model live (Observation), so edits in the editor show in the notch immediately.
private struct PreviewRoot: View {
    let model: StudioModel
    let controller: PreviewController

    var body: some View {
        let size = controller.shownSize
        PreviewIslandView(document: model.document, size: size) { controller.setHovered($0) }
            .onChange(of: size) { _, _ in
                if let screen = NSScreen.notchHost { controller.layout(on: screen) }
            }
    }
}
