import IslandKit
import Testing

private let style = TileStyle(fill: .tileDefault, accent: .accentDefault, cornerRadius: 8)

private func tile(_ id: String, _ frame: GridRect) -> Tile {
    tile(id, .focusTimer, frame)
}

private func tile(_ id: String, _ widget: WidgetKind, _ frame: GridRect) -> Tile {
    Tile(id: id, widget: widget, frame: frame, style: style)
}

private func document(_ size: IslandSize, _ tiles: [Tile]) -> IslandDocument {
    IslandDocument(name: "Test", layouts: [size: IslandLayout(tiles: tiles)])
}

@Suite("Island validator")
struct IslandValidatorTests {
    @Test("Every template is valid")
    func templatesAreValid() {
        for template in IslandTemplates.all {
            #expect(IslandValidator.issues(in: template).isEmpty, "\(template.name)")
        }
    }

    @Test("Every template designs all four sizes")
    func templatesCoverAllSizes() {
        for template in IslandTemplates.all {
            #expect(Set(template.layouts.keys) == Set(IslandSize.allCases), "\(template.name)")
        }
    }

    @Test("An empty document is valid")
    func emptyIsValid() {
        #expect(IslandValidator.issues(in: .empty(named: "New island")).isEmpty)
    }

    @Test("A tile poking outside the content area is reported")
    func outOfBounds() {
        let doc = document(.large, [tile("a", GridRect(x: 450, y: 0, width: 100, height: 50))])
        #expect(IslandValidator.issues(in: doc) == [.outOfBounds(size: .large, tileID: "a")])
    }

    @Test("Negative coordinates are out of bounds")
    func negative() {
        let doc = document(.large, [tile("a", GridRect(x: -10, y: 0, width: 100, height: 50))])
        #expect(IslandValidator.issues(in: doc) == [.outOfBounds(size: .large, tileID: "a")])
    }

    @Test("A Wings tile covering the notch is reported")
    func coversNotch() {
        let doc = document(.wings, [tile("a", GridRect(x: 60, y: 0, width: 60, height: 24))])
        #expect(IslandValidator.issues(in: doc) == [.coversNotch(tileID: "a")])
    }

    @Test("Overlapping tiles are reported once per pair")
    func overlap() {
        let doc = document(
            .large,
            [
                tile("a", GridRect(x: 0, y: 0, width: 100, height: 100)),
                tile("b", .wordGoal, GridRect(x: 50, y: 50, width: 100, height: 100)),
            ]
        )
        #expect(IslandValidator.issues(in: doc) == [.overlap(size: .large, firstID: "a", secondID: "b")])
    }

    @Test("Touching edges are not an overlap")
    func touching() {
        let doc = document(
            .large,
            [
                tile("a", GridRect(x: 0, y: 0, width: 100, height: 100)),
                tile("b", .wordGoal, GridRect(x: 100, y: 0, width: 100, height: 100)),
            ]
        )
        #expect(IslandValidator.issues(in: doc).isEmpty)
    }

    @Test("Duplicate tile ids are reported")
    func duplicateID() {
        let doc = document(
            .large,
            [
                tile("a", GridRect(x: 0, y: 0, width: 100, height: 100)),
                tile("a", GridRect(x: 200, y: 0, width: 100, height: 100)),
            ]
        )
        #expect(IslandValidator.issues(in: doc) == [.duplicateTileID(size: .large, tileID: "a")])
    }

    @Test("A tile smaller than its widget's minimum is reported")
    func belowMinimum() {
        let doc = document(.large, [tile("a", .nextMeeting, GridRect(x: 0, y: 0, width: 30, height: 30))])
        #expect(IslandValidator.issues(in: doc) == [.belowMinimumSize(size: .large, tileID: "a")])
    }

    @Test("A corner radius above half the shorter side is reported")
    func cornerRadius() {
        var bad = tile("a", GridRect(x: 0, y: 0, width: 100, height: 40))
        bad.style.cornerRadius = 21
        #expect(
            IslandValidator.issues(in: document(.large, [bad])) == [.invalidCornerRadius(size: .large, tileID: "a")]
        )
    }

    @Test("A name longer than the limit is reported")
    func longName() {
        let name = String(repeating: "a", count: IslandValidator.maxNameLength + 1)
        #expect(IslandValidator.issues(in: .empty(named: name)) == [.nameTooLong])
    }

    @Test("A blank name is reported")
    func blankName() {
        #expect(IslandValidator.issues(in: .empty(named: "  ")) == [.blankName])
    }
}
