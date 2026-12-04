public import IslandKit
public import SwiftUI

/// One tile: its fill, corner radius and widget. Pure, so it snapshots.
public struct TileView: View {
    let tile: Tile
    let data: WidgetLiveData
    let actions: WidgetActions?

    public init(tile: Tile, data: WidgetLiveData = .sample, actions: WidgetActions? = nil) {
        self.tile = tile
        self.data = data
        self.actions = actions
    }

    public var body: some View {
        WidgetView(widget: tile.widget, accent: tile.style.accent, size: tile.frame.size, data: data, actions: actions)
            .frame(width: CGFloat(tile.frame.width), height: CGFloat(tile.frame.height))
            .background(
                Color(tile.style.fill),
                in: RoundedRectangle(cornerRadius: CGFloat(tile.style.cornerRadius), style: .continuous)
            )
            .accessibilityElement(children: actions == nil ? .combine : .contain)
            .accessibilityLabel(tile.widget.displayName)
    }
}

/// The black island for one size, without tiles. Optionally outlines the notch so designers
/// can see what's hidden behind it.
public struct IslandBackground: View {
    let size: IslandSize
    let showsNotchGuide: Bool

    public init(size: IslandSize, showsNotchGuide: Bool) {
        self.size = size
        self.showsNotchGuide = showsNotchGuide
    }

    public var body: some View {
        let spec = size.spec
        ZStack(alignment: .top) {
            IslandShape(bottomRadius: CGFloat(spec.cornerRadius)).fill(Color.black)
            if showsNotchGuide {
                IslandShape(bottomRadius: 10)
                    .stroke(IslandInk.notchGuide, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
                    .frame(width: CGFloat(NominalNotch.size.width), height: CGFloat(NominalNotch.size.height))
            }
        }
        .frame(width: CGFloat(spec.islandSize.width), height: CGFloat(spec.islandSize.height))
    }
}

/// A finished island: background plus every tile in place. Used for previews and snapshots;
/// the editor composes the same pieces with gestures on top.
public struct IslandView: View {
    let layout: IslandLayout
    let size: IslandSize
    let showsNotchGuide: Bool
    let data: WidgetLiveData
    let actions: WidgetActions?

    public init(
        layout: IslandLayout,
        size: IslandSize,
        showsNotchGuide: Bool = false,
        data: WidgetLiveData = .sample,
        actions: WidgetActions? = nil
    ) {
        self.layout = layout
        self.size = size
        self.showsNotchGuide = showsNotchGuide
        self.data = data
        self.actions = actions
    }

    public var body: some View {
        let insets = size.spec.insets
        ZStack(alignment: .topLeading) {
            IslandBackground(size: size, showsNotchGuide: showsNotchGuide)
            ForEach(layout.tiles) { tile in
                // Each tile gets only its own data, so a tile redraws only when its data changes.
                // Positioned with padding, not offset: offset moves only the drawing, so buttons
                // inside a tile (Now playing) would receive clicks in the wrong place.
                TileView(tile: tile, data: data.relevant(to: tile.widget), actions: actions)
                    .padding(.leading, CGFloat(insets.leading + tile.frame.x))
                    .padding(.top, CGFloat(insets.top + tile.frame.y))
            }
        }
        .frame(
            width: CGFloat(size.spec.islandSize.width),
            height: CGFloat(size.spec.islandSize.height),
            alignment: .topLeading
        )
    }
}
