# AGENTS.md — Notch Studio

> **Only installing Notch Studio for a user?** Follow [`INSTALL-WITH-AI.md`](INSTALL-WITH-AI.md)
> instead. This file is for changing the code.

This is the canonical rulebook for anyone changing this repository, human or AI agent.
`CLAUDE.md` imports this file, so this is the single source of truth. When a rule here
conflicts with a habit or a default, the rule wins. When a rule here is wrong, change the
rule in a dedicated commit. Don't quietly break it.

The product plan, island format and roadmap live in [`docs/PLAN.md`](docs/PLAN.md).
Read it before starting any feature.

---

## 1. What we are building

**Notch Studio** is a native macOS app for designing notch **islands**: you drag widgets onto
a canvas, size and color them, check all four island sizes (Compact, Medium, Large, Wings),
preview the island in the real notch and publish it so Notch Studio keeps it there every day,
with a built-in focus timer. It's standalone: no other app is needed.

### Phase 1 scope

| In Phase 1 | Not in Phase 1 (do not build without asking) |
| --- | --- |
| Island format v1, catalog, validation, JSON | Chat / AI anything (that's Phase 2) |
| Four widgets: Focus timer, Word goal, Now playing, Next meeting | Any other widget |
| Editor: library, canvas, size switcher, properties | Accounts, sync, sharing gallery, payments |
| Drag in, move, resize, snap, delete, colors, undo | SwiftUI code export |
| Open / save `.island` files, Copy JSON | Network access of any kind |
| Preview on my Mac, Publish to my notch, triggers, focus timer | Analytics, crash reporters, auto-updates |

Work happens in the roadmap order of `docs/PLAN.md`. Don't start a step before the previous
step's "done when" passes.

---

## 2. Repository layout

```
.
├── AGENTS.md                  ← this file (canonical rules)
├── CLAUDE.md                  ← imports AGENTS.md + Claude Code specifics
├── README.md                  ← human quick start
├── INSTALL-WITH-AI.md         ← steps for an AI agent installing the app for a user
├── ROADMAP.md                 ← public roadmap (keep in step with docs/PLAN.md)
├── Package.swift              ← the one Swift package (macOS 14, Swift 6)
├── .swift-format              ← formatter/linter config (enforced)
├── Config/                    ← entitlements and the app icon (AppIcon.icns)
├── docs/PLAN.md               ← product plan, island format, roadmap
├── docs/images/               ← pictures used by README.md
├── site/                      ← the website (GitHub Pages, published by .github/workflows/pages.yml)
├── marketing/                 ← separate package: draws site pictures + launch film from IslandUI
├── reference/                 ← original HTML mockup and README (read-only reference)
├── Sources/
│   ├── IslandKit/             ← CORE: pure logic (format, validation, editing, history)
│   ├── IslandUI/              ← UI: SwiftUI views, pure functions of their inputs
│   └── NotchStudio/           ← APP: @main, StudioModel, window, menus, file panels
├── Tests/
│   ├── IslandKitTests/        ← unit tests
│   └── IslandUITests/         ← snapshot tests + __Snapshots__/ reference PNGs
└── scripts/
    ├── test.sh                ← all tests, works with Command Line Tools only
    ├── lint.sh                ← swift-format lint, strict
    ├── build-app.sh           ← builds + signs build/Notch Studio.app (--run, --universal, --adhoc)
    ├── make-release.sh        ← the download: universal, ad-hoc-signed build/NotchStudio-<version>.dmg
    ├── make-launch-assets.sh  ← redraws site/assets (pictures and launch.mp4) via marketing/
    ├── perf-check.sh          ← launches the app, measures idle CPU and memory
    └── make-icon.sh           ← redraws Config/AppIcon.icns from make-icon.swift
```

---

## 3. Build, test, lint

| Task | Command |
| --- | --- |
| Run all tests | `./scripts/test.sh` |
| Re-record snapshots | `SNAPSHOT_RECORD=1 ./scripts/test.sh`, then review every changed PNG |
| Lint | `./scripts/lint.sh` |
| Format in place | `swift format --in-place --recursive --configuration .swift-format Sources Tests Package.swift` |
| Build and open the app | `./scripts/build-app.sh --run` |
| Performance check | `./scripts/perf-check.sh` |

Requirements: macOS 14+ deployment target, Swift 6 language mode, Command Line Tools or Xcode 16+.
Snapshot references are rendered on macOS 26 at 2×.

---

## 4. Architecture rules (non-negotiable)

### 4.1 Layering
1. **`IslandKit` is pure.** It may import `Foundation`, `CoreGraphics` and `Observation` only. Never `AppKit`
   or `SwiftUI`. Anything computable without a screen (format, validation, geometry, snapping,
   hit-testing, undo) lives here and is unit-tested here.
2. **`IslandUI` is presentational.** SwiftUI views rendered purely from their inputs (documents,
   layouts, selection, action closures). No windows, no `StudioModel`, no singletons, no file
   access. Transient gesture state (a drag offset) may live in `@State`.
3. **The app layer is thin.** It turns events into calls on Core and renders Core state. An
   `if` with business meaning in a view belongs in Core.
4. **One source of truth.** `StudioModel` owns the document, the undo history and the
   selection. No view keeps its own copy of the document.
5. **Dependencies flow one way:** App → UI → Core.

### 4.2 The island format
1. **Every change goes through Core.** Editing operations are pure functions that return a new
   value or a refusal. Views never mutate tiles directly.
2. **Never save or load an invalid island.** Decoding runs `IslandValidator`; the editor only
   commits edits that keep the layout valid (it clamps or refuses, never stores a broken state).
3. **The format is versioned.** Any change to the JSON shape bumps `version` and adds a
   migration plus a test that loads the previous version. Never break old files.
4. **The catalog is closed.** Widgets come from `WidgetKind`. Adding one is a scope change (§1).

### 4.3 Performance (top priority, see the budget in `docs/PLAN.md`)
1. **Nothing runs when nothing changes.** No `Timer`, polling loop, `TimelineView` or repeating
   animation in the editor. Sample data is static.
2. **A drag redraws only what moves.** Keep the live offset in the dragged view's `@State` and
   commit one document change on drop.
3. **Bound memory.** Undo history is capped (`EditHistory.capacity`). Documents are small
   value types; don't cache rendered images.
4. **No heavy frameworks.** No WebKit, no image assets for widget content, no new dependencies.
5. **Measure, don't guess.** Changes to rendering, gestures or the runtime run
   `./scripts/perf-check.sh` and report its numbers.

### 4.4 Concurrency
- Swift 6 language mode with complete strict concurrency. Zero concurrency warnings.
- UI and model types are `@MainActor`. Core value types are `Sendable`.
- No `DispatchQueue.main.async` in new code. Use structured concurrency.
- `@unchecked Sendable` and `nonisolated(unsafe)` are banned in production code (allowed in
  test helpers with a comment explaining the invariant).

### 4.5 Error handling and safety
- No `!` force-unwraps, `try!`, `as!` or `fatalError` in production code, except a documented,
  provably impossible invariant with a comment explaining why.
- Invalid user actions (move a tile onto another, resize below minimum) are refusals or clamps,
  never crashes.
- File errors are shown to the user in plain words. Never lose the user's work silently.

---

## 5. Coding standards

- **Formatting:** `.swift-format` is the law. `./scripts/lint.sh` must pass with zero findings.
- **Access control:** start `private`, widen only when needed. Every `public` Core symbol has a
  `///` doc comment saying *why*, not just *what*.
- **Naming:** Swift API Design Guidelines. Types are nouns, methods are verbs, booleans read as
  assertions (`isSelected`, `canUndo`).
- **No magic numbers** in views. Sizes live in Core (`IslandSize`, `EditorMetrics`); colors in a
  named palette.
- **Logging:** `os.Logger` with the bundle id as subsystem. Never `print`. Never log user content.
- **Size limits:** files ≤ 300 lines, functions ≤ 40 lines, one job per type.
- **No dead code**, no commented-out code, no speculative abstractions. `TODO(name): why` only.
- **No new dependencies** (SPM or otherwise) without explicit human approval.
- **Accessibility:** icon-only controls have an `accessibilityLabel`; times use
  `.monospacedDigit()`; respect Reduce Motion.

---

## 6. Testing standards

1. **Core is test-first.** Write the failing test, then the code. Every public Core method has
   tests for its happy path, its refusals and its edge cases.
2. **Every bug fix ships with a regression test** that fails before the fix.
3. **Tests are deterministic.** No sleeps, no real clock, no randomness, no ordering dependence.
4. **Framework:** Swift Testing (`import Testing`, `@Test`, `#expect`, `#require`). Test names
   describe behaviour: `@Test("Moving a tile onto another is refused")`.
5. **Snapshot tests guard visuals.** Every template at every size, and each editor state that
   matters, has a reference PNG in `Tests/IslandUITests/__Snapshots__/`.
   - A missing reference is recorded **and fails the test**. Open the PNG, check it by eye, rerun.
     Never commit a snapshot you haven't looked at.
   - Intentional visual change: re-record with `SNAPSHOT_RECORD=1`, review, commit PNGs with the code.
   - Never loosen the snapshot tolerance to make a test pass.
   - Snapshot views must be pure SwiftUI. AppKit-backed controls (`ColorPicker`, default
     `Toggle`, `ProgressView`) render as placeholders; keep them out of snapshotted views or
     accept the placeholder knowingly.
6. **App-layer checks.** After changing the app layer, build with `./scripts/build-app.sh`,
   launch it, look at it (screenshot), and run `./scripts/perf-check.sh`.

---

## 7. Agent workflow

1. **Read before you write.** This file, `docs/PLAN.md`, then the files you'll touch.
2. **Plan, then make small diffs.** One concern per change.
3. **Verify before claiming done.** Run `./scripts/test.sh` and `./scripts/lint.sh`. If you
   couldn't run or see something, **say so explicitly**. Never claim a pass you didn't see.
4. **Report honestly, in plain words.** What changed, what was verified (and how), what wasn't,
   and any rule you bent, with the reason.
5. **Ask a human before you:**
   - add a dependency, a permission prompt, an entitlement, network access or analytics;
   - build anything in the "Not in Phase 1" column or start the next roadmap step;
   - change the island format's shape or delete public Core API;
   - change the bundle identifier, signing or deployment target.
6. **Git:** branch per change (`feat/…`, `fix/…`, `chore/…`), Conventional Commits
   (`feat(kit): add tile snapping`). Never commit secrets, `.build/` or `build/`. Never
   force-push shared branches. The code is public at `Dark-Shaun/NotchStudio` (since the 1.0.0
   launch, 2026-12-03, approved by the owner). `Dark-Shaun/NotchStudio-private` holds the
   earlier history and **stays private**; never publish it. Public commits use the author name
   `Dark-Shaun` with the GitHub noreply email.

## 8. Definition of done

- [ ] Behaviour matches `docs/PLAN.md` and stays within Phase 1 scope.
- [ ] Core logic has tests. `./scripts/test.sh` is green.
- [ ] `./scripts/lint.sh` is clean. Zero compiler warnings.
- [ ] No banned constructs (§4.4, §4.5).
- [ ] Snapshot references reviewed and committed for any visual change.
- [ ] App changes: built, launched, looked at; `perf-check.sh` within budget (or listed as not run).
- [ ] Docs updated (this file, PLAN, README) if behaviour or workflow changed.

## 9. Security and privacy

- App Sandbox stays **on**. Entitlements: user-selected file read/write (open/save panels), and
  Apple Events to Spotify and Music only plus `automation.apple-events` (required by the hardened
  runtime; Now playing buttons), Calendars read (Next meeting) and
  app-scoped bookmarks (the Word goal document). All approved by the owner on 2026-11-27.
- No network access, no analytics, no data leaves the Mac in Phase 1.
- No secrets in the repo, ever. (Phase 2's API key will live on a server, never in the app.)
