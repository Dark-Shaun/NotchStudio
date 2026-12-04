import IslandKit
import Testing

private func largeOnly(_ document: IslandDocument) -> IslandDocument {
    var copy = document
    copy.layouts = [.large: document.layout(for: .large)]
    return copy
}

@Suite("Make other sizes from Large")
struct GenerateSizesTests {
    @Test("Compact, Medium and Wings are made, and every result is valid")
    func makesAllSizes() throws {
        let made = try #require(largeOnly(IslandTemplates.writer).generatingOtherSizes())
        for size in [IslandSize.compact, .medium, .wings] {
            #expect(!made.layout(for: size).tiles.isEmpty, "\(size)")
        }
        #expect(IslandValidator.issues(in: made).isEmpty)
    }

    @Test("Large itself is left exactly as it was")
    func largeUnchanged() throws {
        let source = largeOnly(IslandTemplates.writer)
        let made = try #require(source.generatingOtherSizes())
        #expect(made.layout(for: .large) == source.layout(for: .large))
    }

    @Test("The timer comes first, so it always makes it into the smaller sizes")
    func timerFirst() throws {
        let made = try #require(largeOnly(IslandTemplates.writer).generatingOtherSizes())
        for size in [IslandSize.compact, .medium, .wings] {
            #expect(made.layout(for: size).tiles.first?.widget == .focusTimer, "\(size)")
        }
    }

    @Test("Wings gets one tile on each side of the notch")
    func wingsBothSides() throws {
        let made = try #require(largeOnly(IslandTemplates.writer).generatingOtherSizes())
        let tiles = made.layout(for: .wings).tiles
        #expect(tiles.count == 2)
        let notch = try #require(IslandSize.wings.spec.notchExclusion)
        #expect(tiles.contains { $0.frame.maxX <= notch.x })
        #expect(tiles.contains { $0.frame.x >= notch.maxX })
    }

    @Test("Colors carry over from the Large tiles")
    func keepsColors() throws {
        var source = largeOnly(IslandTemplates.writer)
        var large = source.layout(for: .large)
        large.tiles[0].style.fill = HexColor.fillPalette[2]
        source.layouts[.large] = large
        let made = try #require(source.generatingOtherSizes())
        let timer = try #require(made.layout(for: .compact).tiles.first { $0.widget == .focusTimer })
        #expect(timer.style.fill == HexColor.fillPalette[2])
    }

    @Test("With nothing in Large there is nothing to make")
    func emptyLarge() {
        #expect(IslandDocument.empty(named: "X").generatingOtherSizes() == nil)
    }
}
