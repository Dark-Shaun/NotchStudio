#!/usr/bin/env bash
# Regenerates Config/AppIcon.icns from scripts/make-icon.swift.
# Only needed after changing the icon drawing; the build uses the committed .icns.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

swift "$root/scripts/make-icon.swift" "$work/AppIcon.iconset"
iconutil --convert icns --output "$root/Config/AppIcon.icns" "$work/AppIcon.iconset"
echo "Wrote Config/AppIcon.icns"
