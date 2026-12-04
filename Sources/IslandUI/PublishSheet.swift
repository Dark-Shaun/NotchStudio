public import IslandKit
public import SwiftUI

/// The Publish window: a list of steps that tick off, then a result. Pure SwiftUI (no AppKit
/// progress controls), so every state snapshots.
public struct PublishSheet: View {
    let islandName: String
    let progress: PublishProgress
    let onClose: () -> Void
    let onRetry: () -> Void

    public init(
        islandName: String,
        progress: PublishProgress,
        onClose: @escaping () -> Void,
        onRetry: @escaping () -> Void
    ) {
        self.islandName = islandName
        self.progress = progress
        self.onClose = onClose
        self.onRetry = onRetry
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Publish \u{201C}\(islandName)\u{201D}").font(.system(size: 17, weight: .semibold))
            VStack(alignment: .leading, spacing: 12) {
                ForEach(Array(progress.steps.enumerated()), id: \.offset) { index, entry in
                    StepRow(number: index + 1, entry: entry)
                }
            }
            result
            HStack {
                Spacer()
                if progress.failure != nil {
                    Button("Try again", action: onRetry).buttonStyle(StudioButtonStyle())
                }
                Button(progress.isFinished ? "Done" : "Cancel", action: onClose)
                    .buttonStyle(StudioButtonStyle(isPrimary: progress.isFinished))
            }
        }
        .padding(24)
        .frame(width: 420)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(StudioPalette.border))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
        .foregroundStyle(StudioPalette.text)
        .environment(\.colorScheme, .light)
    }

    @ViewBuilder
    private var result: some View {
        if let failure = progress.failure {
            Label(failure, systemImage: "exclamationmark.triangle.fill")
                .font(.system(size: 12))
                .foregroundStyle(Color(HexColor(red: 0xA3, green: 0x2D, blue: 0x2D)))
                .fixedSize(horizontal: false, vertical: true)
        } else if progress.didSucceed {
            Label("It's in your notch now. Publish again any time to update it.", systemImage: "checkmark.seal.fill")
                .font(.system(size: 12))
                .foregroundStyle(StudioPalette.accent)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct StepRow: View {
    let number: Int
    let entry: PublishProgress.Entry

    var body: some View {
        HStack(spacing: 12) {
            badge.frame(width: 26, height: 26)
            Text(entry.step.title)
                .font(.system(size: 13, weight: entry.status == .working ? .semibold : .regular))
                .foregroundStyle(entry.status == .waiting ? StudioPalette.quiet : StudioPalette.text)
            Spacer()
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(statusText)
    }

    @ViewBuilder
    private var badge: some View {
        switch entry.status {
        case .waiting:
            Circle().stroke(StudioPalette.control).overlay(
                Text("\(number)").font(.system(size: 12)).foregroundStyle(StudioPalette.quiet)
            )
        case .working:
            Circle().stroke(StudioPalette.accent, lineWidth: 2).overlay(
                Text("\(number)").font(.system(size: 12, weight: .semibold)).foregroundStyle(StudioPalette.accent)
            )
        case .done:
            Circle().fill(StudioPalette.accent).overlay(
                Image(systemName: "checkmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
            )
        case .failed:
            Circle().fill(Color(HexColor(red: 0xA3, green: 0x2D, blue: 0x2D))).overlay(
                Image(systemName: "xmark").font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
            )
        }
    }

    private var statusText: String {
        switch entry.status {
        case .waiting: "Waiting"
        case .working: "In progress"
        case .done: "Done"
        case .failed(let reason): "Failed: \(reason)"
        }
    }
}
