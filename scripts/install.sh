#!/usr/bin/env bash
# Builds Notch Studio from source and installs it in ~/Applications.
# Apps built on your own Mac aren't marked "downloaded", so macOS opens them without the
# "unidentified developer" warning. No Apple Developer account is needed.
# Usage: ./scripts/install.sh
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dest="$HOME/Applications"
app_name="Notch Studio.app"

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Apple's Command Line Tools are needed. Install them with: xcode-select --install"
  exit 1
fi
swift_version="$(swift --version 2>/dev/null | sed -n 's/.*Swift version \([0-9]*\).*/\1/p' | head -1)"
if [[ -z "$swift_version" || "$swift_version" -lt 6 ]]; then
  echo "Swift 6 or newer is needed (found: ${swift_version:-none}). Update Xcode or the Command Line Tools."
  exit 1
fi
if [[ "$(sw_vers -productVersion | cut -d. -f1)" -lt 14 ]]; then
  echo "Notch Studio needs macOS 14 or newer."
  exit 1
fi

echo "Building Notch Studio (this takes about a minute the first time)..."
"$root/scripts/build-app.sh" >/dev/null

mkdir -p "$dest"
# Quit a running copy and wait until it has fully exited; opening the new copy while the old
# one is still closing makes macOS refuse to open it (error -600).
pkill -x NotchStudio 2>/dev/null || true
for _ in $(seq 50); do pgrep -x NotchStudio >/dev/null || break; sleep 0.1; done
rm -rf "${dest:?}/$app_name"
ditto --noextattr --norsrc "$root/build/$app_name" "$dest/$app_name"
codesign --verify --strict "$dest/$app_name"
echo "Installed: $dest/$app_name"
open "$dest/$app_name" || { sleep 1; open "$dest/$app_name"; }
