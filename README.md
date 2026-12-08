# Notch Studio

Design what grows out of your MacBook's notch, then keep it there. Other notch apps give you a
fixed layout; Notch Studio lets you design your own.

Notch Studio is a native macOS app. You drag widgets onto an **island** (the black shape that
hangs from the notch), size and color them, and design four sizes: Compact, Medium, Large and
Wings (beside the notch). **Preview on my Mac** shows it in your real notch. **Publish** makes
Notch Studio keep it there every day, with a built-in focus timer. You choose when it shows:
while a timer runs, always, or only when you hover over the notch.

**Website:** [dark-shaun.github.io/NotchStudio](https://dark-shaun.github.io/NotchStudio/) ·
**[Watch the 45-second film](https://dark-shaun.github.io/NotchStudio/#film)**

![The published island in the notch: focus timer, now playing, next meeting and word goal](docs/images/island.gif)

Everything runs on your Mac. No account, no internet, no data leaves your computer.

Works on any Mac with **macOS 14 (Sonoma) or newer**, Apple Silicon or Intel. On a Mac
without a notch, the island hangs from the top centre of the screen.

## Download and install

1. Download **NotchStudio-1.0.0.dmg** from the
   [Releases page](https://github.com/Dark-Shaun/NotchStudio/releases/latest) and open it.
2. Drag **Notch Studio** onto the **Applications** folder.
3. Open Applications and double-click **Notch Studio**. The first time, macOS shows a warning
   that it can't check the app for malicious software. Click **Done** (or **Cancel**).
4. Open **System Settings → Privacy & Security**, scroll down to *Security*, and click
   **Open Anyway** next to "Notch Studio was blocked". Confirm with your password or Touch ID.
5. Notch Studio opens. You only do this once; after that it opens like any other app.

No **Open Anyway** button, or it didn't work? Paste this into Terminal, then open the app again:

```bash
xattr -dr com.apple.quarantine "/Applications/Notch Studio.app"
```

It removes the "downloaded from the internet" mark from Notch Studio only. It doesn't change
any macOS setting.

### Or install with Homebrew

```bash
brew tap dark-shaun/tap
brew trust dark-shaun/tap
brew install --cask notch-studio
```

The first launch still needs **Open Anyway** (or the Terminal line above).

### Or let an AI agent install it

Paste this into Claude Code, Codex, Cursor, Gemini CLI or another agent that can run commands:

```text
Install Notch Studio on my Mac by following
https://github.com/Dark-Shaun/NotchStudio/blob/main/INSTALL-WITH-AI.md exactly.
Tell me before each step that needs a click or my password, and don't change any
macOS security setting.
```

[INSTALL-WITH-AI.md](INSTALL-WITH-AI.md) tells the agent exactly what to run: build from source
(or download and check the checksum), install and open it. It never uses `sudo` or turns off
macOS security, and it leaves clicks, passwords and permissions to you.

### Why the warning?

Notch Studio is free and open source, and it isn't registered with Apple (that costs $99 a
year), so macOS can't vouch for it and asks you to confirm it once. That's all the warning
means. If you'd rather not trust a download, read the code and build it yourself (see
*Build it yourself* below); apps you build on your own Mac open without the warning.

On macOS 14 you can also right-click the app, choose **Open**, then **Open** again. Newer macOS
versions removed that shortcut, so use **Open Anyway** there.

To check the download isn't damaged or changed, compare its checksum with the `.sha256` file on
the Releases page: `shasum -a 256 ~/Downloads/NotchStudio-1.0.0.dmg`.

### What Notch Studio asks for, and why

Nothing at first. When you click **Publish**, it asks only for what your island's widgets use:

| Widget | Asks for | Used for |
| --- | --- | --- |
| Next meeting | Calendar | Showing your next event's title and time |
| Now playing | Control of Music or Spotify | The song name and the play, pause and skip buttons |
| Word goal | The one document you pick | Counting today's words |
| Focus timer | Nothing | |

Notch Studio runs in Apple's App Sandbox and has no internet access at all.

### Remove it

1. In the menu bar item (or the editor's **Island** menu), turn off **Open at Login**, then **Quit**.
2. Drag **Notch Studio** from Applications to the Bin.
3. Optional, to delete your settings and published island too: in Finder press
   **⌘⇧G**, go to `~/Library/Containers/`, and delete the `com.notchstudio.NotchStudio` folder.

## Build it yourself (for developers)

Building from source takes a minute, needs no Apple Developer account, and the app opens
without macOS's warning, because apps you build yourself aren't marked as downloaded.

Requirements: macOS 14 or newer, and Apple's Command Line Tools (Swift 6+). Full Xcode is
not needed.

```bash
xcode-select --install          # once, if you don't have the Command Line Tools yet
git clone https://github.com/Dark-Shaun/NotchStudio.git
cd NotchStudio
./scripts/install.sh            # builds and installs to ~/Applications, then opens it
```

To update later: `git pull && ./scripts/install.sh`.

Optional, recommended: run `./scripts/make-local-signing-cert.sh` once before installing. It
creates a free signing certificate on your Mac (no Apple account), so macOS remembers the
permissions you give (Calendar, Music) across updates instead of asking again each time.

## Using it

1. **Add widgets**: click one on the left, or drag it onto the island. Drag tiles to move them;
   drag the corner handle to resize. Option + arrow keys nudge the selected tile.
2. **Check every size** with the switcher above the island, or click **Make other sizes** to
   build Compact, Medium and Wings from your Large design.
3. **Choose when it shows** under *Shows in the notch* (right panel when no tile is selected).
4. **Publish.** Your island now lives in the notch. Hover over the notch for the Large design
   and the focus timer (15, 25 or 50 minutes). Publish also turns on **Open at Login**, so the
   island comes back after a restart (the app opens quietly, without the editor window). Turn
   it off in the menu bar item and Publish leaves it off.

Close the editor window and the island keeps running. The menu bar item (top right) has the
timer, **Open Notch Studio**, **Stop Showing This Island**, **Open at Login**, and **Quit**.
The editor's **Island** menu has the timer, **Stop Showing This Island** and **Open at Login**
too, for when a full menu bar hides the item behind the notch.

Widgets: Focus timer, Word goal (counts today's words in a document you pick), Now playing
(Spotify and Apple Music, with play, pause and skip) and Next meeting (from Calendar). Each
shows real data once you allow its access at Publish. More widgets are planned.

## Develop

| Task | Command |
| --- | --- |
| Run all tests | `./scripts/test.sh` |
| Lint | `./scripts/lint.sh` |
| Build and open | `./scripts/build-app.sh --run` |
| CPU and memory check | `./scripts/perf-check.sh` |
| Redraw the app icon | `./scripts/make-icon.sh` |
| Make the download (.dmg) | `./scripts/make-release.sh` |
| Redraw website pictures and the film | `./scripts/make-launch-assets.sh` |

Want to help? See [CONTRIBUTING.md](CONTRIBUTING.md). Rules for contributors (human or AI) are
in [AGENTS.md](AGENTS.md); the plan and island file
format are in [docs/PLAN.md](docs/PLAN.md). The original mockup is in [reference/](reference/).

## What's next

Claude Code and Codex usage, Battery and Clock widgets are next (1.1), then more offline widgets,
themes and easier installs. See the [roadmap](ROADMAP.md), and
[share your idea](https://github.com/Dark-Shaun/NotchStudio/discussions).

## License

MIT. See [LICENSE](LICENSE).
