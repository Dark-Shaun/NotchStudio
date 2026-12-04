import Foundation
import IslandKit
import Testing

private func document(_ trigger: IslandTrigger, collapses: Bool = false) -> IslandDocument {
    var doc = IslandTemplates.writer
    doc.behavior = IslandBehavior(trigger: trigger, collapsesAfterDelay: collapses)
    return doc
}

@Suite("Island behavior")
struct BehaviorTests {
    @Test("While a timer runs: hidden when idle, Wings while running, Large on hover")
    func whileTimerRuns() {
        let doc = document(.whileTimerRuns)
        #expect(doc.stage(isTimerActive: false, isHovered: false) == .hidden)
        #expect(doc.stage(isTimerActive: true, isHovered: false) == .wings)
        #expect(doc.stage(isTimerActive: false, isHovered: true) == .large)
    }

    @Test("Always: Wings even with no timer")
    func always() {
        #expect(document(.always).stage(isTimerActive: false, isHovered: false) == .wings)
    }

    @Test("Only on hover: hidden until hovered, even while a timer runs")
    func hoverOnly() {
        let doc = document(.hoverOnly)
        #expect(doc.stage(isTimerActive: true, isHovered: false) == .hidden)
        #expect(doc.stage(isTimerActive: true, isHovered: true) == .large)
    }

    @Test("Collapsed after the delay, a hovered island shows its resting stage")
    func collapsedByDelay() {
        let doc = document(.always, collapses: true)
        #expect(doc.stage(isTimerActive: false, isHovered: true, isCollapsedByDelay: true) == .wings)
        #expect(
            document(.hoverOnly, collapses: true).stage(isTimerActive: false, isHovered: true, isCollapsedByDelay: true)
                == .hidden
        )
    }

    @Test("An undesigned Wings layout rests hidden; an undesigned Large falls back to Wings")
    func undesignedSizes() {
        var doc = document(.always)
        doc.layouts[.wings] = nil
        #expect(doc.stage(isTimerActive: false, isHovered: false) == .hidden)
        var noLarge = document(.always)
        noLarge.layouts[.large] = nil
        #expect(noLarge.stage(isTimerActive: false, isHovered: true) == .wings)
    }

    @Test("New islands default to showing while a timer runs, no auto-collapse")
    func defaults() {
        #expect(
            IslandDocument.empty(named: "X").behavior
                == IslandBehavior(trigger: .whileTimerRuns, collapsesAfterDelay: false)
        )
    }
}

@Suite("Format v2 migration")
struct MigrationTests {
    @Test("A version 1 file still opens, with the default behavior, as version 2")
    func opensVersionOne() throws {
        let json = #"{"version": 1, "name": "Old", "layouts": {}}"#
        let doc = try IslandCodec.decode(Data(json.utf8))
        #expect(doc.version == 2)
        #expect(doc.behavior == .standard)
    }

    @Test("Behavior survives a round trip and is written in the file")
    func behaviorRoundTrip() throws {
        let doc = document(.hoverOnly, collapses: true)
        let data = try IslandCodec.encode(doc)
        #expect(try IslandCodec.decode(data) == doc)
        let json = try #require(String(data: data, encoding: .utf8))
        #expect(json.contains("\"trigger\" : \"hoverOnly\""))
        #expect(json.contains("\"version\" : 2"))
    }

    @Test("An unknown trigger is refused")
    func unknownTrigger() {
        let json =
            #"{"version": 2, "name": "X", "layouts": {}, "behavior": {"trigger": "sometimes", "collapsesAfterDelay": false}}"#
        #expect(throws: IslandCodecError.self) { try IslandCodec.decode(Data(json.utf8)) }
    }
}
