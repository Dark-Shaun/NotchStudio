import AppKit
import IslandKit
import IslandUI
import SwiftUI

/// The website's pictures, all drawn from the app's real views.
@MainActor
enum Stills {
    static let editorSize = CGSize(width: 1360, height: 760)

    static func render(into folder: URL) throws {
        let live = Samples.live(elapsed: 400)
        let timer = Samples.timer(elapsed: 400)
        let desktopTop = CGSize(width: 1280, height: 400)

        try save(desktop(stage: .large, data: live, timer: timer, size: desktopTop), "hero", folder)
        // Wings is slim, so show only the middle of the screen around the notch.
        try save(
            desktop(stage: .wings, data: live, timer: timer, size: CGSize(width: 1280, height: 80))
                .frame(width: 600, height: 80).clipped(),
            "wings",
            folder,
            size: CGSize(width: 600, height: 80)
        )
        try save(sizes(), "sizes", folder, size: CGSize(width: 1240, height: 560))
        for kind in WidgetKind.allCases {
            try save(widget(kind, data: live), "widget-\(kind.rawValue)", folder, size: CGSize(width: 340, height: 220))
        }
        try saveHosted(
            EditorView(state: Samples.editor(finishedAt: .large, selecting: .nowPlaying), actions: EditorActions()),
            "editor",
            folder
        )
        try save(openGraph(data: live, timer: timer), "og", folder, size: CGSize(width: 1200, height: 630), scale: 1)
        if let icon = appIcon() {
            try save(
                Image(nsImage: icon).resizable().frame(width: 256, height: 256),
                "icon",
                folder,
                size: CGSize(width: 256, height: 256),
                scale: 1
            )
            try save(
                Image(nsImage: icon).resizable().frame(width: 64, height: 64),
                "favicon",
                folder,
                size: CGSize(width: 64, height: 64),
                scale: 1
            )
        }
    }

    static func appIcon() -> NSImage? {
        NSImage(contentsOf: URL(fileURLWithPath: "Config/AppIcon.icns"))
    }

    private static func desktop(
        stage: IslandStage,
        data: WidgetLiveData,
        timer: RuntimeTimerState,
        size: CGSize
    ) -> some View {
        DesktopScene(stage: stage, data: data, timer: timer) { EmptyView() }
            .frame(width: size.width, height: size.height, alignment: .top)
            .clipped()
    }

    /// The four sizes: Large on top, the smaller three underneath, each labelled.
    private static func sizes() -> some View {
        let data = Samples.live(elapsed: 400)
        let island = { (size: IslandSize) in
            labelled(size.displayName) {
                IslandView(layout: IslandTemplates.writer.layout(for: size), size: size, data: data)
            }
        }
        return VStack(spacing: 40) {
            island(.large)
            HStack(alignment: .top, spacing: 40) {
                island(.compact)
                island(.medium)
                island(.wings)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private static func labelled(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(spacing: 14) {
            content()
            Text(title).font(.system(size: 15, weight: .semibold)).foregroundStyle(Brand.muted)
        }
    }

    /// One widget on its own, on the island's black.
    private static func widget(_ kind: WidgetKind, data: WidgetLiveData) -> some View {
        let tile = IslandTemplates.writer.layout(for: .large).tiles.first { $0.widget == kind }
        return ZStack {
            Color.black
            if let tile {
                TileView(tile: tile, data: data.relevant(to: kind))
                    .frame(width: CGFloat(tile.frame.width), height: CGFloat(tile.frame.height))
            }
        }
    }

    /// The link preview card for social sites (1200 × 630).
    private static func openGraph(data: WidgetLiveData, timer: RuntimeTimerState) -> some View {
        ZStack(alignment: .top) {
            Wallpaper()
            DesktopIsland(stage: .large, data: data, timer: timer).scaleEffect(0.9, anchor: .top)
            VStack(spacing: 10) {
                Text("Notch Studio").font(.system(size: 64, weight: .bold)).tracking(-1.5)
                Text("Design what lives in your MacBook's notch.").font(.system(size: 28, weight: .medium))
                    .foregroundStyle(Brand.muted)
            }
            .foregroundStyle(.white)
            .padding(.top, 400)
        }
    }

    private static func save(
        _ view: some View,
        _ name: String,
        _ folder: URL,
        size: CGSize? = nil,
        scale: CGFloat = 2
    ) throws {
        let size = size ?? CGSize(width: 1280, height: 400)
        guard let image = Rendering.image(view, size: size, scale: scale) else { throw CocoaError(.fileWriteUnknown) }
        try Rendering.writePNG(image, to: folder.appendingPathComponent("\(name).png"))
    }

    private static func saveHosted(_ view: some View, _ name: String, _ folder: URL) throws {
        guard let image = Rendering.hostedImage(view, size: editorSize) else { throw CocoaError(.fileWriteUnknown) }
        try Rendering.writePNG(image, to: folder.appendingPathComponent("\(name).png"))
    }
}
