/// Fixed sample values the editor draws widgets with. Static on purpose: nothing ticks, so an
/// idle editor uses no CPU. In the notch, the Focus timer shows the real built-in timer.
public enum WidgetSample {
    public static let timerRemaining = "18:20"
    /// Share of the session done, 0...1.
    public static let timerProgress = 0.6
    public static let timerLabel = "Focus"

    public static let wordsWritten = 1_240
    public static let wordGoal = 2_000
    public static var wordProgress: Double { Double(wordsWritten) / Double(wordGoal) }
    /// `1,240 / 2,000 words`, formatted without locale so snapshots are stable.
    public static var wordGoalText: String { "\(grouped(wordsWritten)) / \(grouped(wordGoal)) words" }
    /// `1,240` alone, for tiny tiles.
    public static var wordsWrittenText: String { grouped(wordsWritten) }

    public static let trackTitle = "Lo-fi Beats"
    public static let trackArtist = "Study Radio"

    public static let meetingTitle = "Editor call"
    public static let meetingStartsIn = "in 12 min"
    public static let meetingShortStart = "12m"

    /// `1,240`: digits grouped in threes without locale, so snapshots stay stable.
    public static func grouped(_ value: Int) -> String {
        let digits = Array(String(value))
        var result = ""
        for (index, digit) in digits.enumerated() {
            if index > 0, (digits.count - index) % 3 == 0 { result.append(",") }
            result.append(digit)
        }
        return result
    }
}
