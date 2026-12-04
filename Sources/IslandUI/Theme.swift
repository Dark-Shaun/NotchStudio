public import IslandKit
public import SwiftUI

extension Color {
    /// Draws a format color.
    public init(_ hex: HexColor) {
        self.init(
            .sRGB,
            red: Double(hex.red) / 255,
            green: Double(hex.green) / 255,
            blue: Double(hex.blue) / 255,
            opacity: 1
        )
    }
}

extension HexColor {
    /// The nearest format color to a SwiftUI color (used by the custom color picker).
    @MainActor
    public init(_ color: Color) {
        let resolved = color.resolve(in: EnvironmentValues())
        func byte(_ channel: Float) -> UInt8 { UInt8((min(max(channel, 0), 1) * 255).rounded()) }
        self.init(red: byte(resolved.red), green: byte(resolved.green), blue: byte(resolved.blue))
    }
}

/// Colors inside the island (from the mockup).
enum IslandInk {
    static let primary = Color(HexColor(red: 0xF1, green: 0xEF, blue: 0xE8))
    static let secondary = Color(HexColor(red: 0xB4, green: 0xB2, blue: 0xA9))
    static let track = Color.white.opacity(0.14)
    static let notchGuide = Color.white.opacity(0.22)
}

/// Editor chrome colors (from the mockup).
public enum StudioPalette {
    public static let window = Color(HexColor(red: 0xF4, green: 0xF3, blue: 0xEF))
    public static let panel = Color.white
    public static let border = Color(HexColor(red: 0xDD, green: 0xDB, blue: 0xD3))
    public static let control = Color(HexColor(red: 0xCF, green: 0xCD, blue: 0xC4))
    public static let segment = Color(HexColor(red: 0xE9, green: 0xE7, blue: 0xDF))
    public static let item = Color(HexColor(red: 0xFA, green: 0xF9, blue: 0xF5))
    public static let text = Color(HexColor(red: 0x1B, green: 0x1B, blue: 0x19))
    public static let label = Color(HexColor(red: 0x5A, green: 0x59, blue: 0x55))
    public static let quiet = Color(HexColor(red: 0x6B, green: 0x69, blue: 0x63))
    public static let stage = Color(HexColor(red: 0x3A, green: 0x3A, blue: 0x37))
    public static let menuBar = Color(HexColor(red: 0x2C, green: 0x2C, blue: 0x2A))
    public static let menuBarText = Color(HexColor(red: 0xD3, green: 0xD1, blue: 0xC7))
    public static let accent = Color(HexColor(red: 0x0F, green: 0x7B, blue: 0x63))
}

/// Editor sizes in points.
public enum EditorMetrics {
    public static let leftPanelWidth: CGFloat = 264
    public static let rightPanelWidth: CGFloat = 300
    public static let topBarHeight: CGFloat = 56
    public static let stageHeight: CGFloat = 380
    public static let menuBarHeight: CGFloat = 30
    public static let controlRadius: CGFloat = 10
    public static let rowHeight: CGFloat = 44
    public static let handleSize: CGFloat = 12
    public static let handleHitSize: CGFloat = 22
    public static let selectionWidth: CGFloat = 2
    public static let windowSize = CGSize(width: 1360, height: 860)
    public static let minimumWindowSize = CGSize(width: 1180, height: 760)
}
