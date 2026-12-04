public import IslandKit
public import SwiftUI

/// What the timer controls strip shows.
public enum RuntimeTimerState: Equatable, Sendable {
    case idle
    case running(remaining: String)
    case paused(remaining: String)
    case finished
}

/// Timer actions from the notch. The app wires them to its `FocusTimer`.
@MainActor
public struct RuntimeActions {
    public var start: (Int) -> Void = { _ in }
    public var pause: () -> Void = {}
    public var resume: () -> Void = {}
    public var stop: () -> Void = {}

    public init() {}
}

/// A published island running in the notch: nothing (just a notch-sized hover target), the
/// Wings design, or the Large design with the timer controls underneath. Pure, so it snapshots.
public struct RuntimeIslandView: View {
    let document: IslandDocument
    let stage: IslandStage
    let liveData: WidgetLiveData
    let timer: RuntimeTimerState
    let actions: RuntimeActions
    let widgetActions: WidgetActions
    /// False on screens without a notch, where the resting island must be invisible.
    let hasNotch: Bool
    let onHover: (Bool) -> Void

    public init(
        document: IslandDocument,
        stage: IslandStage,
        liveData: WidgetLiveData,
        timer: RuntimeTimerState,
        actions: RuntimeActions,
        widgetActions: WidgetActions = WidgetActions(),
        hasNotch: Bool = true,
        onHover: @escaping (Bool) -> Void
    ) {
        self.document = document
        self.stage = stage
        self.liveData = liveData
        self.timer = timer
        self.actions = actions
        self.widgetActions = widgetActions
        self.hasNotch = hasNotch
        self.onHover = onHover
    }

    public var body: some View {
        Group {
            switch stage {
            case .hidden:
                // Over a notch, black blends with the hardware. Without one, black would be a
                // visible bar, so the resting island is invisible but still notices hover.
                IslandShape(bottomRadius: 10).fill(hasNotch ? Color.black : Color.black.opacity(0.001))
            case .wings:
                IslandView(layout: document.layout(for: .wings), size: .wings, data: liveData, actions: widgetActions)
            case .large:
                VStack(spacing: 0) {
                    IslandView(
                        layout: document.layout(for: .large),
                        size: .large,
                        data: liveData,
                        actions: widgetActions
                    )
                    RuntimeControls(timer: timer, actions: actions)
                        .frame(height: PreviewGeometry.controlsHeight)
                        .frame(maxWidth: .infinity)
                }
                // One continuous black shape behind the design and the controls, so the
                // design's own rounded corners don't leave gaps where the strip joins.
                .background(IslandShape(bottomRadius: CGFloat(IslandSize.large.spec.cornerRadius)).fill(Color.black))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .contentShape(Rectangle())
        .onHover(perform: onHover)
        .environment(\.colorScheme, .dark)
    }
}

private struct RuntimeControls: View {
    let timer: RuntimeTimerState
    let actions: RuntimeActions

    static let presets = [15, 25, 50]

    var body: some View {
        HStack(spacing: 10) {
            switch timer {
            case .idle:
                Text("Start focus").font(.system(size: 13, weight: .medium)).foregroundStyle(IslandInk.secondary)
                Spacer()
                ForEach(Self.presets, id: \.self) { minutes in
                    pill("\(minutes) min") { actions.start(minutes) }
                        .accessibilityLabel("Start a \(minutes) minute focus session")
                }
            case .running(let remaining):
                Text(remaining).font(.system(size: 15, weight: .semibold)).monospacedDigit()
                Spacer()
                pill("Pause", action: actions.pause)
                pill("Stop", action: actions.stop)
            case .paused(let remaining):
                Text("Paused \u{00B7} \(remaining)").font(.system(size: 15, weight: .semibold)).monospacedDigit()
                    .foregroundStyle(IslandInk.secondary)
                Spacer()
                pill("Resume", action: actions.resume)
                pill("Stop", action: actions.stop)
            case .finished:
                Label("Done", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(Color(HexColor.accentDefault))
                Spacer()
                pill("Dismiss", action: actions.stop)
            }
        }
        .foregroundStyle(IslandInk.primary)
        .padding(.horizontal, 22)
        .padding(.bottom, 6)
    }

    private func pill(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(Capsule().fill(Color.white.opacity(0.16)))
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}
