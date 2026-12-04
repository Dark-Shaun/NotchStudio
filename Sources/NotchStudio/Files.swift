import AppKit
import Foundation
import IslandKit
import UniformTypeIdentifiers
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "files")

extension UTType {
    /// `.island` files: JSON in the island format.
    static let island = UTType(exportedAs: "com.notchstudio.island", conformingTo: .json)
}

/// Keeps the current design on disk after every edit so a crash or quit never loses work.
/// One small file, written only when the design changes.
struct AutosaveStore {
    private let url: URL?

    init(fileManager: FileManager = .default) {
        let folder = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Notch Studio", isDirectory: true)
        if let folder {
            try? fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        self.url = folder?.appendingPathComponent("autosave.island")
    }

    func load() -> IslandDocument? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? IslandCodec.decode(data)
    }

    func save(_ document: IslandDocument) {
        guard let url else { return }
        do {
            try IslandCodec.encode(document).write(to: url, options: .atomic)
        } catch {
            logger.error("Autosave failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// Open and save panels, the pasteboard and error alerts. App layer only.
@MainActor
enum FileActions {
    /// New and Open replace the design and can't be undone, so ask before dropping unsaved work.
    static func confirmDiscardingChanges(in model: StudioModel) -> Bool {
        guard model.hasUnsavedChanges else { return true }
        let alert = NSAlert()
        alert.messageText = "Discard the changes to \"\(model.document.name)\"?"
        alert.informativeText = "This island has changes that aren't saved to a file. They can't be undone after this."
        alert.addButton(withTitle: "Discard")
        alert.addButton(withTitle: "Cancel")
        return alert.runModal() == .alertFirstButtonReturn
    }

    static func newIsland(in model: StudioModel) {
        guard confirmDiscardingChanges(in: model) else { return }
        model.newIsland()
    }

    static func open(into model: StudioModel) {
        guard confirmDiscardingChanges(in: model) else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.island, .json]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        load(url, into: model)
    }

    /// A `.island` double-clicked in Finder (Notch Studio owns the file type).
    static func openFile(_ url: URL, into model: StudioModel) {
        guard url.isFileURL, confirmDiscardingChanges(in: model) else { return }
        load(url, into: model)
    }

    private static func load(_ url: URL, into model: StudioModel) {
        do {
            let document = try IslandCodec.decode(Data(contentsOf: url))
            model.didOpen(document, from: url)
        } catch let error as IslandCodecError {
            alert("Couldn't open \(url.lastPathComponent)", detail: describe(error))
        } catch {
            alert("Couldn't open \(url.lastPathComponent)", detail: "The file couldn't be read.")
        }
    }

    static func save(_ model: StudioModel, choosingLocation: Bool = false) {
        var target = model.fileURL
        if choosingLocation || target == nil {
            let panel = NSSavePanel()
            panel.allowedContentTypes = [.island]
            panel.nameFieldStringValue = model.document.name + ".island"
            guard panel.runModal() == .OK, let url = panel.url else { return }
            target = url
        }
        guard let url = target else { return }
        do {
            try IslandCodec.encode(model.document).write(to: url, options: .atomic)
            model.didSave(to: url)
        } catch {
            alert("Couldn't save \(url.lastPathComponent)", detail: "Your design is still here. Try another folder.")
        }
    }

    static func copyJSON(of model: StudioModel) {
        guard let data = try? IslandCodec.encode(model.document), let json = String(data: data, encoding: .utf8)
        else { return }
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(json, forType: .string)
        model.show(notice: "Copied the island as JSON.")
    }

    private static func describe(_ error: IslandCodecError) -> String {
        switch error {
        case .unsupportedVersion(let version):
            "It was made by a newer Notch Studio (format version \(version)). Update the app to open it."
        case .unreadable(let reason):
            reason
        case .invalid(let issues):
            "It breaks \(issues.count) layout rule\(issues.count == 1 ? "" : "s") (for example tiles overlapping)."
        }
    }

    private static func alert(_ title: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = detail
        alert.runModal()
    }
}
