#!/bin/bash
# Write PNG screenshots of the menu bar panel and the settings views to docs/screenshots/,
# in light and dark. They are drawn with SwiftUI's ImageRenderer, so no screen recording
# permission is needed. Any extra arguments go to scripts/test.sh.
set -euo pipefail

cd "$(dirname "$0")/.."

SNAPSHOTS=1 scripts/test.sh --filter SnapshotTests "$@"

echo
echo "Screenshots in docs/screenshots/:"
ls -l docs/screenshots/*.png
