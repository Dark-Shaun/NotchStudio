import IslandKit
import Testing

private func island(with widgets: [WidgetKind], in size: IslandSize = .large) -> IslandDocument {
    var layout = IslandLayout()
    for widget in widgets {
        if let placed = layout.placing(widget, centeredAt: nil, in: size) { layout = placed.layout }
    }
    return IslandDocument(name: "T", layouts: [size: layout])
}

@Suite("Access an island needs")
struct AccessNeedsTests {
    @Test("Only the timer needs nothing")
    func timerOnly() {
        #expect(AccessNeeds.required(for: island(with: [.focusTimer])).isEmpty)
    }

    @Test("Each widget asks only for its own access, in a fixed order")
    func eachWidget() {
        let all = island(with: [.wordGoal, .nowPlaying, .nextMeeting, .focusTimer])
        #expect(AccessNeeds.required(for: all) == [.calendar, .wordDocument, .musicControl])
    }

    @Test("Widgets in any size count, not just Large")
    func anySize() {
        #expect(AccessNeeds.required(for: island(with: [.nextMeeting], in: .wings)) == [.calendar])
    }

    @Test("A widget used twice asks once")
    func noDuplicates() {
        var doc = island(with: [.nextMeeting])
        doc.layouts[.medium] = island(with: [.nextMeeting], in: .medium).layout(for: .medium)
        #expect(AccessNeeds.required(for: doc) == [.calendar])
    }
}
