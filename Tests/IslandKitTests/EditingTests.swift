import IslandKit
import Testing

private let style = TileStyle(fill: .tileDefault, accent: .accentDefault, cornerRadius: 8)

private func layout(_ frames: [String: GridRect]) -> IslandLayout {
    IslandLayout(
        tiles: frames.sorted { $0.key < $1.key }
            .map { Tile(id: $0.key, widget: .focusTimer, frame: $0.value, style: style) }
    )
}

@Suite("Placing widgets")
struct PlacingTests {
    @Test("A widget dropped on empty space is centered on the drop point, snapped to the grid")
    func placesAtPoint() throws {
        let result = try #require(IslandLayout().placing(.wordGoal, centeredAt: GridPoint(x: 253, y: 98), in: .large))
        let placed = try #require(result.layout.tile(withID: result.tileID))
        #expect(placed.widget == .wordGoal)
        #expect(placed.frame.size == WidgetKind.wordGoal.defaultSize(in: .large))
        #expect(placed.frame.x % 10 == 0 && placed.frame.y % 10 == 0)
        #expect(abs(placed.frame.midX - 253) <= 10 && abs(placed.frame.midY - 98) <= 10)
    }

    @Test("A drop near the edge is pulled inside the content area")
    func clampsToEdge() throws {
        let result = try #require(
            IslandLayout().placing(.focusTimer, centeredAt: GridPoint(x: 999, y: 999), in: .large)
        )
        let placed = try #require(result.layout.tile(withID: result.tileID))
        #expect(placed.frame.maxX == 500 && placed.frame.maxY == 190)
    }

    @Test("A drop onto an existing tile moves to the nearest free spot")
    func avoidsOverlap() throws {
        let start = layout(["a": GridRect(x: 0, y: 0, width: 200, height: 190)])
        let result = try #require(start.placing(.nowPlaying, centeredAt: GridPoint(x: 100, y: 95), in: .large))
        #expect(IslandValidator.issues(in: IslandDocument(name: "T", layouts: [.large: result.layout])).isEmpty)
        #expect(result.layout.tiles.count == 2)
    }

    @Test("A Wings drop on the notch lands beside it")
    func wingsAvoidNotch() throws {
        let result = try #require(IslandLayout().placing(.focusTimer, centeredAt: GridPoint(x: 192, y: 12), in: .wings))
        let placed = try #require(result.layout.tile(withID: result.tileID))
        #expect(!placed.frame.intersects(try #require(IslandSize.wings.spec.notchExclusion)))
    }

    @Test("When the island is full, placing is refused")
    func refusesWhenFull() {
        let full = layout(["a": GridRect(x: 0, y: 0, width: 280, height: 30)])
        #expect(full.placing(.focusTimer, centeredAt: GridPoint(x: 10, y: 10), in: .compact) == nil)
    }

    @Test("Without a drop point, tiles fill from the top-left")
    func fillsFromTopLeft() throws {
        let first = try #require(IslandLayout().placing(.focusTimer, centeredAt: nil, in: .large))
        #expect(first.layout.tile(withID: first.tileID)?.frame.origin == GridPoint(x: 0, y: 0))
        let second = try #require(first.layout.placing(.wordGoal, centeredAt: nil, in: .large))
        let placed = try #require(second.layout.tile(withID: second.tileID))
        #expect(placed.frame == GridRect(x: 210, y: 0, width: 240, height: 60))
    }

    @Test("A widget shrinks to fit the free space before falling back to its minimum")
    func shrinksToFit() throws {
        let start = layout(["a": GridRect(x: 150, y: 0, width: 200, height: 190)])
        let result = try #require(start.placing(.wordGoal, centeredAt: GridPoint(x: 70, y: 30), in: .large))
        let placed = try #require(result.layout.tile(withID: result.tileID))
        #expect(placed.frame.size == GridSize(width: 140, height: 60))
    }

    @Test("New tile ids are unique and readable")
    func uniqueIDs() throws {
        let first = try #require(IslandLayout().placing(.focusTimer, centeredAt: GridPoint(x: 50, y: 50), in: .large))
        let second = try #require(first.layout.placing(.focusTimer, centeredAt: GridPoint(x: 400, y: 50), in: .large))
        #expect(first.tileID == "focusTimer-1")
        #expect(second.tileID == "focusTimer-2")
    }
}

@Suite("Moving and resizing")
struct MoveResizeTests {
    private let start = layout([
        "a": GridRect(x: 0, y: 0, width: 100, height: 100),
        "b": GridRect(x: 300, y: 0, width: 100, height: 100),
    ])

    @Test("Moving snaps to the grid")
    func moveSnaps() throws {
        let moved = try #require(start.moving("a", to: GridPoint(x: 123, y: 47), in: .large))
        #expect(moved.tile(withID: "a")?.frame.origin == GridPoint(x: 120, y: 50))
    }

