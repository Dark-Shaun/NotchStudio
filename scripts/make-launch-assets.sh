#!/usr/bin/env bash
# Redraws the website's pictures and the launch video from the app's real views.
# Run after visual changes to the island or editor, then review site/assets before committing.
# Usage: ./scripts/make-launch-assets.sh [--stills-only]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
swift build -c release --package-path marketing
renderer="$(swift build -c release --package-path marketing --show-bin-path)/LaunchRenderer"
"$renderer" stills site/assets/img
if [[ "${1:-}" != "--stills-only" ]]; then
  "$renderer" video site/assets/launch.mp4
fi
