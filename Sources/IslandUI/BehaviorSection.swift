import IslandKit
import SwiftUI

/// "Shows in the notch": the island's trigger and auto-collapse. Pure SwiftUI so it snapshots.
struct BehaviorSection: View {
    let behavior: IslandBehavior
    let choose: (IslandBehavior) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            SectionHeading(text: "Shows in the notch")
            ForEach(IslandTrigger.allCases, id: \.self) { trigger in
                optionRow(trigger.displayName, isOn: behavior.trigger == trigger, isRadio: true) {
                    var copy = behavior
                    copy.trigger = trigger
                    choose(copy)
                }
            }
            optionRow(
                "Collapse after \(IslandBehavior.collapseDelaySeconds) seconds",
                isOn: behavior.collapsesAfterDelay,
                isRadio: false
            ) {
                var copy = behavior
                copy.collapsesAfterDelay.toggle()
                choose(copy)
            }
            .padding(.top, 4)
            Text("Hovering the notch always opens the Large design.")
                .font(.system(size: 11))
                .foregroundStyle(StudioPalette.quiet)
        }
    }

    private func optionRow(_ title: String, isOn: Bool, isRadio: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Image(systemName: symbol(isOn: isOn, isRadio: isRadio))
                    .foregroundStyle(isOn ? StudioPalette.accent : StudioPalette.quiet)
                Text(title).foregroundStyle(StudioPalette.text)
                Spacer()
            }
            .frame(minHeight: 26)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isOn ? .isSelected : [])
    }

    private func symbol(isOn: Bool, isRadio: Bool) -> String {
        switch (isRadio, isOn) {
        case (true, true): "largecircle.fill.circle"
        case (true, false): "circle"
        case (false, true): "checkmark.square.fill"
        case (false, false): "square"
        }
    }
}
