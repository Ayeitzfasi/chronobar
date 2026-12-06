# Chronobar release checklist

The steps for a public release of Chronobar, signed with a Developer ID and notarised by Apple, so it opens without the `xattr` workaround.

**Person-only.** A person (Fasi) runs every step on this page. No agent runs them: no agent opens or merges a pull request into `prod`, signs, notarises, tags or publishes a release.

**Before the first release:** signing with a Developer ID needs membership of the paid [Apple Developer Program](https://developer.apple.com/programs/), and Zeroe's decision 12 says anything paid needs Fasi's yes. Get that yes before step 4. `prod` exists: Fasi created it on GitHub on 7 December 2026, at `main`'s commit `9fb9bf3`.

Commands were checked on 6 December 2026 against Apple's documentation (linked at each step) and the Command Line Tools' own help (`xcrun notarytool --help`, `xcrun stapler`, `man codesign`, `man hdiutil`, `man spctl`); step 2's `gh` commands were checked on 7 December 2026 against `gh pr create --help`, `gh pr checks --help` and `gh pr view --help` (gh 2.105.0). In the commands, replace `NAME (TEAMID)` with the name and team ID on your Developer ID Application certificate.

## 1. Check the vendored Adhan library for security fixes

No dependency scanner watches code that is copied into the repo, so check it by hand before **every** release (security note 1 on PR #6).

- Open `Chronobar/Vendor/Adhan/VENDOR.md` and note the vendored commit (`2afede7` as of 2.0.0) and the source, <https://github.com/batoulapps/adhan-swift>.
- On GitHub, look at the [commits since that commit](https://github.com/batoulapps/adhan-swift/commits/main), the [releases](https://github.com/batoulapps/adhan-swift/releases) and the [security advisories](https://github.com/batoulapps/adhan-swift/security/advisories).
- If anything fixes a crash, a wrong time or a security problem, update the copy first, following "To update" in `VENDOR.md`, through its own pull request, and run `scripts/test.sh`.
- Write down what you checked and the date in the release notes.

## 2. Merge `main` into `prod` through a pull request

Releases are built from `prod`, and `prod` changes only through a pull request from `main` into `prod` that a person opens and merges on GitHub (the coordinator's decision of 7 December 2026, VAR-5). Nobody pushes to `prod`: the pre-push hook (`hooks/pre-push`) refuses it, and a push would skip the checks. **Agents never open or merge this pull request.**

When everything for the release is merged to `main` and its checks pass, open the pull request, either from a checkout of this repo:

```bash
gh pr create --base prod --head main --title "Release 2.0.0" --body "Merges main into prod for the 2.0.0 release."
```

or on GitHub: open the repository, **Pull requests** → **New pull request**, set **base** to `prod` and **compare** to `main`, check that the commits listed are the ones for the release, then **Create pull request** and give it the same title.

Then:

- The pull request follows `main`, so anything merged into `main` after you looked joins it. Ask the coordinator now to hold merges into `main` until step 2 is done.
- Wait for the checks workflow ("Test, build and check the app", from `.github/workflows/2026-12-06-checks.yml`) to pass on the pull request. Once the check shows on the pull request, `gh pr checks <number> --watch` waits for it on the command line. If it fails, fix it on `main` through the usual pull request (this pull request then picks up the fix), never by a commit to `prod`.
- When it has passed, read the head commit and the check result together, so they are sure to belong to each other, and note the commit:

  ```bash
  gh pr view <number> --json headRefOid,statusCheckRollup --jq '.headRefOid, (.statusCheckRollup[] | "\(.name): \(.conclusion)")'
  ```

  It prints the commit, then `Test, build and check the app: SUCCESS`. Any other result means the checks have not passed for that commit: wait and run it again.
- A person merges it on GitHub with **Create a merge commit** (not squash or rebase; the button keeps your last choice, so check it), so `prod` keeps `main`'s commits as they are. Just before merging, run the same command again: it must print the commit you noted and `SUCCESS`. If the commit has changed, look at the new commits, wait for the checks again and note the new commit instead.

If `prod` ever has to be created again, a person creates it on GitHub from `main` (the repository's **Branches** page → **New branch**, source `main`), not by a push.

## 3. Build and test from `prod`

Your local copy of `prod` may be behind GitHub's, so build from GitHub's `prod` as it is after the merge. The build compiles every file under `Chronobar/`, untracked ones included, so start from a checkout with no local changes, and check what you are about to build before building it. The blocks below have no comments on purpose: zsh, the Mac's shell, does not accept a pasted `#` comment unless `interactivecomments` is on.

```bash
cd "$(git rev-parse --show-toplevel)"
git fetch origin
git switch --detach origin/prod
git log -1 --oneline
git status --porcelain --ignored --untracked-files=all -- Chronobar Package.swift scripts Tests
git rev-parse 'HEAD^2'
```

Check each before going on:

- The first line moves to the top of the checkout, so the rest works from any folder in it. If any line prints an error, stop and sort that out first.
- `git log` shows the merge commit of the step 2 pull request.
- `git status` must list nothing, except `.DS_Store` files that Finder makes (the build skips hidden files). Anything else it lists is local and would be built into the release, or, under `Tests`, would change what `scripts/test.sh` proves: move or remove it, then start step 3 again.
- `git rev-parse 'HEAD^2'` must print the commit you noted in step 2. The quotes are there because zsh reads `^` as a glob character when `extendedglob` is on. If it differs, stop: do not build or sign, because `prod` now holds commits its checks did not pass for; Fasi decides with the coordinator what happens next.

Then build and check:

```bash
scripts/test.sh
scripts/build-app.sh
codesign --verify --deep --strict dist/Chronobar.app
codesign -d --entitlements - dist/Chronobar.app
```

Every test passes; the build makes `dist/Chronobar.app` (version 2.0.0) and `dist/Chronobar-2.0.0.zip`; the signature is valid; the entitlements are only `com.apple.security.app-sandbox`, with no network.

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
