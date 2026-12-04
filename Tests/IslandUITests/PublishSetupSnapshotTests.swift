import IslandKit
import IslandUI
import SwiftUI
import Testing

@MainActor
@Suite("Publish checklist snapshots")
struct PublishSetupSnapshotTests {
    private static let size = CGSize(width: 500, height: 470)

    private func render(_ items: [AccessItem], named name: String) {
        let view = PublishSetupSheet(
            islandName: "Writer",
            items: items,
            onRequest: { _ in },
            onOpenSettings: { _ in },
            onPublish: {},
            onCancel: {}
        )
        .frame(width: Self.size.width, height: Self.size.height)
        .background(Color.gray.opacity(0.3))
        Snapshot.assertMatches(view, size: Self.size, named: name)
    }

    @Test("Nothing set up yet")
    func notSetUp() {
        render(
            [
                AccessItem(kind: .calendar, status: .needed), AccessItem(kind: .wordDocument, status: .needed),
                AccessItem(
                    kind: .musicControl,
                    status: .waiting(hint: "Open Music or Spotify first, then click Allow.")
                ),
            ],
            named: "publish-setup-needed"
        )
    }

    @Test("All allowed, one turned off")
    func mixed() {
        render(
            [
                AccessItem(kind: .calendar, status: .denied),
                AccessItem(kind: .wordDocument, status: .granted(detail: "Counting: Draft.md \u{00B7} goal 1,000")),
                AccessItem(kind: .musicControl, status: .granted(detail: "Allowed for Music")),
            ],
            named: "publish-setup-mixed"
        )
    }
}
