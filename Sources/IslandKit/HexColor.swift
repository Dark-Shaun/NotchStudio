/// An opaque sRGB color stored as `#RRGGBB`, the only color form the island format allows.
///
/// Kept free of SwiftUI so the format, validation and tests stay pure.
public struct HexColor: Hashable, Sendable {
    public let red: UInt8
    public let green: UInt8
    public let blue: UInt8

    public init(red: UInt8, green: UInt8, blue: UInt8) {
        self.red = red
        self.green = green
        self.blue = blue
    }

    /// Parses `#RRGGBB` (either case). Returns `nil` for anything else.
    public init?(hex: String) {
        let digits = Array(hex.utf8)
        guard digits.count == 7, digits[0] == UInt8(ascii: "#") else { return nil }
        var channels: [UInt8] = []
        for index in stride(from: 1, to: 7, by: 2) {
            guard let high = Self.nibble(digits[index]), let low = Self.nibble(digits[index + 1]) else { return nil }
            channels.append(high << 4 | low)
        }
        self.init(red: channels[0], green: channels[1], blue: channels[2])
    }

    /// The canonical uppercase `#RRGGBB` form written to files.
    public var hex: String {
        "#"
            + [red, green, blue].map { byte in
                let text = String(byte, radix: 16, uppercase: true)
                return byte < 16 ? "0" + text : text
            }.joined()
    }

    private static func nibble(_ ascii: UInt8) -> UInt8? {
        switch ascii {
        case UInt8(ascii: "0")...UInt8(ascii: "9"): ascii - UInt8(ascii: "0")
        case UInt8(ascii: "a")...UInt8(ascii: "f"): ascii - UInt8(ascii: "a") + 10
        case UInt8(ascii: "A")...UInt8(ascii: "F"): ascii - UInt8(ascii: "A") + 10
        default: nil
        }
    }
}

extension HexColor: Codable {
    public init(from decoder: any Decoder) throws {
        let container = try decoder.singleValueContainer()
        let text = try container.decode(String.self)
        guard let color = HexColor(hex: text) else {
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Expected #RRGGBB, got \(text)")
        }
        self = color
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(hex)
    }
}

extension HexColor {
    /// Dark graphite tile background from the mockup.
    public static let tileDefault = HexColor(red: 0x2C, green: 0x2C, blue: 0x2A)
    /// Mint accent from the mockup's timer ring.
    public static let accentDefault = HexColor(red: 0x5D, green: 0xCA, blue: 0xA5)

    /// Tile fills offered in the properties panel (from the mockup), darkest first.
    public static let fillPalette: [HexColor] = [
        .tileDefault,
        HexColor(red: 0x0F, green: 0x7B, blue: 0x63),
        HexColor(red: 0x53, green: 0x4A, blue: 0xB7),
        HexColor(red: 0x85, green: 0x4F, blue: 0x0B),
        HexColor(red: 0x1E, green: 0x3A, blue: 0x5F),
        HexColor(red: 0x00, green: 0x00, blue: 0x00),
    ]

    /// Accents offered in the properties panel: bright enough to read on every fill.
    public static let accentPalette: [HexColor] = [
        .accentDefault,
        HexColor(red: 0xB5, green: 0xD4, blue: 0xF4),
        HexColor(red: 0xAF, green: 0xA9, blue: 0xEC),
        HexColor(red: 0xEF, green: 0x9F, blue: 0x27),
        HexColor(red: 0xF0, green: 0x99, blue: 0x7B),
        HexColor(red: 0xF1, green: 0xEF, blue: 0xE8),
    ]
}
