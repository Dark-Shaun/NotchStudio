import Foundation
import IslandKit
import Testing

@Suite("Hex colors")
struct HexColorTests {
    @Test("Parses #RRGGBB in either case and prints uppercase")
    func parsesAndPrints() throws {
        let color = try #require(HexColor(hex: "#0f7b63"))
        #expect(color == HexColor(red: 0x0F, green: 0x7B, blue: 0x63))
        #expect(color.hex == "#0F7B63")
    }

    @Test(
        "Refuses anything that is not #RRGGBB",
        arguments: ["", "0F7B63", "#0F7B6", "#0F7B633", "#GGGGGG", "#0F7B6 "]
    )
    func refusesMalformed(input: String) {
        #expect(HexColor(hex: input) == nil)
    }
}

@Suite("Island sizes")
struct IslandSizeTests {
    @Test("Content area is the island minus its insets")
    func contentArea() {
        let large = IslandSize.large.spec
        #expect(large.islandSize == GridSize(width: 540, height: 250))
        #expect(large.contentSize == GridSize(width: 500, height: 190))
    }

    @Test("Only Wings reserves the notch inside its content area")
    func notchExclusion() throws {
        for size in IslandSize.allCases where size != .wings {
            #expect(size.spec.notchExclusion == nil)
        }
        let wings = try #require(IslandSize.wings.spec.notchExclusion)
        #expect(wings == GridRect(x: 92, y: 0, width: 200, height: 24))
    }
}

@Suite("Widget catalog")
struct WidgetCatalogTests {
    @Test("Every widget's default size fits every island size and meets its minimum")
    func defaultsFit() {
        for size in IslandSize.allCases {
            let content = size.spec.contentSize
            for widget in WidgetKind.allCases {
                let preferred = widget.defaultSize(in: size)
                #expect(preferred.width <= content.width && preferred.height <= content.height, "\(widget) in \(size)")
                #expect(preferred.width >= widget.minimumSize.width && preferred.height >= widget.minimumSize.height)
            }
        }
    }

    @Test("Density follows the tile's height")
    func density() {
        #expect(WidgetDensity(for: GridSize(width: 300, height: 24)) == .tiny)
        #expect(WidgetDensity(for: GridSize(width: 300, height: 60)) == .small)
        #expect(WidgetDensity(for: GridSize(width: 300, height: 120)) == .regular)
        #expect(WidgetDensity(for: GridSize(width: 100, height: 120)) == .regular)
        #expect(WidgetDensity(for: GridSize(width: 80, height: 120)) == .small)
    }
}

@Suite("Island codec")
struct IslandCodecTests {
    @Test("Every template survives a JSON round trip unchanged")
    func roundTrip() throws {
        for template in IslandTemplates.all {
            let data = try IslandCodec.encode(template)
            #expect(try IslandCodec.decode(data) == template)
        }
    }

    @Test("Layouts are keyed by size name in the JSON")
    func jsonShape() throws {
        let json = try #require(String(data: try IslandCodec.encode(IslandTemplates.writer), encoding: .utf8))
        #expect(json.contains("\"large\" : {"))
        #expect(json.contains("\"widget\" : \"focusTimer\""))
        #expect(json.contains("\"fill\" : \"#"))
    }

    @Test("A newer version is refused with its number")
    func newerVersion() {
        let data = Data(#"{"version": 99, "name": "Future", "layouts": {}}"#.utf8)
        #expect(throws: IslandCodecError.unsupportedVersion(99)) { try IslandCodec.decode(data) }
    }

    @Test("An unknown widget is refused")
    func unknownWidget() {
        let json = """
            {"version": 1, "name": "X", "layouts": {"large": {"tiles": [
              {"id": "a", "widget": "weather", "frame": {"x": 0, "y": 0, "width": 100, "height": 100},
               "style": {"fill": "#000000", "accent": "#FFFFFF", "cornerRadius": 8}}]}}}
            """
        #expect(throws: IslandCodecError.self) { try IslandCodec.decode(Data(json.utf8)) }
    }

    @Test("A file that breaks the layout rules is refused with the reasons")
    func invalidLayout() throws {
        let json = """
            {"version": 1, "name": "X", "layouts": {"compact": {"tiles": [
              {"id": "a", "widget": "focusTimer", "frame": {"x": 250, "y": 0, "width": 100, "height": 30},
               "style": {"fill": "#000000", "accent": "#FFFFFF", "cornerRadius": 8}}]}}}
            """
        #expect(throws: IslandCodecError.invalid([.outOfBounds(size: .compact, tileID: "a")])) {
            try IslandCodec.decode(Data(json.utf8))
        }
    }

    @Test("A file over the size limit is refused before parsing")
    func oversized() {
        let data = Data(repeating: UInt8(ascii: " "), count: IslandCodec.maxFileBytes + 1)
        #expect(throws: IslandCodecError.self) { try IslandCodec.decode(data) }
    }

    @Test("Garbage is refused, not crashed on")
    func garbage() {
        #expect(throws: IslandCodecError.self) { try IslandCodec.decode(Data("not json".utf8)) }
    }
}
