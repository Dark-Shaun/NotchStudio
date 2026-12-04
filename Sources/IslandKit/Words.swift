import Foundation

/// Counts words in plain text: runs of letters or digits (with apostrophes inside), so
/// punctuation and markdown marks (#, -, *) aren't counted.
public enum WordCounter {
    public static func count(_ text: String) -> Int {
        var count = 0
        var inWord = false
        for scalar in text.unicodeScalars {
            let isWordCharacter =
                CharacterSet.alphanumerics.contains(scalar) || (inWord && (scalar == "'" || scalar == "\u{2019}"))
            if isWordCharacter, !inWord { count += 1 }
            inWord = isWordCharacter
        }
        return count
    }
}

/// Words written today: the first count seen each day is the starting point, and later counts
/// that day show how far past it the document has grown (never below zero).
public struct DailyWords: Equatable, Sendable, Codable {
    /// `yyyy-MM-dd` in the user's time zone.
    public var day: String
    public var startCount: Int
    public var written: Int

    public init(day: String, startCount: Int, written: Int) {
        self.day = day
        self.startCount = startCount
        self.written = written
    }

    public static func update(count: Int, on day: String, previous: DailyWords?) -> DailyWords {
        guard let previous, previous.day == day else {
            return DailyWords(day: day, startCount: count, written: 0)
        }
        return DailyWords(day: day, startCount: previous.startCount, written: max(0, count - previous.startCount))
    }
}
