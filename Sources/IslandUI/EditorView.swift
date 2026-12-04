import IslandKit
public import SwiftUI

/// The whole editor window, laid out like the mockup: library | canvas | properties.
/// Pure function of `state`; every change goes back through `actions`.
public struct EditorView: View {
    let state: EditorState
    let actions: EditorActions

    public init(state: EditorState, actions: EditorActions) {
        self.state = state
        self.actions = actions
    }

    public var body: some View {
        VStack(spacing: 0) {
            topBar
            PanelDivider()
            HStack(spacing: 0) {
                LibraryPanel(actions: actions)
                Rectangle().fill(StudioPalette.border).frame(width: 1)
                VStack(spacing: 14) {
                    sizeBar
                    stage
                    SizeOverview(state: state, actions: actions)
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                Rectangle().fill(StudioPalette.border).frame(width: 1)
                PropertiesPanel(state: state, actions: actions)
            }
        }
        .background(StudioPalette.window)
        .overlay { publishOverlay }
        .foregroundStyle(StudioPalette.text)
        // The editor is designed light (like the mockup); keep system controls light too.
        .environment(\.colorScheme, .light)
        .font(.system(size: 13))
    }

    @ViewBuilder
    private var publishOverlay: some View {
        if state.showsWelcome && state.publish == nil {
            ZStack {
                Color.black.opacity(0.25).ignoresSafeArea()
                WelcomeCard(onDismiss: actions.dismissWelcome)
            }
        } else if let items = state.publishSetup {
            ZStack {
                Color.black.opacity(0.25).ignoresSafeArea()
                PublishSetupSheet(
                    islandName: state.document.name,
                    items: items,
                    onRequest: actions.requestAccess,
                    onOpenSettings: actions.openAccessSettings,
                    onPublish: actions.confirmPublish,
                    onCancel: actions.closePublish
                )
            }
        } else if let progress = state.publish {
            ZStack {
                Color.black.opacity(0.25).ignoresSafeArea()
                PublishSheet(
                    islandName: state.document.name,
                    progress: progress,
                    onClose: actions.closePublish,
                    onRetry: actions.publish
                )
            }
        }
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            IslandShape(bottomRadius: 9).fill(Color.black).frame(width: 30, height: 18)
            Text("Notch Studio").font(.system(size: 15, weight: .semibold))
            Text(state.fileName + (state.hasUnsavedChanges ? " (edited)" : ""))
                .foregroundStyle(StudioPalette.label)
                .lineLimit(1)
            Spacer()
            Button(state.isPreviewing ? "Stop preview" : "Preview on my Mac", action: actions.togglePreview)
                .buttonStyle(StudioButtonStyle())
                .help("Shows this island in your real notch. Hover over it to expand.")
            Button("New", action: actions.newIsland).buttonStyle(StudioButtonStyle())
            Button("Open…", action: actions.open).buttonStyle(StudioButtonStyle())
            Button("Save", action: actions.save).buttonStyle(StudioButtonStyle())
            Button("Publish", action: actions.publish)
                .buttonStyle(StudioButtonStyle(isPrimary: true))
                .help("Keeps this island in your notch every day.")
        }
        .padding(.horizontal, 20)
        .frame(height: EditorMetrics.topBarHeight)
        .background(StudioPalette.panel)
    }

    private var sizeBar: some View {
        HStack(spacing: 12) {
            HStack(spacing: 2) {
                ForEach(IslandSize.allCases, id: \.self) { size in
                    Button {
                        actions.selectSize(size)
                    } label: {
                        Text(size.displayName)
                            .font(.system(size: 13, weight: .medium))
                            .fixedSize()
                            .padding(.horizontal, 14)
                            .frame(minHeight: 32)
                            .background(
                                size == state.size ? StudioPalette.panel : Color.clear,
                                in: RoundedRectangle(cornerRadius: 8)
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(size == state.size ? .isSelected : [])
                }
            }
            .padding(3)
            .background(StudioPalette.segment, in: RoundedRectangle(cornerRadius: EditorMetrics.controlRadius))
            .fixedSize()
            if let notice = state.notice {
                Label(notice, systemImage: "exclamationmark.circle")
                    .font(.system(size: 12))
                    .foregroundStyle(StudioPalette.label)
                    .lineLimit(1)
                    .truncationMode(.tail)
            }
            Spacer(minLength: 8)
            Button("Make other sizes", action: actions.makeOtherSizes)
                .buttonStyle(StudioButtonStyle())
                .help("Builds Compact, Medium and Wings from your Large design. Undo brings back the old ones.")
            Button("Undo", action: actions.undo).buttonStyle(StudioButtonStyle()).disabled(!state.canUndo)
            Button("Redo", action: actions.redo).buttonStyle(StudioButtonStyle()).disabled(!state.canRedo)
        }
    }

    private var stage: some View {
        let spec = state.size.spec
        return ZStack(alignment: .top) {
            VStack(spacing: 0) {
                HStack(spacing: 16) {
                    Text("Notch Studio").fontWeight(.semibold)
                    Text("File")
                    Text("Edit")
                    Spacer()
                    Text("Thu 9:41")
                }
                .font(.system(size: 12))
                .foregroundStyle(StudioPalette.menuBarText)
                .padding(.horizontal, 14)
                .frame(height: EditorMetrics.menuBarHeight)
                .background(StudioPalette.menuBar)
                Spacer()
                Text(
                    "Island \(spec.islandSize.width) × \(spec.islandSize.height) pt · Notch "
                        + "\(NominalNotch.size.width) × \(NominalNotch.size.height) pt · Snaps to \(spec.gridStep) pt"
                )
                .font(.system(size: 12))
                .foregroundStyle(StudioPalette.menuBarText)
                .padding(.bottom, 12)
            }
            CanvasView(state: state, actions: actions)
        }
        .frame(maxWidth: .infinity)
        .frame(height: EditorMetrics.stageHeight)
        .background(StudioPalette.stage)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}

/// All four sizes at a glance under the canvas; click one to edit it.
struct SizeOverview: View {
    let state: EditorState
    let actions: EditorActions

    private static let thumbnailScale: CGFloat = 0.3
    private static let thumbnailHeight: CGFloat = 124

    var body: some View {
        HStack(spacing: 12) {
            ForEach(IslandSize.allCases, id: \.self) { size in
                Button {
                    actions.selectSize(size)
                } label: {
                    thumbnail(size)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Edit \(size.displayName)")
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func thumbnail(_ size: IslandSize) -> some View {
        let island = size.spec.islandSize
        let isCurrent = size == state.size
        return VStack(spacing: 6) {
            IslandView(layout: state.document.layout(for: size), size: size)
                .scaleEffect(Self.thumbnailScale, anchor: .top)
                .frame(
                    width: CGFloat(island.width) * Self.thumbnailScale,
                    height: CGFloat(island.height) * Self.thumbnailScale,
                    alignment: .top
                )
                .frame(maxHeight: .infinity, alignment: .top)
            Text("\(size.displayName) · \(state.document.layout(for: size).tiles.count) tiles")
                .font(.system(size: 11, weight: isCurrent ? .semibold : .regular))
                .foregroundStyle(isCurrent ? Color.white : StudioPalette.menuBarText)
        }
        .padding(10)
        .frame(maxWidth: .infinity)
        .frame(height: Self.thumbnailHeight)
        .background(StudioPalette.stage.opacity(0.9), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12).stroke(StudioPalette.accent, lineWidth: isCurrent ? 2 : 0)
        )
        .contentShape(Rectangle())
    }
}
