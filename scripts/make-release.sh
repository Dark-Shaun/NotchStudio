#!/usr/bin/env bash
# Builds the download: build/NotchStudio-<version>.dmg with the app (Apple Silicon + Intel),
# an Applications shortcut and a "How to open" note, plus its SHA-256 checksum.
# The app is signed ad hoc (no Apple Developer account), so macOS asks people to confirm it
# once in System Settings; the note and the README explain how.
# Usage: ./scripts/make-release.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
"$root/scripts/build-app.sh" --universal --adhoc

app="$root/build/Notch Studio.app"
# Never ship the builder's home folder (it holds their macOS user name) inside the app.
if LC_ALL=C grep -aq "/Users/" "$app/Contents/MacOS/NotchStudio"; then
  echo "The app contains a /Users/ path; release builds must be stripped (see build-app.sh)." >&2
  exit 1
fi
version="$(/usr/libexec/PlistBuddy -c 'Print CFBundleShortVersionString' "$app/Contents/Info.plist")"
dmg="$root/build/NotchStudio-$version.dmg"

# Assemble outside iCloud-synced folders, like build-app.sh.
staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
folder="$staging/Notch Studio"
mkdir -p "$folder"
ditto --noextattr --norsrc "$app" "$folder/Notch Studio.app"
ln -s /Applications "$folder/Applications"
cat > "$folder/How to open Notch Studio.txt" <<'NOTE'
How to open Notch Studio
========================

1. Drag "Notch Studio" onto the Applications folder.
2. Open Applications and double-click Notch Studio.
   macOS says it can't check the app for malicious software. Click "Done" (or "Cancel").
   (Notch Studio is free and isn't registered with Apple, so macOS asks you to confirm it once.)
3. Open System Settings > Privacy & Security, scroll down, and click "Open Anyway"
   next to "Notch Studio was blocked". Confirm with your password or Touch ID.
4. Notch Studio opens. From now on it opens normally.

Notch Studio needs macOS 14 or newer and works on Apple Silicon and Intel Macs.
Everything stays on your Mac: no account, no internet.
NOTE

rm -f "$dmg" "$dmg.sha256"
hdiutil create -quiet -volname "Notch Studio $version" -srcfolder "$folder" -format UDZO -ov "$dmg"
(cd "$root/build" && shasum -a 256 "$(basename "$dmg")" > "$(basename "$dmg").sha256")
echo "Built $dmg"
cat "$dmg.sha256"
