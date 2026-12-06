#!/bin/bash
# Build dist/Chronobar.app from a release build, and dist/Chronobar-<version>.zip.
#
# - Universal (Apple silicon + Intel) when the toolchain can build both; otherwise this Mac's
#   architecture only, and it says so. The Command Line Tools cannot do `swift build --arch a --arch b`
#   (that needs Xcode), so each architecture is built on its own and joined with lipo.
# - The icon is made from the PNGs in Chronobar/Assets.xcassets/AppIcon.appiconset with iconutil.
# - Signed ad hoc, with scripts/Chronobar.entitlements: App Sandbox on, nothing else (no network).
set -euo pipefail

cd "$(dirname "$0")/.."

VERSION="2.0.0"
BUILD_NUMBER="1"
BUNDLE_ID="com.chronobar.app"
MIN_MACOS="13.5"
APP_NAME="Chronobar"

DIST="dist"
APP="$DIST/$APP_NAME.app"
ZIP="$DIST/$APP_NAME-$VERSION.zip"
ICON_SOURCE="Chronobar/Assets.xcassets/AppIcon.appiconset"
ENTITLEMENTS="scripts/Chronobar.entitlements"

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

host_arch="$(uname -m)"
case "$host_arch" in
  arm64) other_arch="x86_64" ;;
  *)     other_arch="arm64" ;;
esac

# --- 1. Release builds -------------------------------------------------------------------------
# Prints the path of the built binary. Returns non-zero if the build failed. This is explicit because
# `set -e` does not apply inside $( ), so without it a failed build would fall through to the echo
# and an old binary from an earlier build could be packaged.
build_arch() {
  local arch="$1"
  local binary=".build/release-$arch/$arch-apple-macosx/release/$APP_NAME"
  rm -f "$binary"
  swift build -c release --triple "$arch-apple-macosx$MIN_MACOS" --scratch-path ".build/release-$arch" >&2 || return 1
  [ -x "$binary" ] || return 1
  echo "$binary"
}

echo "==> Building for $host_arch"
binaries=("$(build_arch "$host_arch")")

echo "==> Building for $other_arch"
if other_binary="$(build_arch "$other_arch")"; then
  binaries+=("$other_binary")
  archs="arm64 x86_64"
else
  echo "warning: could not build for $other_arch with this toolchain. The app is $host_arch only." >&2
  archs="$host_arch"
fi

# --- 2. Bundle ---------------------------------------------------------------------------------
echo "==> Making $APP"
rm -rf "$APP" "$ZIP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

if [ "${#binaries[@]}" -gt 1 ]; then
  lipo -create "${binaries[@]}" -output "$APP/Contents/MacOS/$APP_NAME"
else
  cp "${binaries[0]}" "$APP/Contents/MacOS/$APP_NAME"
fi

cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>CFBundleDevelopmentRegion</key>
	<string>en</string>
	<key>CFBundleDisplayName</key>
	<string>$APP_NAME</string>
	<key>CFBundleExecutable</key>
	<string>$APP_NAME</string>
	<key>CFBundleIconFile</key>
	<string>AppIcon</string>
	<key>CFBundleIdentifier</key>
	<string>$BUNDLE_ID</string>
	<key>CFBundleInfoDictionaryVersion</key>
	<string>6.0</string>
	<key>CFBundleName</key>
	<string>$APP_NAME</string>
	<key>CFBundlePackageType</key>
	<string>APPL</string>
	<key>CFBundleShortVersionString</key>
	<string>$VERSION</string>
	<key>CFBundleVersion</key>
	<string>$BUILD_NUMBER</string>
	<key>LSMinimumSystemVersion</key>
	<string>$MIN_MACOS</string>
	<key>LSUIElement</key>
	<true/>
	<key>NSHighResolutionCapable</key>
	<true/>
	<key>NSPrincipalClass</key>
	<string>NSApplication</string>
</dict>
</plist>
PLIST
plutil -lint "$APP/Contents/Info.plist" >/dev/null

# --- 3. Icon -----------------------------------------------------------------------------------
echo "==> Making AppIcon.icns"
iconset="$work/AppIcon.iconset"
mkdir -p "$iconset"
# iconset name <- appiconset file
while read -r name file; do
  [ -f "$ICON_SOURCE/$file" ] || { echo "error: missing $ICON_SOURCE/$file" >&2; exit 1; }
  cp "$ICON_SOURCE/$file" "$iconset/$name"
done <<'MAP'
icon_16x16.png icon_16.png
icon_16x16@2x.png icon_32.png
icon_32x32.png icon_32.png
icon_32x32@2x.png icon_64.png
icon_128x128.png icon_128.png
icon_128x128@2x.png icon_256.png
icon_256x256.png icon_256.png
icon_256x256@2x.png icon_512.png
icon_512x512.png icon_512.png
icon_512x512@2x.png icon_1024.png
MAP
iconutil -c icns "$iconset" -o "$APP/Contents/Resources/AppIcon.icns"

# --- 4. Sign (ad hoc) and zip --------------------------------------------------------------------
echo "==> Signing ad hoc with $ENTITLEMENTS"
codesign --force --sign - --entitlements "$ENTITLEMENTS" "$APP"

echo "==> Making $ZIP"
ditto -c -k --keepParent --norsrc --noextattr "$APP" "$ZIP"

echo
echo "Built $APP ($archs), version $VERSION ($BUILD_NUMBER)"
echo "Zipped $ZIP"
