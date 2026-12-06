#!/bin/bash
# Write PNG screenshots of the menu bar panel and the settings views to docs/screenshots/,
# in light and dark. Each view is drawn in an NSHostingView in an offscreen window, so the real
# controls draw (ImageRenderer shows them as placeholders), nothing appears on screen, and no
# screen recording permission is needed. It needs a logged-in GUI session. Any extra arguments
# go to scripts/test.sh.
set -euo pipefail

cd "$(dirname "$0")/.."

SNAPSHOTS=1 scripts/test.sh --filter SnapshotTests "$@"

echo
echo "Screenshots in docs/screenshots/:"
ls -l docs/screenshots/*.png
