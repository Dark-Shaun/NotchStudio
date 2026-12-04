import IslandKit
import IslandUI
import SwiftUI
import Testing

@MainActor
@Suite("Publish window snapshots")
struct PublishSnapshotTests {
    private static let size = CGSize(width: 460, height: 380)

    private func render(_ progress: PublishProgress, named name: String) {
        let view = PublishSheet(islandName: "Writer", progress: progress, onClose: {}, onRetry: {})
            .frame(width: Self.size.width, height: Self.size.height)
            .background(Color.gray.opacity(0.3))
        Snapshot.assertMatches(view, size: Self.size, named: name)
    }

    @Test("Working on the third step")
    func working() {
        var progress = PublishProgress()
        progress.complete(.check)
        progress.complete(.save)
        progress.begin(.send)
        render(progress, named: "publish-working")
    }

    @Test("Every step done")
    func success() {
        var progress = PublishProgress()
        PublishStep.allCases.forEach { progress.complete($0) }
        render(progress, named: "publish-success")
    }

    @Test("A step failed with a plain reason")
    func failure() {
        var progress = PublishProgress()
        progress.complete(.check)
        progress.fail(.save, reason: "Couldn't save the island. Check there's free disk space and try again.")
        render(progress, named: "publish-failed")
    }
}
