#!/usr/bin/env bash
# Lints all Swift sources with swift-format. Any finding fails the script.
set -euo pipefail
root="$(cd "$(dirname "$0")/.." && pwd)"
swift format lint --strict --recursive --configuration "$root/.swift-format" \
  "$root/Sources" "$root/Tests" "$root/Package.swift" "$root/marketing/Sources" "$root/marketing/Package.swift"
echo "Lint OK"
