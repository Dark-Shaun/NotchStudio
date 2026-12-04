import IslandKit
import SwiftUI

/// Left panel: widgets to click or drag in, and templates to start from.
struct LibraryPanel: View {
    let actions: EditorActions

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            SectionHeading(text: "Widgets")
            ForEach(WidgetKind.allCases, id: \.self) { widget in
                libraryItem(widget)
            }
            Text("Click to add, or drag onto the island.")
                .font(.system(size: 11))
                .foregroundStyle(StudioPalette.quiet)
            SectionHeading(text: "Start from a template").padding(.top, 14)
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                ForEach(IslandTemplates.all, id: \.name) { template in
                    Button(template.name) { actions.applyTemplate(template) }
                        .buttonStyle(StudioButtonStyle())
                }
                Button("Empty") { actions.applyTemplate(.empty(named: "New island")) }
                    .buttonStyle(StudioButtonStyle())
            }
            Spacer()
        }
        .padding(16)
        .frame(width: EditorMetrics.leftPanelWidth)
        .frame(maxHeight: .infinity)
        .background(StudioPalette.panel)
    }

    private func libraryItem(_ widget: WidgetKind) -> some View {
        HStack(spacing: 10) {
            Image(systemName: widget.symbolName).frame(width: 18)
            Text(widget.displayName).font(.system(size: 13, weight: .medium))
            Spacer()
            Image(systemName: "line.3.horizontal").foregroundStyle(StudioPalette.quiet)
        }
        .foregroundStyle(StudioPalette.text)
        .padding(.horizontal, 12)
        .frame(minHeight: EditorMetrics.rowHeight)
        .background(StudioPalette.item, in: RoundedRectangle(cornerRadius: EditorMetrics.controlRadius))
        .overlay(RoundedRectangle(cornerRadius: EditorMetrics.controlRadius).stroke(StudioPalette.border))
        .contentShape(Rectangle())
        .onTapGesture { actions.addWidget(widget, nil) }
        .draggable(widget.rawValue) {
            Label(widget.displayName, systemImage: widget.symbolName)
                .padding(8)
                .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 8))
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint("Adds a \(widget.displayName) tile")
        .accessibilityAction { actions.addWidget(widget, nil) }
    }
}

/// Right panel: the selected tile's position, size, colors and corners; otherwise the island.
struct PropertiesPanel: View {
    let state: EditorState
    let actions: EditorActions

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let tile = state.selectedTile {
                tileProperties(tile)
            } else {
                islandProperties
            }
            Spacer()
        }
        .padding(16)
        .frame(width: EditorMetrics.rightPanelWidth)
        .frame(maxHeight: .infinity)
        .background(StudioPalette.panel)
    }

    @ViewBuilder
    private func tileProperties(_ tile: Tile) -> some View {
        let step = state.size.spec.gridStep
        SectionHeading(text: "Selected")
        Text("\(tile.widget.displayName) tile").font(.system(size: 15, weight: .semibold))
        Text("Shows sample data while you design").font(.system(size: 12)).foregroundStyle(StudioPalette.label)
        PanelDivider()
        NumberRow(label: "X", value: tile.frame.x, step: step) {
            actions.moveTile(tile.id, GridPoint(x: $0, y: tile.frame.y))
        }
        NumberRow(label: "Y", value: tile.frame.y, step: step) {
            actions.moveTile(tile.id, GridPoint(x: tile.frame.x, y: $0))
        }
        NumberRow(label: "Width", value: tile.frame.width, step: step) {
            actions.resizeTile(tile.id, GridSize(width: $0, height: tile.frame.height))
        }
        NumberRow(label: "Height", value: tile.frame.height, step: step) {
            actions.resizeTile(tile.id, GridSize(width: tile.frame.width, height: $0))
        }
        NumberRow(label: "Corner radius", value: tile.style.cornerRadius, step: 2) { radius in
            var style = tile.style
            style.cornerRadius = max(0, radius)
            actions.restyleTile(tile.id, style)
        }
        PanelDivider()
        colorSection("Fill", colors: HexColor.fillPalette, selected: tile.style.fill) { color in
            var style = tile.style
            style.fill = color
            actions.restyleTile(tile.id, style)
        }
        colorSection("Accent", colors: HexColor.accentPalette, selected: tile.style.accent) { color in
            var style = tile.style
            style.accent = color
            actions.restyleTile(tile.id, style)
        }
        PanelDivider()
        Button(role: .destructive) {
            actions.deleteTile(tile.id)
        } label: {
            Label("Delete tile", systemImage: "trash")
        }
        .buttonStyle(StudioButtonStyle())
    }

    private func colorSection(
        _ title: String,
        colors: [HexColor],
        selected: HexColor,
        choose: @escaping (HexColor) -> Void
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(title).foregroundStyle(StudioPalette.label)
                Spacer()
                Text(selected.hex).font(.system(size: 11, design: .monospaced)).foregroundStyle(StudioPalette.quiet)
                ColorPicker(
                    "Custom \(title.lowercased()) color",
                    selection: Binding(get: { Color(selected) }, set: { choose(HexColor($0)) }),
                    supportsOpacity: false
                )
                .labelsHidden()
            }
            SwatchRow(colors: colors, selected: selected, label: title, choose: choose)
        }
    }

    @ViewBuilder
    private var islandProperties: some View {
        let spec = state.size.spec
        SectionHeading(text: "Island")
        TextField(
            "Island name",
            text: Binding(get: { state.document.name }, set: { actions.rename($0) })
        )
        .textFieldStyle(.roundedBorder)
        Text(
            "\(state.size.displayName): island \(spec.islandSize.width) × \(spec.islandSize.height) pt, "
                + "room for tiles \(spec.contentSize.width) × \(spec.contentSize.height) pt."
        )
        .font(.system(size: 12))
        .foregroundStyle(StudioPalette.label)
        .fixedSize(horizontal: false, vertical: true)
        Text("\(state.layout.tiles.count) tiles in this size. Click a tile to edit it.")
            .font(.system(size: 12))
            .foregroundStyle(StudioPalette.label)
        PanelDivider()
        BehaviorSection(behavior: state.document.behavior, choose: actions.setBehavior)
        PanelDivider()
        SectionHeading(text: "Share")
        HStack(spacing: 8) {
            Button("Copy JSON", action: actions.copyJSON).buttonStyle(StudioButtonStyle())
            Button("Save…", action: actions.save).buttonStyle(StudioButtonStyle())
        }
    }
}
