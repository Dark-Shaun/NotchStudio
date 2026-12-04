import Foundation

/// The steps of publishing an island to the notch, in order.
public enum PublishStep: CaseIterable, Sendable, Equatable {
    case check
    case save
    case send
    case confirm

    /// What the progress window says while this step runs.
    public var title: String {
        switch self {
        case .check: "Checking your design"
        case .save: "Saving the island"
        case .send: "Putting it in your notch"
        case .confirm: "Making sure it shows"
        }
    }
}

/// Where one step stands.
public enum PublishStepStatus: Sendable, Equatable {
    case waiting
    case working
    case done
    case failed(String)
}

/// The progress shown in the Publish window. Pure, so the window is a function of it.
public struct PublishProgress: Sendable, Equatable {
    public struct Entry: Sendable, Equatable {
        public let step: PublishStep
        public var status: PublishStepStatus
    }

    public private(set) var steps: [Entry] = PublishStep.allCases.map { Entry(step: $0, status: .waiting) }

    public init() {}

    public func status(of step: PublishStep) -> PublishStepStatus {
        steps.first { $0.step == step }?.status ?? .waiting
    }

    /// True once every step is done or any step failed.
    public var isFinished: Bool { didSucceed || failure != nil }
    public var didSucceed: Bool { steps.allSatisfy { $0.status == .done } }

    /// The failed step's reason, if any.
    public var failure: String? {
        for entry in steps {
            if case .failed(let reason) = entry.status { return reason }
        }
        return nil
    }

    public mutating func begin(_ step: PublishStep) { set(step, .working) }
    public mutating func complete(_ step: PublishStep) { set(step, .done) }
    public mutating func fail(_ step: PublishStep, reason: String) { set(step, .failed(reason)) }

    private mutating func set(_ step: PublishStep, _ status: PublishStepStatus) {
        guard let index = steps.firstIndex(where: { $0.step == step }) else { return }
        steps[index].status = status
    }
}

/// Pure checks for publishing.
public enum PublishCheck {
    /// A plain-words reason the island can't be published, or `nil` when it can.
    /// The notch shows only the Wings and Large designs, so one of them must exist.
    public static func problem(with document: IslandDocument) -> String? {
        let issues = IslandValidator.issues(in: document)
        if !issues.isEmpty { return "The design breaks \(issues.count) layout rule(s). Fix them and try again." }
        let hasWings = !document.layout(for: .wings).tiles.isEmpty
        let hasLarge = !document.layout(for: .large).tiles.isEmpty
        guard hasWings || hasLarge else {
            return "Add tiles to the Wings or Large size first. Those are what show in the notch."
        }
        return nil
    }

    /// A safe file name for the published copy: only the name, never a path or hidden file.
    public static func fileName(for islandName: String) -> String {
        let unsafe: Set<Character> = ["/", ":", "\\"]
        let parts = islandName.split { unsafe.contains($0) }
            .map { $0.trimmingCharacters(in: CharacterSet(charactersIn: ". ")) }
            .filter { !$0.isEmpty }
        let base = parts.joined(separator: "-")
        return (base.isEmpty ? "Island" : String(base.prefix(80))) + ".island"
    }
}
