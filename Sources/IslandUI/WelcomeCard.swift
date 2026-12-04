import IslandKit
import SwiftUI

/// Shown on first launch: the four things to do, in order. Pure SwiftUI so it snapshots.
struct WelcomeCard: View {
    let onDismiss: () -> Void

    private static let steps: [(symbol: String, title: String, detail: String)] = [
        (
            "square.grid.2x2", "Design",
            "Start from a template, or click a widget on the left to add it. Drag tiles to move them; drag a corner to resize."
        ),
        (
            "rectangle.3.group", "Check every size",
            "Switch between Compact, Medium, Large and Wings above the island, or let Make other sizes build them from Large."
        ),
        (
            "eye", "Preview on my Mac",
            "See it in your real notch before you commit. Hover over the notch to open the big view."
        ),
        (
            "paperplane", "Publish",
            "Your island stays in the notch, even after a restart. Notch Studio asks only for the access your widgets need."
        ),
    ]

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 12) {
                IslandShape(bottomRadius: 9).fill(Color.black).frame(width: 36, height: 22)
                Text("Welcome to Notch Studio").font(.system(size: 19, weight: .semibold))
            }
            Text("Design what grows out of your MacBook notch, then use it every day.")
                .foregroundStyle(StudioPalette.label)
            Label("Everything stays on your Mac: no account, no internet.", systemImage: "lock")
                .font(.system(size: 12))
                .foregroundStyle(StudioPalette.label)
            ForEach(Array(Self.steps.enumerated()), id: \.offset) { index, step in
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle().fill(StudioPalette.accent.opacity(0.12))
                        Image(systemName: step.symbol).foregroundStyle(StudioPalette.accent)
                    }
                    .frame(width: 34, height: 34)
                    .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(index + 1). \(step.title)").font(.system(size: 14, weight: .semibold))
                        Text(step.detail)
                            .font(.system(size: 12))
                            .foregroundStyle(StudioPalette.label)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            HStack {
                Text("Reopen any time from Help → Show Welcome.")
                    .font(.system(size: 11))
                    .foregroundStyle(StudioPalette.quiet)
                Spacer()
                Button("Get started", action: onDismiss)
                    .buttonStyle(StudioButtonStyle(isPrimary: true))
                    .keyboardShortcut(.defaultAction)
            }
        }
        .padding(26)
        .frame(width: 460)
        .background(StudioPalette.panel, in: RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(StudioPalette.border))
        .shadow(color: .black.opacity(0.18), radius: 24, y: 8)
        .foregroundStyle(StudioPalette.text)
    }
}
