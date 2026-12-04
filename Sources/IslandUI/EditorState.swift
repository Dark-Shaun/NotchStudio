public import IslandKit

/// Everything the editor window shows. Built by the app's model; views only read it.
public struct EditorState: Equatable, Sendable {
    public var document: IslandDocument
    public var size: IslandSize
    public var selectedTileID: String?
    public var canUndo: Bool
    public var canRedo: Bool
    /// "Untitled" or the open file's name.
    public var fileName: String
    public var hasUnsavedChanges: Bool
    /// A short plain-words note about the last refused action, e.g. "That spot is taken".
    public var notice: String?
    /// True while "Preview on my Mac" shows the island in the real notch.
    public var isPreviewing: Bool
    /// Non-nil while the Publish window is open.
    public var publish: PublishProgress?
    /// Non-nil while the Publish checklist (access this island needs) is showing.
    public var publishSetup: [AccessItem]?
    /// True on first launch (and from Help → Show Welcome).
    public var showsWelcome: Bool

    public init(
        document: IslandDocument,
        size: IslandSize,
        selectedTileID: String? = nil,
        canUndo: Bool = false,
        canRedo: Bool = false,
        fileName: String = "Untitled",
        hasUnsavedChanges: Bool = false,
        notice: String? = nil,
        isPreviewing: Bool = false,
        publish: PublishProgress? = nil,
        showsWelcome: Bool = false
    ) {
        self.document = document
        self.size = size
        self.selectedTileID = selectedTileID
        self.canUndo = canUndo
        self.canRedo = canRedo
        self.fileName = fileName
        self.hasUnsavedChanges = hasUnsavedChanges
        self.notice = notice
        self.isPreviewing = isPreviewing
        self.publish = publish
        self.showsWelcome = showsWelcome
    }

    public var layout: IslandLayout { document.layout(for: size) }

    public var selectedTile: Tile? {
        selectedTileID.flatMap { layout.tile(withID: $0) }
    }
}

/// What the editor can ask the app to do. Views call these; the app's model decides.
@MainActor
public struct EditorActions {
    public var selectSize: (IslandSize) -> Void = { _ in }
    public var selectTile: (String?) -> Void = { _ in }
    /// Adds a widget centered on a content-area point, or somewhere sensible when `nil`.
    public var addWidget: (WidgetKind, GridPoint?) -> Void = { _, _ in }
    public var moveTile: (String, GridPoint) -> Void = { _, _ in }
    public var resizeTile: (String, GridSize) -> Void = { _, _ in }
    public var restyleTile: (String, TileStyle) -> Void = { _, _ in }
    public var deleteTile: (String) -> Void = { _ in }
    public var applyTemplate: (IslandDocument) -> Void = { _ in }
    public var rename: (String) -> Void = { _ in }
    public var undo: () -> Void = {}
    public var redo: () -> Void = {}
    public var newIsland: () -> Void = {}
    public var open: () -> Void = {}
    public var save: () -> Void = {}
    public var copyJSON: () -> Void = {}
    public var togglePreview: () -> Void = {}
    public var setBehavior: (IslandBehavior) -> Void = { _ in }
    public var publish: () -> Void = {}
    public var closePublish: () -> Void = {}
    public var requestAccess: (AccessKind) -> Void = { _ in }
    public var openAccessSettings: (AccessKind) -> Void = { _ in }
    public var confirmPublish: () -> Void = {}
    public var makeOtherSizes: () -> Void = {}
    public var dismissWelcome: () -> Void = {}

    public init() {}
}
