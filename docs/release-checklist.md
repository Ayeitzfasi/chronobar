# Chronobar release checklist

The steps for a public release of Chronobar, signed with a Developer ID and notarised by Apple, so it opens without the `xattr` workaround.

**Person-only.** A person (Fasi) runs every step on this page. No agent runs them: no agent merges into `prod`, signs, notarises, tags or publishes a release.

**Before the first release:** signing with a Developer ID needs membership of the paid [Apple Developer Program](https://developer.apple.com/programs/), and Zeroe's decision 12 says anything paid needs Fasi's yes. Get that yes before step 4. `prod` must also exist (Fasi creates it).

Commands were checked on 6 December 2026 against Apple's documentation (linked at each step) and the Command Line Tools' own help (`xcrun notarytool --help`, `xcrun stapler`, `man codesign`, `man hdiutil`, `man spctl`). In the commands, replace `NAME (TEAMID)` with the name and team ID on your Developer ID Application certificate.

## 1. Check the vendored Adhan library for security fixes

No dependency scanner watches code that is copied into the repo, so check it by hand before **every** release (security note 1 on PR #6).

- Open `Chronobar/Vendor/Adhan/VENDOR.md` and note the vendored commit (`2afede7` as of 2.0.0) and the source, <https://github.com/batoulapps/adhan-swift>.
- On GitHub, look at the [commits since that commit](https://github.com/batoulapps/adhan-swift/commits/main), the [releases](https://github.com/batoulapps/adhan-swift/releases) and the [security advisories](https://github.com/batoulapps/adhan-swift/security/advisories).
- If anything fixes a crash, a wrong time or a security problem, update the copy first, following "To update" in `VENDOR.md`, through its own pull request, and run `scripts/test.sh`.
- Write down what you checked and the date in the release notes.

## 2. Merge `main` into `prod`

Releases are built from `prod`. When everything for the release is merged to `main` and its checks pass:

```bash
git checkout prod
git pull
git merge --no-ff main
git push origin prod
```

## 3. Build and test from `prod`

```bash
scripts/test.sh          # every test passes
scripts/build-app.sh     # makes dist/Chronobar.app (version 2.0.0) and dist/Chronobar-2.0.0.zip
codesign --verify --deep --strict dist/Chronobar.app
codesign -d --entitlements - dist/Chronobar.app    # only com.apple.security.app-sandbox: no network
```

Check the version in `scripts/build-app.sh` (`VERSION`) and in the Xcode project (`MARKETING_VERSION`) match the release.

## 4. Sign with a Developer ID Application certificate

`scripts/build-app.sh` signs ad hoc. Sign again with your Developer ID Application identity, with the hardened runtime (`--options runtime`, which notarisation requires), a secure timestamp, and the same entitlements:

```bash
codesign --force --sign "Developer ID Application: NAME (TEAMID)" \
  --options runtime --timestamp \
  --entitlements scripts/Chronobar.entitlements \
  dist/Chronobar.app
codesign --verify --deep --strict --verbose=2 dist/Chronobar.app
codesign -d --entitlements - dist/Chronobar.app    # still only the App Sandbox
```

Apple: [Developer ID](https://developer.apple.com/developer-id/) · [Creating distribution-signed code for macOS](https://developer.apple.com/documentation/xcode/creating-distribution-signed-code-for-the-mac).

## 5. Notarise the app and staple it

Store your notary credentials in the keychain once (an app-specific password from your Apple Account):

```bash
xcrun notarytool store-credentials "chronobar-notary" \
  --apple-id "<Apple Account email>" --team-id TEAMID
```

Leave `--password` out: `notarytool` then asks for the app-specific password at a prompt, so it never sits in your shell history.

A zip can be notarised but not stapled, so notarise a zip of the app, then staple the app itself:

```bash
ditto -c -k --keepParent dist/Chronobar.app dist/Chronobar-notarise.zip
xcrun notarytool submit dist/Chronobar-notarise.zip --keychain-profile "chronobar-notary" --wait
xcrun stapler staple dist/Chronobar.app
xcrun stapler validate dist/Chronobar.app
```

If the submission is not `Accepted`, read its log: `xcrun notarytool log <submission id> --keychain-profile "chronobar-notary"`.

Then make the release zip again from the stapled app, so the zip holds the stapled copy:

```bash
ditto -c -k --keepParent --norsrc --noextattr dist/Chronobar.app dist/Chronobar-2.0.0.zip
```

Apple: [Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) · [Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow) · [Resolving common notarization issues](https://developer.apple.com/documentation/security/resolving-common-notarization-issues).

## 6. Build the DMG, sign, notarise and staple it

The README's install steps download `Chronobar.dmg` from the latest release.

```bash
mkdir -p dist/dmg && cp -R dist/Chronobar.app dist/dmg/ && ln -s /Applications dist/dmg/Applications
hdiutil create -volname Chronobar -srcfolder dist/dmg -format UDZO -o dist/Chronobar.dmg
codesign --sign "Developer ID Application: NAME (TEAMID)" --timestamp dist/Chronobar.dmg
xcrun notarytool submit dist/Chronobar.dmg --keychain-profile "chronobar-notary" --wait
xcrun stapler staple dist/Chronobar.dmg
xcrun stapler validate dist/Chronobar.dmg
spctl -vvv --assess --type exec dist/Chronobar.app    # "accepted", "source=Notarized Developer ID"
```

Sign the disk image with the Developer ID **Application** identity, not an installer identity.

Apple: [Packaging Mac software for distribution](https://developer.apple.com/documentation/xcode/packaging-mac-software-for-distribution).

## 7. Try it as a person would

On a Mac (or a user account) that has never had Chronobar, download `dist/Chronobar.dmg` through a browser so it gets the quarantine flag, open it, drag Chronobar to Applications and open it. It must open **without** `xattr` and without a warning that it cannot be checked. Then quit it.

## 8. Publish the GitHub release from `prod`

```bash
gh release create v2.0.0 --target prod --title "Chronobar 2.0.0" --notes-file <release notes> \
  dist/Chronobar.dmg dist/Chronobar-2.0.0.zip
```

The release notes say what is new, the Adhan check from step 1, and that the app is notarised.

## 9. After the release

- In the README, remove the `xattr` workaround from Install (it is there only until notarised releases exist) and the line that says so.
- In the Ledger scoreboard (`docs/CHRONOBAR_BUILD_STATUS.md`), move what the release contains to **Live**, with the release's tag and date.
