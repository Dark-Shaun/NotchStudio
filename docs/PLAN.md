# Notch Studio: build plan

Notch Studio is a native Mac app for designing **islands**: what grows out of the MacBook
notch. You drag widgets onto a canvas, size them, color them, check all four island sizes,
then preview the island in your real notch and publish it so Notch Studio keeps it there every
day, with a built-in focus timer. It's standalone: nothing else needs to be installed.

The original editor mockup is in `reference/`. This file is the working plan for the code in
this repo.

---

## Decisions so far (confirmed with the owner, 2026-11-26)

| Question | Decision |
| --- | --- |
| Platform | **Native macOS app**, SwiftUI + AppKit, Swift 6, macOS 14+. |
| Phase 1 | **Make an island and actually use it**: build it by hand (drag, drop, resize, colors), preview it in the real notch, publish it so it runs. |
| Phase 2 | **Chat to design** (AI builds and edits islands). Not before Phase 1 ships. |
| First widgets | Focus timer, Word goal, Now playing, Next meeting. Fake sample data until Phase 1 step 4. |
| Top non-functional rule | **Light on the Mac.** Near-zero CPU when idle, small memory, nothing polls. See "Performance budget". |
| Build tooling | Swift Package Manager only (this Mac has Command Line Tools, no full Xcode). The package opens in Xcode too. A script wraps the build into a `.app`. |

---

## The island format (the heart of the product)

Everything reads and writes one plain-text JSON format: the editor, the preview, the
runtime, the exporters and, in Phase 2, the AI. Version 2 adds a `behavior` object
(`trigger`: `whileTimerRuns` | `always` | `hoverOnly`, `collapsesAfterDelay`: bool); version 1
files open with the standard behavior. Files over 1 MB and names over 80 characters are refused.
Version 1 shape:

```json
{
  "version": 1,
  "name": "Writer",
  "layouts": {
    "large": {
      "tiles": [
        { "id": "timer", "widget": "focusTimer",
          "frame": { "x": 0, "y": 0, "width": 220, "height": 180 },
          "style": { "fill": "#2C2C2A", "accent": "#5DCAA5", "cornerRadius": 16 } }
      ]
    },
    "compact": { "tiles": [] }
  }
}
```

Rules (enforced by `IslandValidator`, tested first):

