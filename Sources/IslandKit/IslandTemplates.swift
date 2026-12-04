/// Hand-made starter islands, one per audience, designed in all four sizes.
/// Tests check each one is valid, so they double as format examples.
public enum IslandTemplates {
    public static let all: [IslandDocument] = [student, writer, developer]

    /// Timer, word goal, music and next meeting (the mockup's Writer island).
    public static let writer = IslandDocument(
        name: "Writer",
        layouts: [
            .large: layout([
                (.focusTimer, GridRect(x: 0, y: 0, width: 200, height: 190), 16),
                (.nowPlaying, GridRect(x: 210, y: 0, width: 290, height: 60), 14),
                (.nextMeeting, GridRect(x: 210, y: 70, width: 290, height: 60), 14),
                (.wordGoal, GridRect(x: 210, y: 140, width: 290, height: 50), 14),
            ]),
            .medium: layout([
                (.focusTimer, GridRect(x: 0, y: 0, width: 100, height: 100), 16),
                (.wordGoal, GridRect(x: 110, y: 0, width: 260, height: 45), 12),
                (.nowPlaying, GridRect(x: 110, y: 55, width: 260, height: 45), 12),
            ]),
            .compact: layout([
                (.focusTimer, GridRect(x: 0, y: 0, width: 100, height: 30), 10),
                (.wordGoal, GridRect(x: 110, y: 0, width: 170, height: 30), 10),
            ]),
            .wings: wings(.focusTimer, .wordGoal),
        ]
    )

    /// Timer up front, then the next class and an essay word goal.
    public static let student = IslandDocument(
        name: "Student",
        layouts: [
            .large: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 240, height: 190), 18),
                    (.nextMeeting, GridRect(x: 250, y: 0, width: 250, height: 90), 16),
                    (.wordGoal, GridRect(x: 250, y: 100, width: 250, height: 90), 16),
                ],
                accent: HexColor.accentPalette[2]
            ),
            .medium: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 100, height: 100), 16),
                    (.nextMeeting, GridRect(x: 110, y: 0, width: 260, height: 100), 16),
                ],
                accent: HexColor.accentPalette[2]
            ),
            .compact: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 90, height: 30), 10),
                    (.nextMeeting, GridRect(x: 100, y: 0, width: 180, height: 30), 10),
                ],
                accent: HexColor.accentPalette[2]
            ),
            .wings: wings(.focusTimer, .nextMeeting, accent: HexColor.accentPalette[2]),
        ]
    )

    /// A slim timer column next to meetings and music.
    public static let developer = IslandDocument(
        name: "Developer",
        layouts: [
            .large: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 160, height: 190), 16),
                    (.nextMeeting, GridRect(x: 170, y: 0, width: 330, height: 90), 16),
                    (.nowPlaying, GridRect(x: 170, y: 100, width: 330, height: 90), 16),
                ],
                accent: HexColor.accentPalette[3]
            ),
            .medium: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 100, height: 100), 16),
                    (.nextMeeting, GridRect(x: 110, y: 0, width: 260, height: 45), 12),
                    (.nowPlaying, GridRect(x: 110, y: 55, width: 260, height: 45), 12),
                ],
                accent: HexColor.accentPalette[3]
            ),
            .compact: layout(
                [
                    (.focusTimer, GridRect(x: 0, y: 0, width: 90, height: 30), 10),
                    (.nowPlaying, GridRect(x: 100, y: 0, width: 180, height: 30), 10),
                ],
                accent: HexColor.accentPalette[3]
            ),
            .wings: wings(.focusTimer, .nowPlaying, accent: HexColor.accentPalette[3]),
        ]
    )

    private static func layout(
        _ specs: [(WidgetKind, GridRect, Int)],
        accent: HexColor = .accentDefault
    ) -> IslandLayout {
        IslandLayout(
            tiles: specs.map { widget, frame, radius in
                Tile(
                    id: "\(widget.rawValue)-1",
                    widget: widget,
                    frame: frame,
                    style: TileStyle(fill: .tileDefault, accent: accent, cornerRadius: radius)
                )
            }
        )
    }

    /// One tile in each wing, filling it.
    private static func wings(
        _ left: WidgetKind,
        _ right: WidgetKind,
        accent: HexColor = .accentDefault
    )
        -> IslandLayout
    {
        layout(
            [
                (left, GridRect(x: 0, y: 0, width: 92, height: 24), 8),
                (right, GridRect(x: 292, y: 0, width: 92, height: 24), 8),
            ],
            accent: accent
        )
    }
}
