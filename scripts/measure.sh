#!/bin/bash
# Measure what Chronobar costs while it sits idle in the menu bar.
#
#   scripts/measure.sh [path-to-app]      default: dist/Chronobar.app
#
# It launches that app with `open -n`, finds its process by the full path of its binary, waits 10
# seconds for start-up to settle, then for 120 seconds samples CPU (ps -o %cpu=) and resident memory
# (ps -o rss=) every 5 seconds. At the end it reads the physical footprint (footprint -p) and the idle
# wake-ups (top -l 2 -s 5 -pid <pid> -stats pid,cpu,idlew). It prints the average CPU, the peak
# footprint in MB and the wake-ups per second, then quits the one process it started.
#
# It never touches a Chronobar it did not start, such as the one in /Applications: it picks out its own
# process as the one that was not running before `open -n`, and quits that PID only. It will not run if
# another process is already running the same binary, because it could not tell the two apart.
#
# Leave the panel and the settings window closed while it runs, or the numbers are not "idle".
# `ps -o %cpu` on macOS is the average over the process's whole life, so it includes the start-up burst.
# The "CPU over the last 5 s" line from top is the instantaneous figure and is the better idle number.
set -euo pipefail

SETTLE_SECONDS=10
SAMPLE_SECONDS=120
SAMPLE_INTERVAL=5

cd "$(dirname "$0")/.."

app_arg="${1:-dist/Chronobar.app}"
[ -d "$app_arg" ] || { echo "error: $app_arg is not an app bundle. Run scripts/build-app.sh first." >&2; exit 1; }
app="$(cd "$app_arg" && pwd -P)"

executable="$(plutil -extract CFBundleExecutable raw -o - "$app/Contents/Info.plist")"
binary="$app/Contents/MacOS/$executable"
[ -x "$binary" ] || { echo "error: $binary is not executable." >&2; exit 1; }

work="$(mktemp -d)"
pid=""

# Process ids whose command is exactly this binary, one per line. The command of an app opened with
# `open` is just the path of its binary, so this matches the full path and nothing else (a Chronobar in
# /Applications has a different path).
pids_running_binary() {
  ps -axo pid=,command= | awk -v bin="$binary" '
    { pid = $1; sub(/^[ \t]*[0-9]+[ \t]+/, ""); if ($0 == bin) print pid }'
}

# Quits only the process this script started.
quit_launched() {
  # Checks the pid still belongs to the binary this script started, so a pid the system has reused
  # for something else, after the app quit on its own, is never signalled.
  if [ -n "$pid" ] && [ "$(ps -o command= -p "$pid" 2>/dev/null)" = "$binary" ]; then
    kill -TERM "$pid" 2>/dev/null || true
    for _ in 1 2 3 4 5 6 7 8 9 10; do
      kill -0 "$pid" 2>/dev/null || break
      sleep 0.5
    done
  fi
}
cleanup() {
  quit_launched
  rm -rf "$work"
}
trap cleanup EXIT

already="$(pids_running_binary)"
if [ -n "$already" ]; then
  echo "error: $binary is already running (pid $(echo $already)). Quit it first; this script only measures an app it started itself." >&2
  exit 1
fi

echo "==> Launching $app"
open -n "$app"

for _ in $(seq 1 40); do
  pid="$(pids_running_binary | head -n 1)"
  [ -n "$pid" ] && break
  sleep 0.25
done
[ -n "$pid" ] || { echo "error: the app did not start." >&2; exit 1; }
echo "    pid $pid ($binary)"

echo "==> Waiting ${SETTLE_SECONDS}s for start-up to settle"
sleep "$SETTLE_SECONDS"

# top's idle wake-up count for one sample is the total since the process started. Reading it at the
# start and the end of the window gives the wake-ups across the whole 120 s, which a single 5 s
# reading cannot: a timer that fires every 30 s lands in only one 5 s reading in six.
idle_wakeups_total() {
  top -l 1 -pid "$pid" -stats pid,idlew 2>/dev/null | awk -v p="$pid" '$1 == p { print $2 }'
}
idlew_start="$(idle_wakeups_total)"

# CPU seconds the process has used so far, from ps's "M:SS.cc" or "H:MM:SS.cc". The difference between the
# start and the end of the window, over its length, is the average CPU with no decay or rounding to a
# tenth of a percent, so it is the figure to trust at these tiny values.
cpu_seconds() {
  ps -o time= -p "$pid" | awk '{ n = split($1, t, ":"); s = 0; for (i = 1; i <= n; i++) s = s * 60 + t[i]; printf "%.2f", s }'
}
cpu_start="$(cpu_seconds)"

