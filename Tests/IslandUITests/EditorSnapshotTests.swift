import IslandKit
import IslandUI
import SwiftUI
import Testing

/// The whole editor window in the states that matter. ColorPicker and TextField are AppKit-backed
/// and render as placeholders here (AGENTS.md §6.5); the running app is checked by eye.
@MainActor
@Suite("Editor snapshots")
struct EditorSnapshotTests {
    private static let window = EditorMetrics.windowSize

    @Test("Nothing selected shows the island panel")
    func idle() {
        let state = EditorState(document: IslandTemplates.writer, size: .large, canUndo: true)
        Snapshot.assertMatches(
            EditorView(state: state, actions: EditorActions()),
            size: Self.window,
            named: "editor-idle"
        )
    }

    @Test("A selected tile shows its outline, handle and properties")
    func selected() {
        let state = EditorState(
            document: IslandTemplates.writer,
            size: .large,
            selectedTileID: "wordGoal-1",
            canUndo: true,
            hasUnsavedChanges: true,
            notice: "That spot is taken, so the tile stayed put."
        )
        Snapshot.assertMatches(
            EditorView(state: state, actions: EditorActions()),
            size: Self.window,
            named: "editor-selected"
        )
    }

    @Test("First launch shows the welcome card over the editor")
    func welcome() {
        let state = EditorState(document: IslandTemplates.writer, size: .large, showsWelcome: true)
        Snapshot.assertMatches(
            EditorView(state: state, actions: EditorActions()),
            size: Self.window,
            named: "editor-welcome"
        )
    }
}
