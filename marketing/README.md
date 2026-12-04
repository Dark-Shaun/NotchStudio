# LaunchRenderer

Draws the website's pictures and the 45-second launch film from the app's real SwiftUI views
(`IslandUI`), so they always match the app. It's a separate package: nothing here ships in the app.

```bash
./scripts/make-launch-assets.sh               # pictures + film into site/assets
./scripts/make-launch-assets.sh --stills-only # pictures only (a few seconds)
```

To check the film without rendering all of it, from the repository root:

```bash
swift run --package-path marketing LaunchRenderer frames /tmp/frames   # 16 PNGs, one per scene
```

- `Desktop.swift`: wallpaper, menu bar, island, captions, pointer.
- `Stills.swift`: the website pictures. `Samples.swift`: the made-up data they show.
- `DesktopScenes.swift`, `EditorScene.swift`, `EndScenes.swift`: the film, scene by scene;
  `LaunchVideo.swift` puts them on a timeline; `VideoWriter.swift` encodes H.264 with AVFoundation.

The film has no sound. Data is made up ("Night Drive", "Design review"), never real calendars or music.
