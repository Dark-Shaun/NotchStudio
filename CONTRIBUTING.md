# Contributing to Notch Studio

Thanks for helping. Bug reports, widget ideas, designs and code are all welcome.

## Report a bug or suggest an idea

- **Bug:** [open an issue](https://github.com/Dark-Shaun/NotchStudio/issues/new) with what you did,
  what you expected, what happened, your Mac model and your macOS version. A screenshot helps.
- **Idea or question:** start a [discussion](https://github.com/Dark-Shaun/NotchStudio/discussions).
  New widgets are the most requested thing, so tell us what you'd put in your notch and why.

## Contribute code

1. Read [AGENTS.md](AGENTS.md). It's the rulebook for everyone, human or AI: how the code is
   layered, the performance budget, and what "done" means. [docs/PLAN.md](docs/PLAN.md) has the
   plan and the island file format.
2. Build it: macOS 14 or newer and Apple's Command Line Tools (Swift 6+). Full Xcode isn't needed.
   ```bash
   ./scripts/test.sh            # all tests
   ./scripts/lint.sh            # formatting, must be clean
   ./scripts/build-app.sh --run # build and open the app
   ```
3. Make a branch (`feat/…`, `fix/…`, `chore/…`), keep the change small and focused, and write
   tests first for anything in `IslandKit`. Visual changes update the snapshot images; look at
   every one before committing.
4. Open a pull request saying what changed, how you checked it, and what you couldn't check.

A few rules matter most:

- **Light on the Mac.** Nothing runs when nothing changes: no timers or polling in the editor.
- **Private.** No network access, no analytics. Nothing leaves the user's Mac.
- **Never break old files.** Changes to the island format bump its version and add a migration.
- **Ask first** before adding a dependency, a permission or a new widget, so we can agree on it.

## Website and launch video

The website lives in [`site/`](site/). Its pictures and the launch video are drawn from the app's
real views by the small tool in [`marketing/`](marketing/): run `./scripts/make-launch-assets.sh`
after visual changes to the island or editor.

By contributing you agree that your contribution is licensed under the [MIT license](LICENSE).
