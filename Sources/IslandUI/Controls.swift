import IslandKit
import SwiftUI

/// The mockup's bordered button. Pure SwiftUI so it snapshots.
struct StudioButtonStyle: ButtonStyle {
    var isPrimary = false

    func makeBody(configuration: Configuration) -> some View {
        StyledLabel(configuration: configuration, isPrimary: isPrimary)
    }

    private struct StyledLabel: View {
        let configuration: Configuration
        let isPrimary: Bool
        @Environment(\.isEnabled) private var isEnabled

        var body: some View {
            configuration.label
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(isPrimary ? Color.white : StudioPalette.text)
                .padding(.horizontal, 14)
                .frame(minHeight: 34)
                .background(
                    isPrimary ? StudioPalette.accent : StudioPalette.panel,
                    in: RoundedRectangle(cornerRadius: EditorMetrics.controlRadius)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: EditorMetrics.controlRadius)
                        .stroke(isPrimary ? StudioPalette.accent : StudioPalette.control)
                )
                .opacity(isEnabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
                .contentShape(Rectangle())
        }
    }
}

/// Small uppercase section heading.
struct SectionHeading: View {
    let text: String

    var body: some View {
        Text(text.uppercased())
            .font(.system(size: 11, weight: .semibold))
            .kerning(0.6)
            .foregroundStyle(StudioPalette.label)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

/// A row of color swatches; the chosen one gets a ring.
struct SwatchRow: View {
    let colors: [HexColor]
    let selected: HexColor
    let label: String
    let choose: (HexColor) -> Void

    var body: some View {
        HStack(spacing: 6) {
            ForEach(colors, id: \.self) { color in
                Button {
                    choose(color)
                } label: {
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(color))
                        .frame(width: 26, height: 26)
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(StudioPalette.control))
                        .padding(2)
                        .overlay(
                            RoundedRectangle(cornerRadius: 9)
                                .stroke(StudioPalette.accent, lineWidth: color == selected ? 2 : 0)
                        )
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(label) \(color.hex)")
            }
        }
    }
}

/// A labelled number with minus and plus buttons (no AppKit stepper, so it snapshots).
struct NumberRow: View {
    let label: String
    let value: Int
    let step: Int
    let change: (Int) -> Void

    var body: some View {
        HStack {
            Text(label).foregroundStyle(StudioPalette.label)
            Spacer()
            stepButton("minus", delta: -step)
            Text("\(value)")
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .frame(width: 44)
            stepButton("plus", delta: step)
        }
        .frame(minHeight: 36)
    }

    private func stepButton(_ symbol: String, delta: Int) -> some View {
        Button {
            change(value + delta)
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 11, weight: .semibold))
                .frame(width: 26, height: 26)
                .background(StudioPalette.item, in: RoundedRectangle(cornerRadius: 7))
                .overlay(RoundedRectangle(cornerRadius: 7).stroke(StudioPalette.control))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(delta < 0 ? "Decrease" : "Increase") \(label)")
    }
}

/// Thin divider in the panel color scheme.
struct PanelDivider: View {
    var body: some View {
        Rectangle().fill(StudioPalette.border).frame(height: 1)
    }
}
