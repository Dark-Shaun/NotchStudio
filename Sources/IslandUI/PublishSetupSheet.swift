public import IslandKit
public import SwiftUI

/// Where one access stands, for the Publish checklist.
public enum AccessStatus: Equatable, Sendable {
    /// Done; `detail` says what (e.g. "Counting: Draft.md").
    case granted(detail: String)
    case needed
    /// Turned off; only System Settings can turn it back on.
    case denied
    /// Can't ask yet; `hint` says what to do first (e.g. "Open Music or Spotify first").
    case waiting(hint: String)
}

public struct AccessItem: Equatable, Sendable, Identifiable {
    public let kind: AccessKind
    public let status: AccessStatus
    public var id: AccessKind { kind }

    public init(kind: AccessKind, status: AccessStatus) {
        self.kind = kind
        self.status = status
    }
}

/// The checklist shown when Publish starts: only the access this island's widgets need, each
/// with one clear button. Publishing is allowed either way; missing access shows a note in the
/// tile. Pure SwiftUI so every state snapshots.
public struct PublishSetupSheet: View {
    let islandName: String
    let items: [AccessItem]
    let onRequest: (AccessKind) -> Void
    let onOpenSettings: (AccessKind) -> Void
    let onPublish: () -> Void
    let onCancel: () -> Void

    public init(
        islandName: String,
        items: [AccessItem],
        onRequest: @escaping (AccessKind) -> Void,
        onOpenSettings: @escaping (AccessKind) -> Void,
        onPublish: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.islandName = islandName
        self.items = items
        self.onRequest = onRequest
        self.onOpenSettings = onOpenSettings
        self.onPublish = onPublish
        self.onCancel = onCancel
    }

    private var allGranted: Bool {
        items.allSatisfy { if case .granted = $0.status { true } else { false } }
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Publish \u{201C}\(islandName)\u{201D}").font(.system(size: 17, weight: .semibold))
            Text("Your island uses widgets that need your OK to show real information.")
                .font(.system(size: 12)).foregroundStyle(StudioPalette.label)
            ForEach(items) { item in
                AccessRow(item: item, onRequest: onRequest, onOpenSettings: onOpenSettings)
            }
            if !allGranted {
                Text("You can publish now. Anything not allowed yet shows a short note in its tile.")
                    .font(.system(size: 11)).foregroundStyle(StudioPalette.quiet)
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack {
                Spacer()
                Button("Cancel", action: onCancel).buttonStyle(StudioButtonStyle())
                Button("Publish", action: onPublish).buttonStyle(StudioButtonStyle(isPrimary: true))
            }
        }
        .padding(24)
        .frame(width: 460)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(StudioPalette.border))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
        .foregroundStyle(StudioPalette.text)
        .environment(\.colorScheme, .light)
    }
}

private struct AccessRow: View {
    let item: AccessItem
    let onRequest: (AccessKind) -> Void
    let onOpenSettings: (AccessKind) -> Void

    private static let warning = Color(HexColor(red: 0xB2, green: 0x5E, blue: 0x09))

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            badge.frame(width: 26, height: 26)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.kind.title).font(.system(size: 13, weight: .semibold))
                Text(item.kind.reason).font(.system(size: 11)).foregroundStyle(StudioPalette.label)
                    .fixedSize(horizontal: false, vertical: true)
                statusLine
            }
            Spacer(minLength: 8)
            button
        }
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private var badge: some View {
        switch item.status {
        case .granted:
            Circle().fill(StudioPalette.accent)
                .overlay(Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white))
                .accessibilityLabel("Allowed")
        case .needed, .waiting:
            Circle().stroke(StudioPalette.control)
                .overlay(Image(systemName: "ellipsis").font(.system(size: 11)).foregroundStyle(StudioPalette.quiet))
                .accessibilityLabel("Not set up yet")
        case .denied:
            Circle().fill(Self.warning)
                .overlay(
                    Image(systemName: "exclamationmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                )
                .accessibilityLabel("Turned off")
        }
    }

    @ViewBuilder
    private var statusLine: some View {
        switch item.status {
        case .granted(let detail):
            Text(detail).font(.system(size: 11, weight: .medium)).foregroundStyle(StudioPalette.accent)
        case .needed:
            EmptyView()
        case .denied:
            Text("Turned off in System Settings.").font(.system(size: 11, weight: .medium)).foregroundStyle(
                Self.warning
            )
        case .waiting(let hint):
            Text(hint).font(.system(size: 11, weight: .medium)).foregroundStyle(StudioPalette.quiet)
        }
    }

    @ViewBuilder
    private var button: some View {
        switch item.status {
        case .granted:
            if item.kind == .wordDocument {
                Button("Change\u{2026}") { onRequest(item.kind) }.buttonStyle(StudioButtonStyle())
            }
        case .needed:
            Button(item.kind == .wordDocument ? "Choose\u{2026}" : "Allow") { onRequest(item.kind) }
                .buttonStyle(StudioButtonStyle(isPrimary: true))
        case .denied:
            Button("Open Settings") { onOpenSettings(item.kind) }.buttonStyle(StudioButtonStyle())
        case .waiting:
            Button("Open Music") { onRequest(item.kind) }.buttonStyle(StudioButtonStyle())
        }
    }
}