samples=$((SAMPLE_SECONDS / SAMPLE_INTERVAL))
echo "==> Sampling every ${SAMPLE_INTERVAL}s for ${SAMPLE_SECONDS}s ($samples samples)"
printf '    %-4s %7s %10s\n' "#" "CPU %" "RSS MB"
cpu_sum=0
rss_peak_kb=0
taken=0
for i in $(seq 1 "$samples"); do
  kill -0 "$pid" 2>/dev/null || { echo "error: the app quit while it was being measured." >&2; exit 1; }
  cpu="$(ps -o %cpu= -p "$pid" | tr -d ' ')"
  rss_kb="$(ps -o rss= -p "$pid" | tr -d ' ')"
  printf '    %-4s %7s %10s\n' "$i" "$cpu" "$((rss_kb / 1024))"
  cpu_sum="$(awk -v a="$cpu_sum" -v b="$cpu" 'BEGIN { printf "%.4f", a + b }')"
  [ "$rss_kb" -gt "$rss_peak_kb" ] && rss_peak_kb="$rss_kb"
  taken=$((taken + 1))
  [ "$i" -lt "$samples" ] && sleep "$SAMPLE_INTERVAL"
done
avg_cpu="$(awk -v s="$cpu_sum" -v n="$taken" 'BEGIN { printf "%.2f", s / n }')"
cpu_end="$(cpu_seconds)"
cpu_window="$(awk -v a="$cpu_start" -v b="$cpu_end" -v w="$SAMPLE_SECONDS" 'BEGIN { printf "%.3f", (b - a) / w * 100 }')"
idlew_end="$(idle_wakeups_total)"
window_wakeups="n/a"
if [ -n "$idlew_start" ] && [ -n "$idlew_end" ]; then
  window_wakeups="$((idlew_end - idlew_start))"
fi

echo "==> Reading the physical footprint"
footprint -p "$pid" --json "$work/footprint.json" >/dev/null 2>&1 || true
footprint_mb="n/a"
peak_footprint_mb="n/a"
if [ -s "$work/footprint.json" ]; then
  bytes="$(plutil -extract "processes.0.footprint" raw -o - "$work/footprint.json" 2>/dev/null || true)"
  peak_bytes="$(plutil -extract "processes.0.auxiliary.phys_footprint_peak" raw -o - "$work/footprint.json" 2>/dev/null || true)"
  [ -n "$bytes" ] && footprint_mb="$(awk -v b="$bytes" 'BEGIN { printf "%.1f", b / 1048576 }')"
  [ -n "$peak_bytes" ] && peak_footprint_mb="$(awk -v b="$peak_bytes" 'BEGIN { printf "%.1f", b / 1048576 }')"
fi
if [ "$footprint_mb" != "n/a" ] && [ "$peak_footprint_mb" != "n/a" ]; then
  # The peak is never below what the footprint is now.
  peak_footprint_mb="$(awk -v a="$footprint_mb" -v b="$peak_footprint_mb" 'BEGIN { printf "%.1f", (a > b ? a : b) }')"
fi

echo "==> Reading idle wake-ups and CPU (top, two samples 5 s apart)"
top -l 2 -s 5 -pid "$pid" -stats pid,cpu,idlew > "$work/top.txt" 2>&1 || true
# The last line is the second sample, which covers the 5 seconds between the two.
top_line="$(awk -v p="$pid" '$1 == p { line = $0 } END { print line }' "$work/top.txt")"
top_cpu="$(echo "$top_line" | awk '{ print $2 }')"
wakeups_per_second="$(echo "$top_line" | awk '{ print $3 }')"
[ -n "$top_cpu" ] || top_cpu="n/a"
[ -n "$wakeups_per_second" ] || wakeups_per_second="n/a"

echo
echo "Results for $binary"
echo "  Average CPU (ps, $taken samples over ${SAMPLE_SECONDS}s):  ${avg_cpu}%"
echo "  Average CPU from CPU time used in the window: ${cpu_window}% (${cpu_start}s to ${cpu_end}s)"
echo "  CPU over the last 5 s (top):                  ${top_cpu}%"
echo "  Peak footprint:                               ${peak_footprint_mb} MB (now ${footprint_mb} MB)"
echo "  Peak resident memory (ps rss):                $((rss_peak_kb / 1024)) MB"
echo "  Idle wake-ups, top's second sample (a running total, not a rate): ${wakeups_per_second}"
echo "  Idle wake-ups in the ${SAMPLE_SECONDS} s window (top):        ${window_wakeups} ($(awk -v w="$window_wakeups" -v s="$SAMPLE_SECONDS" 'BEGIN { if (w == "n/a") print "n/a"; else printf "%.3f per second", w / s }'))"
echo "  Targets: CPU <= 0.1%, footprint <= 60 MB, wake-ups at most 1 per minute (0.017 per second)."

echo
echo "==> Quitting pid $pid"
quit_launched
if kill -0 "$pid" 2>/dev/null; then
  echo "warning: pid $pid is still running. Quit it by hand." >&2
fi
