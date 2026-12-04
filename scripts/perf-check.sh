#!/usr/bin/env bash
# Launches the release app, lets it settle, then samples idle CPU and memory.
# Budget (docs/PLAN.md): idle CPU average < 1 %, memory footprint < 120 MB.
# Memory is the physical footprint (what Activity Monitor shows), not RSS: RSS also counts
# shared system libraries and overstates the app's own use by ~2x.
# Usage: ./scripts/perf-check.sh [seconds-to-sample]
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
samples="${1:-10}"
cpu_limit="1.0"
rss_limit_mb=120

"$root/scripts/build-app.sh" --run >/dev/null
sleep 4 # let launch work finish before measuring idle
pid="$(pgrep -x NotchStudio | head -1)"
[[ -n "$pid" ]] || { echo "FAIL: app is not running"; exit 1; }

total=0
for _ in $(seq "$samples"); do
  cpu="$(ps -o %cpu= -p "$pid" | tr -d ' ')"
  total="$(echo "$total + $cpu" | bc -l)"
  sleep 1
done
avg_cpu="$(echo "scale=2; $total / $samples" | bc -l)"
rss_mb="$(footprint -p "$pid" | awk '/phys_footprint:/ {print int($2)}')"
binary_kb="$(( $(stat -f %z "$root/build/Notch Studio.app/Contents/MacOS/NotchStudio") / 1024 ))"

echo "Idle CPU average: ${avg_cpu} % (limit ${cpu_limit} %)"
echo "Memory footprint: ${rss_mb} MB (limit ${rss_limit_mb} MB)"
echo "Binary size:      ${binary_kb} KB"

status=0
(( $(echo "$avg_cpu < $cpu_limit" | bc -l) )) || { echo "FAIL: idle CPU over budget"; status=1; }
(( rss_mb < rss_limit_mb )) || { echo "FAIL: memory over budget"; status=1; }
[[ "$status" == 0 ]] && echo "Perf OK"
exit "$status"
