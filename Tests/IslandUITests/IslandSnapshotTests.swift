import IslandKit
import IslandUI
import SwiftUI
import Testing

/// Every template at every size, on the mockup's dark stage.
@MainActor
@Suite("Island snapshots")
struct IslandSnapshotTests {
    private static let stagePadding: CGFloat = 20

    @Test("Templates render at every size", arguments: IslandTemplates.all.map(\.name))
    func template(named name: String) throws {
        let document = try #require(IslandTemplates.all.first { $0.name == name })
        for size in IslandSize.allCases {
            let island = size.spec.islandSize
            let canvas = CGSize(
                width: CGFloat(island.width) + Self.stagePadding * 2,
                height: CGFloat(island.height) + Self.stagePadding
            )
            let view = IslandView(layout: document.layout(for: size), size: size, showsNotchGuide: true)
                .frame(width: canvas.width, height: canvas.height, alignment: .top)
                .background(StudioPalette.stage)
            Snapshot.assertMatches(view, size: canvas, named: "\(document.name.lowercased())-\(size.rawValue)")
        }
    }

    @Test("A narrow, tall timer stacks its ring above the time")
    func narrowTimer() {
        let tile = Tile(
            id: "focusTimer-1",
            widget: .focusTimer,
            frame: GridRect(x: 0, y: 0, width: 60, height: 140),
            style: .standard
        )
        let view = TileView(tile: tile).padding(10).background(Color.black)
        Snapshot.assertMatches(view, size: CGSize(width: 80, height: 160), named: "narrow-timer")
    }

    @Test("Sizes made from the Writer Large design look right")
    func generatedSizes() throws {
        var source = IslandTemplates.writer
        source.layouts = [.large: source.layout(for: .large)]
        let made = try #require(source.generatingOtherSizes())
        for size in [IslandSize.compact, .medium, .wings] {
            let island = size.spec.islandSize
            let canvas = CGSize(width: CGFloat(island.width) + 40, height: CGFloat(island.height) + 20)
            let view = IslandView(layout: made.layout(for: size), size: size, showsNotchGuide: true)
                .frame(width: canvas.width, height: canvas.height, alignment: .top)
                .background(StudioPalette.stage)
            Snapshot.assertMatches(view, size: canvas, named: "generated-\(size.rawValue)")
        }
    }
}