- `version` must be a version this build understands. Old versions migrate; newer ones are refused with a clear message.
- One layout per size. A missing size means "not designed yet", not an error.
- `widget` comes from the fixed **catalog**. Unknown widgets are refused (Phase 2's AI cannot invent widgets).
- Tile `id`s are unique within a layout.
- Every tile sits fully inside its size's content area, never covers the notch area (Wings), and never overlaps another tile.
- Every tile is at least its widget's minimum size for that island size.
- Colors are `#RRGGBB`. Corner radius is between 0 and half the tile's shorter side.
- Coordinates are whole points, relative to the content area's top-left.

### Island sizes (proposed v1 numbers, in points)

| Size | Island | Content area | Notes |
| --- | --- | --- | --- |
| Compact | 300 × 70 | 280 × 30 | One row just under the notch: an icon and a time. |
| Medium | 400 × 150 | 370 × 100 | A ring and a line or two. |
| Large | 540 × 250 | 500 × 190 | Several widgets (matches the mockup). |
| Wings | 400 × 32 | 384 × 24 | Beside the notch, at notch height. The middle 200 pt is the notch and stays empty. |

The notch is drawn as 190 × 32 pt in the editor. Real notch sizes differ by Mac; step 3
reads the real one from the screen.

### Widget catalog v1

| Widget | Sample data (editor) | Real data (Phase 1 step 4) |
| --- | --- | --- |
| Focus timer | Ring at 60 %, `18:20` | Notch Studio's built-in timer (live in the notch) |
| Word goal | `1,240 / 2,000 words` | Typed by the user |
| Now playing | `Lo-fi Beats`, play controls | Music app (hard; may need a permission) |
| Next meeting | `Editor call`, `in 12 min` | Calendar (needs a permission) |

Each widget draws itself at three densities (tiny, small, regular) chosen from the tile's size,
so the same widget works in Wings and in Large.

---

## Architecture

```
Package.swift (one Swift package, macOS 14, Swift 6)
├── IslandKit      CORE: format, catalog, sizes, validation, editing ops, undo history,
│                  templates, sample data, JSON codec. Foundation + CoreGraphics only.
├── IslandUI       Presentational SwiftUI: island renderer, widget views, editor panels.
│                  Pure functions of their inputs, so every state is snapshot-testable.
├── NotchStudio    APP: window, StudioModel (single source of truth), menus, open/save.
└── Tests          IslandKitTests (unit), IslandUITests (snapshots)
```

Dependencies flow one way: App → UI → Core. Every edit is a pure function in Core
(`layout.moving(tile, to:)` returns a new layout or a refusal), so drag and drop logic is
unit-tested without a screen. The app's `IslandRuntime` keeps the published island in the
real notch with the built-in `FocusTimer` (IslandKit, tested).

---

## Performance budget (top priority)

| Rule | Why | How we check |
| --- | --- | --- |
| No timers, polling or animation loops in the editor | Idle CPU must be ~0 % | `scripts/perf-check.sh`: idle CPU average < 1 % over 10 s |
| Sample data is static | Nothing re-renders when nothing changes | Same |
| A drag only redraws the dragged tile; the document changes once, on drop | Smooth dragging, no wasted work | Code review rule in AGENTS.md |
| Undo history is capped (100 steps) and stores small value types | Memory stays flat during long sessions | Unit test on the cap |
| No images, web views or heavy frameworks | Small app, fast launch | Release binary size reported by `perf-check.sh` |
| Memory | | Physical footprint (as in Activity Monitor) < 120 MB (`perf-check.sh`) |
| Runtime (later) redraws at most once per second and only while visible | The island runs all day | Checked again in step 3/4 |

---

## Phase 1 roadmap

Do not start a step until the one before it passes its "done when".

| Step | Goal | Done when |
| --- | --- | --- |
| **1. Format, catalog, preview** | Island format v1, catalog, validation, JSON codec; 3 hand-made templates (Student, Writer, Developer) in all four sizes; renderer draws any island at any size. | Unit tests green; snapshot PNGs of every template at every size reviewed by eye against the mockup. |
| **2. Editor** | The mockup's window: widget library (left), canvas with size switcher (center), properties (right). Drag widgets in, move, resize with snapping, delete, fill + accent colors, corner radius, undo/redo, new/open/save `.island` files, Copy JSON. | You can build the Writer island by hand from empty; idle CPU and memory within budget. |
| **3. Preview on my Mac** | "Preview on my Mac" shows the island in the real notch (hover to expand), with sample data. Reads the real notch size. | The island appears in the notch and goes away cleanly; no focus stealing. |
| **4. Publish and use** | "Publish" makes Notch Studio keep the island in the notch every day, following its trigger, with a built-in focus timer. | After a restart the published island is in the notch, using little CPU. |
| 5. Polish | Templates picker, "Generate other sizes" by rule (no AI), accessibility pass, onboarding. | Ready for a few beta users. |

Phase 2 (after Phase 1 ships): chat to design through a small server holding the API key,
strict output validation with one retry, sample-request test set. See the Full Build Plan doc.

## Progress

| Step | State (2026-11-26) |
| --- | --- |
| 1. Format, catalog, preview | Done. 45 Core/UI tests, 12 template snapshots reviewed by eye. |
| 2. Editor | Built and hand-tested with real mouse input (2026-11-26): templates, size switching (buttons, preview cards, Island menu), click-to-add, filling until "No room", Wings notch rule, select, move (snaps), refused moves, resize, number steppers, fill/accent swatches, custom color picker, delete (button and menu), undo/redo (buttons and menu), rename, Copy JSON (clipboard verified), autosave across relaunch. Fixed during testing: list items ignored accessibility presses; clicked widgets squeezed to minimum (now fill top-left and shrink to fit); narrow timer cut off; resize moved half as far as the mouse; undo step per keystroke/color tick (now grouped); small-tile handle too big; stale notices; New/Open discarded unsaved work silently (now asks). **Not hand-tested:** Save/Open panels (macOS panel couldn't be driven by the test tool), the New/Open discard prompt, the smaller Wings handle, drag from the library (worked once, flaky with the fast test drag). |
| 3. Preview on my Mac | Built (2026-11-26): "Preview on my Mac" button and Island menu item (⌘P). Reads the real notch from the screen; resting shows the Wings design beside the notch, hover expands to the size being edited (Large when editing Wings), mouse away collapses, Stop removes it. Never takes focus; follows live edits. Hand-checked in the real notch with real mouse moves. CPU while previewing: 0 %. Memory 121–123 MB after a long session with the preview open, just over the 120 MB budget (fresh launch: 89 MB); to investigate. Not checked: non-notch Macs / external displays, full-screen apps. |
| 4. Publish and use | Rebuilt standalone (2026-11-27): Publish window (check, save, put in your notch, make sure it shows); built-in FocusTimer (deadline-based, sleep-safe, tested); IslandRuntime keeps the island in the notch per trigger, hover shows Large + timer controls, collapse after 3 s, finish sound; menu bar item (timer, open editor, stop island, Open at Login, Quit); app keeps running without a Dock icon when the editor is closed. An earlier version published to a separate private app; that link is removed. |
| 5. Polish | Done (2026-11-27): Make other sizes from Large (rule-based, tested, checked in the app); one grid step between placed tiles; first-launch welcome card (Help > Show Welcome); Option + arrow keys move the selected tile (not hand-tested: window was out of reach); hint text contrast raised to 5.5:1; preview menu item uses a fixed label (menu titles lagged). Memory re-measured with the physical footprint (what Activity Monitor shows): 55 MB fresh, 58 MB after 5 preview open/close cycles, no leak. The earlier 121 MB reading was RSS, which counts shared system libraries; perf-check now uses the footprint. |

## Next (owner's direction)

- More widgets, in categories, once the standalone app is solid.
- Phase 2 (chat to design) is paused; it needs decisions on server, model and API key first.
- Sharing: developers build from source (no Apple Developer Program needed); signing and
  notarization later for downloads without the macOS warning.