    @Test("Moving past the edge clamps inside")
    func moveClamps() throws {
        let moved = try #require(start.moving("a", to: GridPoint(x: -50, y: 500), in: .large))
        #expect(moved.tile(withID: "a")?.frame.origin == GridPoint(x: 0, y: 90))
    }

    @Test("Moving onto another tile is refused")
    func moveOntoOther() {
        #expect(start.moving("a", to: GridPoint(x: 250, y: 0), in: .large) == nil)
    }

    @Test("Moving a Wings tile onto the notch is refused, across it is fine")
    func wingsMove() throws {
        let wings = layout(["a": GridRect(x: 0, y: 0, width: 80, height: 24)])
        #expect(wings.moving("a", to: GridPoint(x: 120, y: 0), in: .wings) == nil)
        let across = try #require(wings.moving("a", to: GridPoint(x: 300, y: 0), in: .wings))
        #expect(across.tile(withID: "a")?.frame.origin == GridPoint(x: 300, y: 0))
    }

    @Test("Resizing snaps, keeps the minimum and stays inside")
    func resizeClamps() throws {
        let small = try #require(start.resizing("a", to: GridSize(width: 3, height: 3), in: .large))
        #expect(small.tile(withID: "a")?.frame.size == WidgetKind.focusTimer.minimumSize)
        let big = try #require(start.resizing("b", to: GridSize(width: 999, height: 999), in: .large))
        #expect(big.tile(withID: "b")?.frame.size == GridSize(width: 200, height: 190))
    }

    @Test("Resizing over another tile is refused")
    func resizeOntoOther() {
        #expect(start.resizing("a", to: GridSize(width: 350, height: 100), in: .large) == nil)
    }

    @Test("Resizing shrinks the corner radius when it no longer fits")
    func resizeKeepsRadiusValid() throws {
        var tall = start
        tall = tall.restyling("a", TileStyle(fill: .tileDefault, accent: .accentDefault, cornerRadius: 40))
        let resized = try #require(tall.resizing("a", to: GridSize(width: 100, height: 40), in: .large))
        #expect(resized.tile(withID: "a")?.style.cornerRadius == 20)
    }

    @Test("Unknown tile ids are refused")
    func unknownTile() {
        #expect(start.moving("zzz", to: GridPoint(x: 0, y: 0), in: .large) == nil)
        #expect(start.resizing("zzz", to: GridSize(width: 100, height: 100), in: .large) == nil)
    }

    @Test("Restyling clamps a too-large corner radius")
    func restyleClamps() {
        let restyled = start.restyling("a", TileStyle(fill: .tileDefault, accent: .accentDefault, cornerRadius: 90))
        #expect(restyled.tile(withID: "a")?.style.cornerRadius == 50)
    }

    @Test("Removing deletes only that tile")
    func remove() {
        #expect(start.removing("a").tiles.map(\.id) == ["b"])
    }
}

@Suite("Edit history")
struct EditHistoryTests {
    @Test("Undo and redo walk back and forth")
    func undoRedo() {
        var history = EditHistory(1)
        history.record(2)
        history.record(3)
        #expect(history.undo() == 2)
        #expect(history.undo() == 1)
        #expect(history.undo() == nil)
        #expect(history.present == 1)
        #expect(history.redo() == 2)
        #expect(history.canRedo)
    }

    @Test("A new edit clears the redo stack")
    func recordClearsRedo() {
        var history = EditHistory(1)
        history.record(2)
        _ = history.undo()
        history.record(5)
        #expect(!history.canRedo)
        #expect(history.present == 5)
    }

    @Test("Recording the same value is not a step")
    func ignoresNoOp() {
        var history = EditHistory(1)
        history.record(1)
        #expect(!history.canUndo)
    }

    @Test("A run of edits with the same key is one undo step")
    func coalesces() {
        var history = EditHistory("New")
        history.record("N", coalescingKey: "rename")
        history.record("Ne", coalescingKey: "rename")
        history.record("Nest", coalescingKey: "rename")
        #expect(history.present == "Nest")
        #expect(history.undo() == "New")
        #expect(!history.canUndo)
    }

    @Test("A different key, or an undo, starts a new step")
    func coalescingBreaks() {
        var history = EditHistory(0)
        history.record(1, coalescingKey: "a")
        history.record(2, coalescingKey: "b")
        history.record(3, coalescingKey: "b")
        #expect(history.undo() == 1)
        history.record(9, coalescingKey: "a")
        history.record(10, coalescingKey: "a")
        #expect(history.undo() == 1)
        #expect(history.undo() == 0)
    }

    @Test("History keeps at most its capacity of undo steps")
    func capped() {
        var history = EditHistory(0, capacity: 3)
        for value in 1...10 { history.record(value) }
        var steps = 0
        while history.undo() != nil { steps += 1 }
        #expect(steps == 3)
        #expect(history.present == 7)
    }
}
