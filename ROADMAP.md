# Roadmap

Where Notch Studio is going. It changes with what people ask for, so
[share your idea](https://github.com/Dark-Shaun/NotchStudio/discussions).

**How updates ship:** progress lands on GitHub almost every day. A new download comes out every
week or two, bundling the changes. Until the app is registered with Apple, every new download
needs **Open Anyway** once more, so we don't ship a version every day.

## Shipped

- **1.0** (December 2026): the editor, four island sizes, Publish to the notch, and four widgets:
  Focus timer, Now playing, Next meeting and Word goal.

## Next: 1.1 (in progress)

New widgets:

- **Claude Code usage**: tokens used today and in the current 5-hour window, read from the logs
  Claude Code keeps on your Mac.
- **Codex usage**: how much of your 5-hour and weekly limits you've used, and when they reset,
  read from the logs Codex keeps on your Mac.
- **Battery**: charge level and whether it's charging.
- **Clock**: the time and date, in the notch.

Both usage widgets read only the one folder you pick, never send anything anywhere, and work
with the internet off.

## Then: 1.2

- More widgets that need no internet: **world clock**, **Reminders** (today's to-dos),
  **CPU and memory**, a **countdown** to a date, and **focus stats** (sessions and streak).
- More ready-made island designs to start from.

## Then: 1.3

- Colour themes and gradients for islands.
- A keyboard shortcut to open the island.
- Share islands: post your `.island` file in Discussions and others can open it in one click.

## Later

- **Homebrew**: `brew install --cask` for easy installs and updates.
- **Registered with Apple** (notarized), so downloads open without the warning. This needs a
  paid Apple Developer account.
- **Design by chatting**: describe the island you want and Notch Studio lays it out. It needs
  the internet, so it would always be opt-in.

## Never

No accounts, ads, tracking or analytics, and no internet access unless you turn on a feature
that clearly needs it.
