#!/usr/bin/env bash
# Runs the Notch Studio tests from the command line.
# Works with full Xcode or with Command Line Tools only (which need explicit
# search paths for the Swift Testing framework).
set -euo pipefail

cd "$(dirname "$0")/.."

developer_dir="$(xcode-select -p)"
extra_flags=()
if [[ "$developer_dir" == *CommandLineTools* ]]; then
  frameworks="$developer_dir/Library/Developer/Frameworks"
  libs="$developer_dir/Library/Developer/usr/lib"
  extra_flags=(
    -Xswiftc -F"$frameworks"
    -Xlinker -F"$frameworks"
    -Xlinker -rpath -Xlinker "$frameworks"
    -Xlinker -rpath -Xlinker "$libs"
  )
fi

swift test "${extra_flags[@]}" "$@"
