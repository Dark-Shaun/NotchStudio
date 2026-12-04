import AppKit
import IslandKit
import SwiftUI

/// The menu bar item: what's in the notch, the timer, opening the editor, Open at Login, Quit.
/// It keeps the app reachable after the editor window is closed.
struct MenuBarContent: View {
    let runtime: IslandRuntime
    let loginItem: LoginItemController
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let island = runtime.island {
            Text("In your notch: \(island.name)")
            timerItems
            Divider()
            Button("Stop Showing This Island") { runtime.remove() }
        } else {
            Text("No island in your notch yet")
            Text("Design one, then click Publish.")
        }
        Divider()
        WordGoalMenu(words: runtime.words)
        Divider()
        Button("Open Notch Studio") {
            NSApplication.shared.setActivationPolicy(.regular)
            openWindow(id: "editor")
            NSApplication.shared.activate()
        }
        Toggle("Open at Login", isOn: Binding(get: { loginItem.state.isOn }, set: { loginItem.choose(isOn: $0) }))
            .onAppear { loginItem.refresh() }
        Divider()
        Button("Quit Notch Studio") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    @ViewBuilder
    private var timerItems: some View {
        switch runtime.timer.phase {
        case .idle:
            ForEach([15, 25, 50], id: \.self) { minutes in
                Button("Start \(minutes) min Focus") { runtime.start(minutes: minutes) }
            }
        case .running:
            Text("\(FocusTimer.text(for: runtime.timer.remaining)) left")
            Button("Pause") { runtime.pause() }
            Button("Stop") { runtime.stop() }
        case .paused:
            Text("Paused \u{00B7} \(FocusTimer.text(for: runtime.timer.remaining)) left")
            Button("Resume") { runtime.resume() }
            Button("Stop") { runtime.stop() }
        case .finished:
            Text("Focus session done")
            Button("Dismiss") { runtime.stop() }
        }
    }
}

/// Word Goal menu items: which document is counted, choosing one, and the daily goal.
struct WordGoalMenu: View {
    let words: WordGoalMonitor

    var body: some View {
        Menu("Word Goal") {
            Text(words.documentName.map { "Counting: \($0)" } ?? "No document chosen")
            Button("Choose Document\u{2026}") { words.chooseDocument() }
            Button("Set Daily Goal (\(WidgetSample.grouped(words.goal)) words)\u{2026}") { askForGoal() }
        }
    }

    private func askForGoal() {
        let alert = NSAlert()
        alert.messageText = "Daily word goal"
        alert.informativeText = "How many words do you want to write each day?"
        let field = NSTextField(frame: NSRect(x: 0, y: 0, width: 200, height: 24))
        field.stringValue = String(words.goal)
        alert.accessoryView = field
        alert.addButton(withTitle: "Set Goal")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let digits = field.stringValue.filter(\.isNumber)
        if let value = Int(digits), value > 0 { words.setGoal(value) }
    }
}
