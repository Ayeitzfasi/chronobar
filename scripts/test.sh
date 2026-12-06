#!/bin/bash
# Run the Chronobar tests. Extra arguments go to `swift test`, for example:
#   scripts/test.sh --filter AppStateTests
# Exits non-zero if any test fails.
#
# With only the Command Line Tools installed, Swift Testing's frameworks are not on the
# default search paths, so this adds them. With Xcode selected, it runs plain `swift test`.
set -euo pipefail

cd "$(dirname "$0")/.."

dev_dir="$(xcode-select -p)"
extra=()

case "$dev_dir" in
  */CommandLineTools)
    frameworks="$dev_dir/Library/Developer/Frameworks"
    libs="$dev_dir/Library/Developer/usr/lib"
    extra=(
      -Xswiftc -F -Xswiftc "$frameworks"
      -Xlinker -F -Xlinker "$frameworks"
      -Xlinker -rpath -Xlinker "$frameworks"
      -Xlinker -rpath -Xlinker "$libs"
    )
    ;;
esac

exec swift test ${extra[@]+"${extra[@]}"} "$@"
