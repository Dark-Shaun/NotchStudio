import IslandKit
public import SwiftUI

/// The editable island: drop widgets in, drag tiles to move, drag the corner handle to resize.
/// Live drag state stays inside each tile view, so a drag redraws one tile and the document
/// changes once, on release (AGENTS.md §4.3).
public struct CanvasView: View {
    let state: EditorState
    let actions: EditorActions

    public init(state: EditorState, actions: EditorActions) {
        self.state = state
        self.actions = actions
    }

    public var body: some View {
        let spec = state.size.spec
        ZStack(alignment: .topLeading) {
            IslandBackground(size: state.size, showsNotchGuide: true)
                .contentShape(Rectangle())
                .onTapGesture { actions.selectTile(nil) }
            ForEach(state.layout.tiles) { tile in
                EditableTileView(
                    tile: tile,
                    size: state.size,
                    isSelected: tile.id == state.selectedTileID,
                    actions: actions
                )
            }
        }
        .frame(
            width: CGFloat(spec.islandSize.width),
            height: CGFloat(spec.islandSize.height),
            alignment: .topLeading
        )
        .dropDestination(for: String.self) { items, location in
            guard let widget = items.first.flatMap(WidgetKind.init(rawValue:)) else { return false }
            let point = GridPoint(
                x: Int(location.x.rounded()) - spec.insets.leading,
                y: Int(location.y.rounded()) - spec.insets.top
            )
            actions.addWidget(widget, point)
            return true
        }
    }
}

private struct EditableTileView: View {
    let tile: Tile
    let size: IslandSize
    let isSelected: Bool
    let actions: EditorActions

    @State private var moveOffset: CGSize = .zero
    @State private var resizeDelta: CGSize = .zero

    /// The tile as it looks mid-resize (the document isn't touched until release).
    private var liveTile: Tile {
        guard resizeDelta != .zero else { return tile }
        var copy = tile
        copy.frame.width = max(tile.widget.minimumSize.width, tile.frame.width + Int(resizeDelta.width))
        copy.frame.height = max(tile.widget.minimumSize.height, tile.frame.height + Int(resizeDelta.height))
        return copy
    }

    var body: some View {
        let insets = size.spec.insets
        TileView(tile: liveTile)
            .overlay(alignment: .bottomTrailing) {
                if isSelected { selectionChrome }
            }
            .contentShape(Rectangle())
            .onTapGesture { actions.selectTile(tile.id) }
            .gesture(moveGesture)
            .offset(moveOffset)
            .padding(.leading, CGFloat(insets.leading + tile.frame.x))
            .padding(.top, CGFloat(insets.top + tile.frame.y))
            .accessibilityAddTraits(isSelected ? [.isSelected, .isButton] : .isButton)
            .accessibilityAction { actions.selectTile(tile.id) }
    }

    /// Short tiles (Wings) get a smaller handle so it doesn't cover the text or the move area.
    private var handleHitSize: CGFloat {
        min(EditorMetrics.handleHitSize, CGFloat(min(tile.frame.width, tile.frame.height)) / 2)
    }

    private var handleSize: CGFloat { min(EditorMetrics.handleSize, handleHitSize * 0.6) }

    private var selectionChrome: some View {
        ZStack(alignment: .bottomTrailing) {
            RoundedRectangle(cornerRadius: CGFloat(tile.style.cornerRadius) + 3, style: .continuous)
                .stroke(StudioPalette.accent, lineWidth: EditorMetrics.selectionWidth)
                .padding(-3)
                .allowsHitTesting(false)
            RoundedRectangle(cornerRadius: 3)
                .fill(Color.white)
                .overlay(RoundedRectangle(cornerRadius: 3).stroke(StudioPalette.accent, lineWidth: 2))
                .frame(width: handleSize, height: handleSize)
                // The grab area sits fully inside the tile: the tile only takes mouse input
                // inside its own rectangle, so a handle hanging outside it can't be grabbed.
                .frame(width: handleHitSize, height: handleHitSize)
                .contentShape(Rectangle())
                .highPriorityGesture(resizeGesture)
                .accessibilityLabel("Resize \(tile.widget.displayName)")
        }
    }

    private var moveGesture: some Gesture {
        DragGesture(minimumDistance: 3, coordinateSpace: .global)
            .onChanged { value in
                if !isSelected { actions.selectTile(tile.id) }
                moveOffset = value.translation
            }
            .onEnded { value in
                let origin = GridPoint(
                    x: tile.frame.x + Int(value.translation.width.rounded()),
                    y: tile.frame.y + Int(value.translation.height.rounded())
                )
                moveOffset = .zero
                actions.moveTile(tile.id, origin)
            }
    }

    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .global)
            .onChanged { value in resizeDelta = value.translation }
            .onEnded { value in
                let newSize = GridSize(
                    width: tile.frame.width + Int(value.translation.width.rounded()),
                    height: tile.frame.height + Int(value.translation.height.rounded())
                )
                resizeDelta = .zero
                actions.resizeTile(tile.id, newSize)
            }
    }
}
