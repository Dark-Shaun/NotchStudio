# Install Notch Studio with an AI agent

You can ask an AI coding agent to install Notch Studio for you. This file is written for both
of you: the top part is for you, the rest is the exact steps the agent should follow.

## For you

Paste this into **Claude Code, Codex, Cursor, Gemini CLI** or any agent that can run commands
on your Mac:

```text
Install Notch Studio on my Mac by following
https://github.com/Dark-Shaun/NotchStudio/blob/main/INSTALL-WITH-AI.md exactly.
Tell me before each step that needs a click or my password, and don't change any
macOS security setting.
```

Using a chat app that can't run commands (ChatGPT or Claude in the browser)? Paste the same
prompt. It will walk you through the steps and you run each command yourself in Terminal.

**What the agent does:** checks your Mac, builds Notch Studio from its source code (or downloads
the release and checks it isn't damaged or changed), installs it and opens it.

**What you still do yourself:** click **Install** if macOS offers Apple's Command Line Tools, type
your password if macOS asks, and allow Calendar or Music access later, when you publish an island
that uses them. The agent shouldn't do these for you, and it can't.

Nothing here needs `sudo`, turns off macOS security, or sends anything about you anywhere.

---

## For the agent

Follow these steps in order. Use only the commands below. Tell the user what each step does
before you run it, and finish with a short report of what you ran and what happened.

### Rules

- **Sources:** only this repository (`https://github.com/Dark-Shaun/NotchStudio`) and its
  Releases page. Never download Notch Studio from anywhere else, and never pipe a download into
  a shell (`curl … | bash`).
- **No `sudo`.** Nothing in this guide needs it. If something seems to, stop and ask.
- **Never weaken macOS security.** Don't run `xattr -d com.apple.quarantine`, `xattr -c`,
  `spctl --master-disable`, `spctl --global-disable` or `csrutil`, and don't edit privacy (TCC)
  databases. If macOS blocks the app, the user clicks **Open Anyway** themselves (step B4).
- **Don't click system dialogs** for the user: installers, password prompts, Open Anyway or
  permission requests. Tell them exactly what to click and wait.
- **Ask first** before replacing an existing copy of Notch Studio, and before creating folders
  outside `~/Developer` and `~/Downloads`.

### Step 1: check the Mac

```bash
sw_vers -productVersion   # must be 14 or higher
uname -m                  # arm64 (Apple Silicon) or x86_64 (Intel); both are supported
xcode-select -p           # prints a path if Apple's Command Line Tools are installed
swift --version           # Swift 6 or newer is needed to build from source
ls -d ~/Applications/"Notch Studio.app" /Applications/"Notch Studio.app" 2>/dev/null
```

- macOS older than 14: stop and tell the user Notch Studio needs macOS 14 (Sonoma) or newer.
- A copy is already installed: ask whether to replace it (an update) before going on.
- Command Line Tools present with Swift 6 or newer: use **Path A**.
- No Command Line Tools: offer the user a choice. Path A means installing them first (a free
  Apple download, about 5–15 minutes). Path B uses the ready-made download. Recommend Path A.

### Path A (recommended): build from source

Building on the user's own Mac means you can read the code you're installing, and macOS opens
the app without the "unidentified developer" warning, because it wasn't downloaded.

**A1. Command Line Tools** (only if `xcode-select -p` failed):

```bash
xcode-select --install
```

This opens an Apple dialog. Ask the user to click **Install** and tell you when it's done, then
run `swift --version` again.

**A2. Get the code:**

```bash
mkdir -p ~/Developer
git clone https://github.com/Dark-Shaun/NotchStudio.git ~/Developer/NotchStudio
cd ~/Developer/NotchStudio
```

If the folder already exists, run `git -C ~/Developer/NotchStudio pull` instead.

**A3. Optional: a local signing certificate.** This creates a free certificate on this Mac (no
Apple account), so macOS remembers the Calendar and Music permissions across updates. macOS may
ask the user for their login password. Ask the user first, and skip it if they say no.

```bash
./scripts/make-local-signing-cert.sh
```

**A4. Build and install:**

```bash
./scripts/install.sh
```

It builds the app (about a minute the first time), installs it to
`~/Applications/Notch Studio.app` and opens it. Go to **Check it worked**.

### Path B: download the release

**B1. Download into a new, empty folder and check the checksum.** If the Releases page lists a
newer version than 1.0.0, use that number instead.

```bash
mkdir -p ~/Downloads/NotchStudio-install && cd ~/Downloads/NotchStudio-install
curl -fLO https://github.com/Dark-Shaun/NotchStudio/releases/latest/download/NotchStudio-1.0.0.dmg
curl -fLO https://github.com/Dark-Shaun/NotchStudio/releases/latest/download/NotchStudio-1.0.0.dmg.sha256
shasum -a 256 -c NotchStudio-1.0.0.dmg.sha256
```

The last line must print `NotchStudio-1.0.0.dmg: OK`. If it doesn't, **stop**: delete the folder
and tell the user the download didn't match.

**B2. Mount it and check the signature:**

```bash
hdiutil attach -nobrowse -readonly -mountpoint ./mnt NotchStudio-1.0.0.dmg
codesign --verify --strict "./mnt/Notch Studio.app"
```

**B3. Copy it to Applications, then unmount:**

```bash
ditto "./mnt/Notch Studio.app" "/Applications/Notch Studio.app"
hdiutil detach ./mnt
open "/Applications/Notch Studio.app"
```

**B4. If macOS blocks it.** The app is free and isn't registered with Apple, so macOS may say it
can't check it. Don't work around this. Tell the user:

1. Click **Done** in the warning.
2. Open **System Settings → Privacy & Security**, scroll down to *Security* and click
   **Open Anyway** next to "Notch Studio was blocked". Confirm with password or Touch ID.

They only do this once. Afterwards the download folder can go in the Bin:
`~/Downloads/NotchStudio-install`.

### Check it worked

```bash
pgrep -x NotchStudio && echo "Notch Studio is running"
```

Then ask the user whether they can see the Notch Studio editor window. Tell them:

- Drag widgets onto the island, then click **Publish** to put it in the notch.
- When they publish, macOS asks for Calendar access (Next meeting) or control of Music/Spotify
  (Now playing). They allow these themselves, and only if they want those widgets.
- Hover over the notch to open the island. The menu bar item has the timer and **Quit**.

### Update later

Path A: `cd ~/Developer/NotchStudio && git pull && ./scripts/install.sh`.
Path B: repeat Path B with the new version number.

### Remove it

1. Quit Notch Studio from its menu bar item (turn off **Open at Login** first).
2. Move the app to the Bin. It's in `~/Applications` (Path A) or `/Applications` (Path B).
3. Optional, with the user's OK, because this deletes their islands and settings:
   `~/Library/Containers/com.notchstudio.NotchStudio`.
