import AppKit
import Foundation
import IslandKit
import Observation
import UniformTypeIdentifiers
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "words")

/// Counts the words in the document the user picked and tracks words written today against the
/// daily goal. No polling: the file is re-counted when the system says it changed. Access to the
/// file survives restarts through a security-scoped bookmark; the text is never logged or sent.
@MainActor
@Observable
final class WordGoalMonitor {
    private(set) var documentName: String?
    private(set) var goal: Int
    private(set) var today: DailyWords?

    @ObservationIgnored private var documentURL: URL?
    @ObservationIgnored private var watcher: (any DispatchSourceFileSystemObject)?
    @ObservationIgnored private let defaults = UserDefaults.standard

    private enum Key {
        static let bookmark = "wordGoal.bookmark"
        static let goal = "wordGoal.goal"
        static let today = "wordGoal.today"
    }

    static let defaultGoal = 1_000
    /// Bigger files are skipped: real manuscripts are far smaller, and it keeps memory bounded.
    private static let maxFileBytes = 20_000_000
    private static let types: [UTType] = [
        .plainText, .rtf, .init(filenameExtension: "md"), .init(filenameExtension: "docx"),
    ]
    .compactMap { $0 }

    init() {
        let storedGoal = defaults.integer(forKey: Key.goal)
        goal = storedGoal > 0 ? storedGoal : Self.defaultGoal
        if let data = defaults.data(forKey: Key.today) {
            today = try? JSONDecoder().decode(DailyWords.self, from: data)
        }
        restoreDocument()
    }

    var display: WordsDisplay {
        guard documentURL != nil else { return .needsSetup }
        let written = today?.day == Self.dayString() ? (today?.written ?? 0) : 0
        return .progress(written: written, goal: goal)
    }

    func chooseDocument() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = Self.types
        panel.message = "Choose the document you're writing. Notch Studio counts its words; it never changes it."
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let bookmark = try url.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            defaults.set(bookmark, forKey: Key.bookmark)
            defaults.removeObject(forKey: Key.today)
            today = nil
            open(url)
        } catch {
            logger.error("Couldn't remember the document")
        }
    }

    func setGoal(_ newGoal: Int) {
        goal = min(max(newGoal, 1), 1_000_000)
        defaults.set(goal, forKey: Key.goal)
    }

    private func restoreDocument() {
        guard let data = defaults.data(forKey: Key.bookmark) else { return }
        var isStale = false
        guard
            let url = try? URL(resolvingBookmarkData: data, options: .withSecurityScope, bookmarkDataIsStale: &isStale)
        else { return }
        open(url)
    }

    private func open(_ url: URL) {
        documentURL?.stopAccessingSecurityScopedResource()
        guard url.startAccessingSecurityScopedResource() else { return }
        documentURL = url
        documentName = url.lastPathComponent
        recount()
        watch(url)
    }

    private func recount() {
        guard let url = documentURL, let count = Self.countWords(at: url) else { return }
        today = DailyWords.update(count: count, on: Self.dayString(), previous: today)
        if let data = try? JSONEncoder().encode(today) { defaults.set(data, forKey: Key.today) }
    }

    /// Editors often save by replacing the file, so a rename or delete re-opens the watch.
    private func watch(_ url: URL) {
        watcher?.cancel()
        let descriptor = Darwin.open(url.path, O_EVTONLY)
        guard descriptor >= 0 else { return }
        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: descriptor,
            eventMask: [.write, .rename, .delete, .extend],
            queue: .main
        )
        source.setEventHandler { [weak self] in
            MainActor.assumeIsolated {
                guard let self else { return }
                let replaced = !(self.watcher?.data.intersection([.rename, .delete]).isEmpty ?? true)
                self.recount()
                if replaced, let url = self.documentURL { self.watch(url) }
            }
        }
        source.setCancelHandler { close(descriptor) }
        watcher = source
        source.resume()
    }

    private static func countWords(at url: URL) -> Int? {
        let size = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? Int.max
        guard size <= maxFileBytes else { return nil }
        let ext = url.pathExtension.lowercased()
        if ext == "rtf" || ext == "docx" {
            return (try? NSAttributedString(url: url, options: [:], documentAttributes: nil)).map {
                WordCounter.count($0.string)
            }
        }
        return (try? String(contentsOf: url, encoding: .utf8)).map(WordCounter.count)
    }

    private static func dayString(_ date: Date = Date()) -> String {
        let components = Calendar.current.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", components.year ?? 0, components.month ?? 0, components.day ?? 0)
    }
}
