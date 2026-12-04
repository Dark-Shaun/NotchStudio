import Foundation
import IslandKit
import Observation
import os

private let logger = Logger(subsystem: "com.notchstudio.NotchStudio", category: "publish")

/// Runs the Publish steps: check the design, save it as the island kept in the notch, show it,
/// then make sure it's showing. Everything happens on this Mac; nothing leaves it.
@MainActor
@Observable
final class Publisher {
    private(set) var progress: PublishProgress?
    /// The access this island needs, while the Publish checklist is showing.
    private(set) var setupKinds: [AccessKind]?
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private let model: StudioModel
    @ObservationIgnored private let runtime: IslandRuntime
    @ObservationIgnored private let loginItem: LoginItemController

    /// A short pause between steps so each one is readable; the work itself is instant.
    private static let stepPause: Duration = .milliseconds(350)

    init(model: StudioModel, runtime: IslandRuntime, loginItem: LoginItemController) {
        self.model = model
        self.runtime = runtime
        self.loginItem = loginItem
    }

    /// Publish: first the access checklist, but only when the island's widgets need access that
    /// isn't allowed yet; then the steps. Once everything is allowed, Publish goes straight through.
    func start(isGranted: (AccessKind) -> Bool = { _ in false }) {
        task?.cancel()
        progress = nil
        let needs = AccessNeeds.required(for: model.document)
        guard needs.allSatisfy(isGranted) else {
            setupKinds = needs
            return
        }
        runSteps()
    }

    /// The checklist's Publish button.
    func runSteps() {
        setupKinds = nil
        progress = PublishProgress()
        let document = model.document
        task = Task { [weak self] in await self?.run(document) }
    }

    func close() {
        task?.cancel()
        task = nil
        progress = nil
        setupKinds = nil
    }

    private func run(_ document: IslandDocument) async {
        guard await perform(.check, { PublishCheck.problem(with: document) }) else { return }
        guard await perform(.save, { self.save(document) }) else { return }
        guard
            await perform(
                .send,
                {
                    self.runtime.show()
                    return nil
                }
            )
        else { return }
        _ = await perform(.confirm, { self.confirm(document) })
    }

    private func save(_ document: IslandDocument) -> String? {
        do {
            try runtime.save(document)
            // Saved means "keep this in my notch every day", so come back after a restart too.
            loginItem.turnOnForPublish()
            return nil
        } catch {
            logger.error("Publish save failed: \(error.localizedDescription, privacy: .public)")
            return "Couldn't save the island. Check there's free disk space and try again."
        }
    }

    private func confirm(_ document: IslandDocument) -> String? {
        guard runtime.island == document else { return "The island didn't stick. Try publishing again." }
        return runtime.isShowing ? nil : "It's saved. It will appear in the notch when you stop Preview on my Mac."
    }

    /// Runs one step. `work` returns a failure reason, or `nil` on success.
    private func perform(_ step: PublishStep, _ work: () -> String?) async -> Bool {
        guard !Task.isCancelled else { return false }
        progress?.begin(step)
        try? await Task.sleep(for: Self.stepPause)
        guard !Task.isCancelled else { return false }
        if let reason = work() {
            progress?.fail(step, reason: reason)
            return false
        }
        progress?.complete(step)
        return true
    }
}
