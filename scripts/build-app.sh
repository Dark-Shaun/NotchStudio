#!/usr/bin/env bash
# Builds an ad-hoc-signed "build/Notch Studio.app" with SwiftPM (no full Xcode needed).
# --universal builds one app for Apple Silicon and Intel; --adhoc skips the local certificate
# (downloads are signed ad hoc; see scripts/make-release.sh).
# Usage: ./scripts/build-app.sh [--debug] [--run] [--universal] [--adhoc]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
config="release"
run=0
universal=0
adhoc=0
for arg in "$@"; do
  case "$arg" in
    --debug) config="debug" ;;
    --run) run=1 ;;
    --universal) universal=1 ;;
    --adhoc) adhoc=1 ;;
    *) echo "Unknown option: $arg" >&2; exit 2 ;;
  esac
done

cd "$root"
final="$root/build/Notch Studio.app"
# Assemble and sign outside the project: folders synced by iCloud (like ~/Documents) keep
# adding file tags during signing, which makes codesign fail ("detritus not allowed").
staging="$(mktemp -d)"
trap 'rm -rf "$staging"' EXIT
app="$staging/Notch Studio.app"

mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
if [[ "$universal" == 1 ]]; then
  # SwiftPM's multi-arch build needs full Xcode, so build each architecture and join them.
  slices=()
  for arch in arm64 x86_64; do
    triple="$arch-apple-macosx14.0"
    swift build -c "$config" --product NotchStudio --triple "$triple"
    slices+=("$(swift build -c "$config" --triple "$triple" --show-bin-path)/NotchStudio")
  done
  lipo -create "${slices[@]}" -output "$app/Contents/MacOS/NotchStudio"
else
  swift build -c "$config" --product NotchStudio
  cp "$(swift build -c "$config" --show-bin-path)/NotchStudio" "$app/Contents/MacOS/NotchStudio"
fi
# Release builds drop debug symbols: they hold build-folder paths (which include the builder's
# macOS user name) and make the app bigger. Debug builds keep them for crash logs.
if [[ "$config" == "release" ]]; then
  strip -S -x "$app/Contents/MacOS/NotchStudio"
fi
# The app icon, drawn by scripts/make-icon.swift (rerun scripts/make-icon.sh after changing it).
cp "$root/Config/AppIcon.icns" "$app/Contents/Resources/AppIcon.icns"

cat > "$app/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleExecutable</key><string>NotchStudio</string>
  <key>CFBundleIdentifier</key><string>com.notchstudio.NotchStudio</string>
  <key>CFBundleName</key><string>Notch Studio</string>
  <key>CFBundleDisplayName</key><string>Notch Studio</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundleShortVersionString</key><string>1.0.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>LSApplicationCategoryType</key><string>public.app-category.graphics-design</string>
  <key>NSHighResolutionCapable</key><true/>
  <key>NSCalendarsFullAccessUsageDescription</key><string>Notch Studio shows your next meeting in the notch. Meeting details stay on your Mac.</string>
  <key>NSCalendarsUsageDescription</key><string>Notch Studio shows your next meeting in the notch. Meeting details stay on your Mac.</string>
  <key>NSAppleEventsUsageDescription</key><string>Notch Studio uses this for the play, pause and skip buttons in your notch.</string>
  <key>CFBundleDocumentTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeName</key><string>Notch Studio Island</string>
      <key>CFBundleTypeRole</key><string>Editor</string>
      <key>LSHandlerRank</key><string>Owner</string>
      <key>LSItemContentTypes</key><array><string>com.notchstudio.island</string></array>
    </dict>
  </array>
  <key>UTExportedTypeDeclarations</key>
  <array>
    <dict>
      <key>UTTypeIdentifier</key><string>com.notchstudio.island</string>
      <key>UTTypeDescription</key><string>Notch Studio Island</string>
      <key>UTTypeConformsTo</key><array><string>public.json</string></array>
      <key>UTTypeTagSpecification</key>
      <dict><key>public.filename-extension</key><array><string>island</string></array></dict>
    </dict>
  </array>
</dict>
</plist>
PLIST

# Finder/iCloud extended attributes make codesign fail ("detritus not allowed").
xattr -cr "$app"
# Sign with the local certificate when it exists (scripts/make-local-signing-cert.sh): a stable
# identity lets macOS remember granted permissions across rebuilds. Otherwise sign ad hoc.
identity="-"
if [[ "$adhoc" == 0 ]] && security find-certificate -c "Notch Studio Local Signing" "$HOME/Library/Keychains/login.keychain-db" >/dev/null 2>&1; then
  identity="Notch Studio Local Signing"
fi
codesign --force --sign "$identity" --options runtime \
  --entitlements "$root/Config/NotchStudio.entitlements" "$app" 2>&1 | grep -v "replacing existing signature" || true
codesign --verify --strict "$app"
rm -rf "$final"
mkdir -p "$root/build"
# Copy without extended attributes so the signed bundle stays clean.
ditto --noextattr --norsrc "$app" "$final"
app="$final"
echo "Built $app ($config)"

if [[ "$run" == 1 ]]; then
  pkill -x NotchStudio 2>/dev/null || true
  for _ in $(seq 50); do pgrep -x NotchStudio >/dev/null || break; sleep 0.1; done
  open "$app" || { sleep 1; open "$app"; }
fi
