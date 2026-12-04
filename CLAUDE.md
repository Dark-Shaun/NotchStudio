# CLAUDE.md

@AGENTS.md

Everything in `AGENTS.md` applies. This file only adds Claude Code specifics.

## Claude Code specifics

- **Start every task** by re-reading the parts of `AGENTS.md` and `docs/PLAN.md` that matter for
  it (format rules §4.2 for anything touching `IslandKit`, performance §4.3 for anything visual).
- **Run before you report:** `./scripts/test.sh` and `./scripts/lint.sh`. Paste the real
  pass/fail line into your summary. Don't paraphrase it.
- **This Mac has Command Line Tools, not full Xcode.** Everything builds with SwiftPM and the
  scripts. If something truly needs Xcode, say so instead of guessing.
- **Look at what you build.** For visual changes, open the snapshot PNGs or a screenshot of the
  running app and describe what you saw. "Tests pass" is not "it looks right".
- **The owner writes informally.** Reply in plain language: what's done, what's checked, what isn't.
- **Keep the task list current.** One step in progress at a time.
- **Don't commit or push** unless asked, and never change the GitHub repo's visibility.
