import IslandKit
import SwiftUI

/// Word goal: words written today against the daily goal (the sample in the editor).
struct WordGoalWidget: View {
    let accent: Color
    let density: WidgetDensity
    let words: WordsDisplay

    private var values: (written: Int, goal: Int)? {
        switch words {
        case .sample: (WidgetSample.wordsWritten, WidgetSample.wordGoal)
        case .needsSetup: nil
        case .progress(let written, let goal): (written, goal)
        }
    }

    var body: some View {
        if let values {
            let progress = values.goal > 0 ? min(1, Double(values.written) / Double(values.goal)) : 0
            if density == .tiny {
                TinyRow(
                    symbol: WidgetKind.wordGoal.symbolName,
                    accent: accent,
                    text: WidgetSample.grouped(values.written)
                )
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image(
                            systemName: values.written >= values.goal
                                ? "checkmark.circle.fill" : WidgetKind.wordGoal.symbolName
                        )
                        .font(.system(size: 11)).foregroundStyle(accent)
                        Text("\(WidgetSample.grouped(values.written)) / \(WidgetSample.grouped(values.goal)) words")
                            .font(.system(size: 13, weight: .medium)).monospacedDigit()
                    }
                    ProgressBar(progress: progress, accent: accent)
                }
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Word goal")
                .accessibilityValue("\(values.written) of \(values.goal) words today")
            }
        } else {
            InfoMessage(
                symbol: WidgetKind.wordGoal.symbolName,
                accent: accent,
                density: density,
                title: "Set up word goal",
                detail: "Menu bar \u{2192} Word Goal",
                short: "Set up"
            )
        }
    }
}

/// Next meeting: the next event today from the Calendar app (the sample in the editor).
struct NextMeetingWidget: View {
    let accent: Color
    let density: WidgetDensity
    let meeting: MeetingDisplay

    var body: some View {
        switch meeting {
        case .sample:
            details(
                title: WidgetSample.meetingTitle,
                when: WidgetSample.meetingStartsIn,
                short: WidgetSample.meetingShortStart
            )
        case .meeting(let title, let when, let short):
            details(title: title, when: when, short: short)
        case .needsAccess:
            InfoMessage(
                symbol: WidgetKind.nextMeeting.symbolName,
                accent: accent,
                density: density,
                title: "Allow calendar access",
                detail: "System Settings \u{2192} Privacy \u{2192} Calendars",
                short: "No access"
            )
        case .noneToday:
            InfoMessage(
                symbol: WidgetKind.nextMeeting.symbolName,
                accent: accent,
                density: density,
                title: "No more meetings today",
                detail: "",
                short: "Free"
            )
        }
    }

    @ViewBuilder
    private func details(title: String, when: String, short: String) -> some View {
        if density == .tiny {
            ViewThatFits(in: .horizontal) {
                TinyRow(symbol: WidgetKind.nextMeeting.symbolName, accent: accent, text: "\(short) \(title)")
                    .fixedSize()
                TinyRow(symbol: WidgetKind.nextMeeting.symbolName, accent: accent, text: short)
            }
        } else {
            HStack(spacing: 10) {
                Image(systemName: WidgetKind.nextMeeting.symbolName).font(.system(size: 14)).foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Next meeting, \(when)").font(.system(size: 11)).foregroundStyle(IslandInk.secondary)
                    Text(title).font(.system(size: 13, weight: .medium))
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}

/// A short status in place of data ("No more meetings today", "Set up word goal").
private struct InfoMessage: View {
    let symbol: String
    let accent: Color
    let density: WidgetDensity
    let title: String
    let detail: String
    let short: String

    var body: some View {
        if density == .tiny {
            TinyRow(symbol: symbol, accent: accent, text: short)
        } else {
            HStack(spacing: 10) {
                Image(systemName: symbol).font(.system(size: 14)).foregroundStyle(accent)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title).font(.system(size: 13, weight: .medium))
                    if !detail.isEmpty {
                        Text(detail).font(.system(size: 11)).foregroundStyle(IslandInk.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
        }
    }
}
