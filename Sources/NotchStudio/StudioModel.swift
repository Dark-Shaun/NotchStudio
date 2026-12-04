import Foundation
import IslandKit
import IslandUI
import Observation

/// The single source of truth: the document (through its undo history), the size being edited,
/// the selection and the open file. Views read `state` and act through `actions`.
@MainActor
@Observable
final class StudioModel {
    private(set) var history: EditHistory<IslandDocument>
    private(set) var size: IslandSize = .large
    private(set) var selectedTileID: String?
    private(set) var fileURL: URL?
    private(set) var notice: String?
    private var savedDocument: IslandDocument
    @ObservationIgnored private let autosave: AutosaveStore

    init(autosave: AutosaveStore = AutosaveStore()) {
        self.autosave = autosave
        if let restored = autosave.load() {
            // Autosave keeps the design but not which file it came from, so a restored design
            // counts as unsaved (unless it's empty) and New/Open will ask before replacing it.
            self.history = EditHistory(restored)
            self.savedDocument = .empty(named: restored.name)
        } else {
            self.history = EditHistory(IslandTemplates.writer)
            self.savedDocument = IslandTemplates.writer
        }
    }

    var document: IslandDocument { history.present }
    var hasUnsavedChanges: Bool { document != savedDocument }
    var canDeleteSelection: Bool { selectedTileID != nil }

    var state: EditorState {
        EditorState(
            document: document,
            size: size,
            selectedTileID: selectedTileID,
            canUndo: history.canUndo,
            canRedo: history.canRedo,
            fileName: fileURL?.lastPathComponent ?? "Untitled",
            hasUnsavedChanges: hasUnsavedChanges,
            notice: notice
        )
    }

    // MARK: Editing

    func selectSize(_ newSize: IslandSize) {
        size = newSize
        selectedTileID = nil
        notice = nil
    }

    func selectTile(_ id: String?) {
        selectedTileID = id
        notice = nil
    }

    func addWidget(_ widget: WidgetKind, at point: GridPoint?) {
        guard let placement = document.layout(for: size).placing(widget, centeredAt: point, in: size) else {
            notice = "No room for \(widget.displayName) in \(size.displayName). Make space first."
            return
        }
        commit(layout: placement.layout)
        selectedTileID = placement.tileID
    }

    func moveTile(_ id: String, to origin: GridPoint) {
        edit(refusal: "That spot is taken, so the tile stayed put.") { $0.moving(id, to: origin, in: size) }
    }

    /// Moves the selected tile one grid step (Option + arrow keys).
    func nudgeSelection(dx: Int, dy: Int) {
        guard let id = selectedTileID, let tile = document.layout(for: size).tile(withID: id) else { return }
        let step = size.spec.gridStep
        let origin = GridPoint(x: tile.frame.x + dx * step, y: tile.frame.y + dy * step)
        edit(refusal: "Can't move further that way.", coalescingKey: "nudge-\(size.rawValue)-\(id)") {
            $0.moving(id, to: origin, in: size)
        }
    }

    func resizeTile(_ id: String, to newSize: GridSize) {
        edit(refusal: "That size would cover another tile or the notch.") { $0.resizing(id, to: newSize, in: size) }
    }

    func restyleTile(_ id: String, _ style: TileStyle) {
        edit(refusal: nil, coalescingKey: "style-\(size.rawValue)-\(id)") { $0.restyling(id, style) }
    }

    func deleteSelection() {
        guard let id = selectedTileID else { return }
        edit(refusal: nil) { $0.removing(id) }
        selectedTileID = nil
    }

    func deleteTile(_ id: String) {
        edit(refusal: nil) { $0.removing(id) }
        if selectedTileID == id { selectedTileID = nil }
    }

    func applyTemplate(_ template: IslandDocument) {
        selectedTileID = nil
        commit(template)
    }

    /// Rebuilds Compact, Medium and Wings from Large in one undoable step.
    func makeOtherSizes() {
        guard let made = document.generatingOtherSizes() else {
            notice = "Add tiles to the Large size first. The other sizes are made from it."
            return
        }
        selectedTileID = nil
        commit(made)
        notice = "Made Compact, Medium and Wings from Large. Undo brings back the old ones."
    }

    func setBehavior(_ behavior: IslandBehavior) {
        var copy = document
        copy.behavior = behavior
        commit(copy)
    }

    func rename(_ name: String) {
        guard !name.allSatisfy(\.isWhitespace) else { return }
        var copy = document
        copy.name = String(name.prefix(IslandValidator.maxNameLength))
        commit(copy, coalescingKey: "rename")
    }

    func undo() {
        guard history.undo() != nil else { return }
        afterHistoryStep()
    }

    func redo() {
        guard history.redo() != nil else { return }
        afterHistoryStep()
    }

    func show(notice text: String) {
        notice = text
    }

    // MARK: Files

    func newIsland() {
        history = EditHistory(.empty(named: "New island"))
        savedDocument = history.present
        fileURL = nil
        selectedTileID = nil
        notice = nil
        autosave.save(history.present)
    }

    func didOpen(_ opened: IslandDocument, from url: URL) {
        history = EditHistory(opened)
        savedDocument = opened
        fileURL = url
        selectedTileID = nil
        notice = nil
        autosave.save(opened)
    }

    func didSave(to url: URL) {
        savedDocument = document
        fileURL = url
        notice = nil
    }

    // MARK: Private

    /// `coalescingKey` merges a run of same-kind edits (dragging a color) into one undo step.
    private func edit(
        refusal: String?,
        coalescingKey: String? = nil,
        _ change: (IslandLayout) -> IslandLayout?
    ) {
        guard let layout = change(document.layout(for: size)) else {
            notice = refusal
            return
        }
        commit(layout: layout, coalescingKey: coalescingKey)
    }

    private func commit(layout: IslandLayout, coalescingKey: String? = nil) {
        var copy = document
        copy.layouts[size] = layout
        commit(copy, coalescingKey: coalescingKey)
    }

    private func commit(_ newDocument: IslandDocument, coalescingKey: String? = nil) {
        history.record(newDocument, coalescingKey: coalescingKey)
        notice = nil
        autosave.save(newDocument)
    }

    private func afterHistoryStep() {
        notice = nil
        if let id = selectedTileID, document.layout(for: size).tile(withID: id) == nil {
            selectedTileID = nil
        }
        autosave.save(document)
    }
}
