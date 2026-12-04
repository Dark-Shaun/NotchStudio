import IslandKit
import IslandUI
import SwiftUI

@main
struct NotchStudioApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var model: StudioModel
    @State private var preview: PreviewController
    @State private var publisher: Publisher
    @State private var runtime: IslandRuntime
    @State private var access: AccessCoordinator
    @State private var loginItem: LoginItemController
    /// First-launch welcome. A per-user convenience, so UserDefaults is the right home.
    @AppStorage("hasSeenWelcome") private var hasSeenWelcome = false

    init() {
        let model = StudioModel()
        let runtime = IslandRuntime()
        let loginItem = LoginItemController()
        _model = State(initialValue: model)
        _runtime = State(initialValue: runtime)
        _access = State(initialValue: AccessCoordinator(runtime: runtime))
        _preview = State(initialValue: PreviewController(model: model, runtime: runtime))
        _loginItem = State(initialValue: loginItem)
        _publisher = State(initialValue: Publisher(model: model, runtime: runtime, loginItem: loginItem))
    }

    var body: some Scene {
        Window("Notch Studio", id: "editor") {
            EditorView(state: editorState, actions: actions)
                .frame(
                    minWidth: EditorMetrics.minimumWindowSize.width,
                    minHeight: EditorMetrics.minimumWindowSize.height
                )
                // With the editor closed the app keeps running in the menu bar (keeping the
                // island in the notch), so it drops its Dock icon until the editor opens again.
                .onOpenURL { FileActions.openFile($0, into: model) }
                .modifier(QuietLoginLaunch(appDelegate: appDelegate))
                .onDisappear { NSApplication.shared.setActivationPolicy(.accessory) }
        }
        .defaultSize(width: EditorMetrics.windowSize.width, height: EditorMetrics.windowSize.height)
        .windowResizability(.contentMinSize)
        .commands { commands }

        MenuBarExtra("Notch Studio", systemImage: "rectangle.topthird.inset.filled") {
            MenuBarContent(runtime: runtime, loginItem: loginItem)
        }
        .menuBarExtraStyle(.menu)
    }

    private var editorState: EditorState {
        var state = model.state
        state.isPreviewing = preview.isShowing
        state.publish = publisher.progress
        state.publishSetup = publisher.setupKinds.map { access.items(for: $0) }
        state.showsWelcome = !hasSeenWelcome
        return state
    }

    private var actions: EditorActions {
        var actions = EditorActions()
        actions.selectSize = model.selectSize
        actions.selectTile = model.selectTile
        actions.addWidget = { model.addWidget($0, at: $1) }
        actions.moveTile = { model.moveTile($0, to: $1) }
        actions.resizeTile = { model.resizeTile($0, to: $1) }
        actions.restyleTile = model.restyleTile
        actions.deleteTile = model.deleteTile
        actions.applyTemplate = model.applyTemplate
        actions.rename = model.rename
        actions.undo = model.undo
        actions.redo = model.redo
        actions.newIsland = { FileActions.newIsland(in: model) }
        actions.open = { FileActions.open(into: model) }
        actions.save = { FileActions.save(model) }
        actions.copyJSON = { FileActions.copyJSON(of: model) }
        actions.togglePreview = preview.toggle
        actions.setBehavior = model.setBehavior
        actions.publish = {
            access.refresh()
            publisher.start(isGranted: access.isGranted)
        }
        actions.requestAccess = access.request
        actions.openAccessSettings = access.openSettings
        actions.confirmPublish = publisher.runSteps
        actions.closePublish = publisher.close
        actions.makeOtherSizes = model.makeOtherSizes
        actions.dismissWelcome = { hasSeenWelcome = true }
        return actions
    }

    @CommandsBuilder
    private var commands: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("New Island") { FileActions.newIsland(in: model) }.keyboardShortcut("n")
            Button("Open…") { FileActions.open(into: model) }.keyboardShortcut("o")
        }
        CommandGroup(replacing: .saveItem) {
            Button("Save") { FileActions.save(model) }.keyboardShortcut("s")
            Button("Save As…") { FileActions.save(model, choosingLocation: true) }.keyboardShortcut(
                "s",
                modifiers: [.command, .shift]
            )
        }
        CommandGroup(replacing: .undoRedo) {
            Button("Undo", action: model.undo).keyboardShortcut("z").disabled(!model.history.canUndo)
            Button("Redo", action: model.redo).keyboardShortcut("z", modifiers: [.command, .shift])
                .disabled(!model.history.canRedo)
        }
        CommandGroup(after: .pasteboard) {
            Button("Copy Island JSON") { FileActions.copyJSON(of: model) }.keyboardShortcut(
                "c",
                modifiers: [.command, .shift]
            )
            Button("Delete Tile", action: model.deleteSelection)
                .keyboardShortcut(.delete, modifiers: [])
                .disabled(!model.canDeleteSelection)
        }
        CommandGroup(replacing: .help) {
            Button("Show Welcome") { hasSeenWelcome = false }
        }
        CommandMenu("Island") {
            // A fixed label: macOS refreshes menu titles lazily, so a changing one can lag behind.
            Button("Show/Hide Preview on My Mac", action: preview.toggle)
                .keyboardShortcut("p")
            Button("Make Other Sizes from Large", action: model.makeOtherSizes)
            Divider()
            Group {
                Button("Move Tile Left") { model.nudgeSelection(dx: -1, dy: 0) }
                    .keyboardShortcut(.leftArrow, modifiers: .option)
                Button("Move Tile Right") { model.nudgeSelection(dx: 1, dy: 0) }
                    .keyboardShortcut(.rightArrow, modifiers: .option)
                Button("Move Tile Up") { model.nudgeSelection(dx: 0, dy: -1) }
                    .keyboardShortcut(.upArrow, modifiers: .option)
                Button("Move Tile Down") { model.nudgeSelection(dx: 0, dy: 1) }
                    .keyboardShortcut(.downArrow, modifiers: .option)
            }
            .disabled(!model.canDeleteSelection)
            Divider()
            Menu("Focus Timer") {
                ForEach([15, 25, 50], id: \.self) { minutes in
                    Button("Start \(minutes) min") { runtime.start(minutes: minutes) }
                }
                Divider()
                Button("Pause", action: runtime.pause)
                Button("Resume", action: runtime.resume)
                Button("Stop", action: runtime.stop)
            }
            .disabled(runtime.island == nil)
            WordGoalMenu(words: runtime.words)
            Button("Publish to My Notch") {
                access.refresh()
                publisher.start(isGranted: access.isGranted)
            }.keyboardShortcut(
                "p",
                modifiers: [.command, .shift]
            )
            // Also in the menu bar item, which macOS hides behind the notch when the menu bar is full.
            Button("Stop Showing This Island", action: runtime.remove)
                .disabled(runtime.island == nil)
            Toggle("Open at Login", isOn: Binding(get: { loginItem.state.isOn }, set: { loginItem.choose(isOn: $0) }))
            Divider()
            ForEach(Array(IslandSize.allCases.enumerated()), id: \.element) { index, size in
                Button("Edit \(size.displayName)") { model.selectSize(size) }
                    .keyboardShortcut(KeyEquivalent(Character(String(index + 1))))
            }
        }
    }
}
