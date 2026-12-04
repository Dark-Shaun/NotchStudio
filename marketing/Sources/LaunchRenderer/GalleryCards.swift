import AppKit
import IslandKit
import IslandUI
import SwiftUI

/// Gallery pictures for Product Hunt and social posts: 1270 × 760, one message each.
@MainActor
enum GalleryCards {
    static let size = CGSize(width: 1270, height: 760)

    static func render(into folder: URL) throws {
        let live = Samples.live(elapsed: 400)
        let editor = Rendering.hostedImage(
            EditorView(state: Samples.editor(finishedAt: .large, selecting: .nowPlaying), actions: EditorActions()),
            size: EditorScene.editorSize
        )
        let cards: [(String, AnyView)] = [
            ("1-island", AnyView(island(live))),
            ("2-widgets", AnyView(widgets(live))),
            ("3-editor", AnyView(editorCard(editor))),
            ("4-sizes", AnyView(sizes(live))),
            ("5-private", AnyView(privacy())),
        ]
        for (name, view) in cards {
            guard let image = Rendering.image(view, size: size, scale: 2) else { continue }
            try Rendering.writePNG(image, to: folder.appendingPathComponent("\(name).png"))
        }
    }

    private static func card(_ title: String, _ subtitle: String, @ViewBuilder content: () -> some View) -> some View {
        ZStack(alignment: .top) {
            Wallpaper().frame(width: size.width, height: size.height).clipped()
            VStack(spacing: 10) {
                Text(title).font(.system(size: 52, weight: .bold)).tracking(-1.2).foregroundStyle(.white)
                Text(subtitle).font(.system(size: 24, weight: .medium)).foregroundStyle(Brand.muted)
            }
            .padding(.top, 54)
            content()
        }
        .frame(width: size.width, height: size.height)
    }

    private static func island(_ live: WidgetLiveData) -> some View {
        ZStack(alignment: .top) {
            Wallpaper().frame(width: size.width, height: size.height).clipped()
            MenuBar()
            DesktopIsland(stage: .large, data: live, timer: Samples.timer(elapsed: 400))
            VStack(spacing: 12) {
                Text("Design what lives in your notch.")
                    .font(.system(size: 54, weight: .bold)).tracking(-1.2).foregroundStyle(.white)
                Text("Free and open source for Mac. No account, no internet.")
                    .font(.system(size: 24, weight: .medium)).foregroundStyle(Brand.muted)
            }
            .padding(.top, 470)
        }
        .frame(width: size.width, height: size.height)
    }

    private static func widgets(_ live: WidgetLiveData) -> some View {
        let names: [(WidgetKind, String)] = [
            (.focusTimer, "Focus timer"), (.nowPlaying, "Now playing"),
            (.nextMeeting, "Next meeting"), (.wordGoal, "Word goal"),
        ]
        let tiles = IslandTemplates.writer.layout(for: .large).tiles
        return card("Four widgets, real data", "Your timer, your music, your next meeting, your words.") {
            LazyVGrid(columns: [GridItem(.fixed(520), spacing: 30), GridItem(.fixed(520))], spacing: 30) {
                ForEach(names, id: \.0) { kind, name in
                    VStack(spacing: 16) {
                        if let tile = tiles.first(where: { $0.widget == kind }) {
                            TileView(tile: tile, data: live.relevant(to: kind))
                                .frame(width: CGFloat(tile.frame.width), height: CGFloat(tile.frame.height))
                                .scaleEffect(kind == .focusTimer ? 0.75 : 1.2)
                                .frame(height: 150)
                        }
                        Text(name).font(.system(size: 20, weight: .semibold)).foregroundStyle(.white)
                    }
                    .frame(width: 520, height: 230)
                    .background(RoundedRectangle(cornerRadius: 22).fill(Color.black.opacity(0.55)))
                }
            }
            .padding(.top, 190)
        }
    }

    private static func editorCard(_ editor: CGImage?) -> some View {
        card("Design it like a slide", "Drag, resize, colour, undo. Preview it in your real notch.") {
            if let editor {
                Image(decorative: editor, scale: 2).resizable()
                    .frame(width: 1020, height: 1020 * EditorScene.editorSize.height / EditorScene.editorSize.width)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                    .shadow(color: .black.opacity(0.5), radius: 30, y: 12)
                    .padding(.top, 180)
            }
        }
    }

    private static func sizes(_ live: WidgetLiveData) -> some View {
        let island = { (size: IslandSize) in
            VStack(spacing: 12) {
                IslandView(layout: IslandTemplates.writer.layout(for: size), size: size, data: live)
                Text(size.displayName).font(.system(size: 18, weight: .semibold)).foregroundStyle(Brand.muted)
            }
        }
        return card(
            "Four sizes, one design",
            "Compact, Medium, Large and Wings. Make the rest from Large in one click."
        ) {
            VStack(spacing: 34) {
                island(.large)
                HStack(alignment: .top, spacing: 40) {
                    island(.compact)
                    island(.medium)
                    island(.wings)
                }
                .scaleEffect(0.9)
            }
            .padding(.top, 180)
        }
    }

    private static func privacy() -> some View {
        let points = [
            ("person.crop.circle.badge.xmark", "No account", "Download it and use it."),
            ("wifi.slash", "No internet", "The app has no network access at all."),
            ("leaf", "Light on your Mac", "Close to zero CPU when idle."),
            ("chevron.left.forwardslash.chevron.right", "Open source", "MIT license. Read every line on GitHub."),
        ]
        return card("Private and light, by design", "Nothing leaves your Mac.") {
            LazyVGrid(columns: [GridItem(.fixed(500), spacing: 30), GridItem(.fixed(500))], spacing: 30) {
                ForEach(points, id: \.1) { symbol, title, line in
                    HStack(spacing: 22) {
                        Image(systemName: symbol).font(.system(size: 34, weight: .medium)).foregroundStyle(Brand.teal)
                            .frame(width: 56)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(title).font(.system(size: 26, weight: .bold)).foregroundStyle(.white)
                            Text(line).font(.system(size: 19)).foregroundStyle(Brand.muted)
                        }
                        Spacer()
                    }
                    .padding(28)
                    .frame(width: 500, height: 150)
                    .background(RoundedRectangle(cornerRadius: 22).fill(Color.black.opacity(0.5)))
                }
            }
            .padding(.top, 300)
        }
    }
}
