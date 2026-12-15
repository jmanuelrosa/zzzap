# Zzzap

Coffee for your Mac.

Zzzap is a tiny native macOS menu-bar utility with one job: keep the computer awake when you ask it to.
The display can still turn off and the screen can still lock.

## Requirements

- macOS 13 or later
- Xcode 26.4.1 or a compatible newer Xcode to build from source

## Use

1. Launch Zzzap.
2. Click the outlined mug in the menu bar to keep your Mac awake.
3. Click the filled mug when finished to allow sleep again.
4. Right-click the mug to view details, retry a failed action, or quit Zzzap.
5. Check **Open at Login** in that menu if you want Zzzap to start automatically after you sign in.

Active mode lasts only for the current app session.
Every launch starts inactive, including launches at login.

## Development

Open `Zzzap.xcodeproj` from Finder so Xcode does not inherit credentials from a development shell.

Format and lint:

```bash
xcrun swift-format format --in-place --recursive Zzzap ZzzapTests
xcrun swift-format lint --strict --recursive Zzzap ZzzapTests
```

Build and test:

```bash
./Scripts/xcodebuild.sh -project Zzzap.xcodeproj -scheme Zzzap -configuration Debug -destination 'platform=macOS' -derivedDataPath build/DerivedData build
./Scripts/xcodebuild.sh -project Zzzap.xcodeproj -scheme Zzzap -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

## Build a local copy

```bash
./Scripts/build.sh
```

This builds a universal app for Apple Silicon and Intel at `build/ReleaseDerivedData/Build/Products/Release/Zzzap.app`.
It is ad-hoc signed for local use only.

## Continuous integration

Every pull request runs Swift formatting checks, the test suites, a universal build, and a full-history Gitleaks scan with a read-only token.

## Landing page

The static site in `site/` is published to https://jmanuelrosa.github.io/zzzap/.
The workflow packages only this directory and the original app icon from `Artwork/`.
It inserts the latest stable GitHub release version into the footer and redeploys after a stable release is published.
The local preview shows the release link without a version.

To preview the published layout locally from the repository root (Fish):

```fish
set preview (mktemp -d)
cp -R site "$preview/zzzap"
cp Artwork/ZzzapIcon.svg "$preview/zzzap/"
python3 -m http.server 8000 --bind 127.0.0.1 --directory "$preview"
```

Open http://127.0.0.1:8000/zzzap/.

For the first deployment, set **Settings → Pages → Build and deployment → Source** to **GitHub Actions**.
In **Settings → Environments**, restrict the `github-pages` environment to deployments from the `main` branch, then run **Actions → Pages** on `main`.
After setup, changes to the site, icon, or Pages workflow on `main` deploy automatically.

## Release

### Automated 0.x releases

In **Actions → Release**, run the workflow on `main`.
The first release is `v0.1.0`.
Later runs use the highest published regular release and the first-parent commits since its tag: a breaking Conventional Commit calls for a major release, `feat` bumps the minor version, and other changes bump the patch version.
The workflow stops if there are no new commits or the next version requires the notarized path below.

The workflow tests and builds with a read-only token, verifies the ZIP and DMG checksums in a separate job, and publishes a regular release at the exact build commit.
It then opens a PR in `jmanuelrosa/homebrew-tap`; merge that PR to make the new cask version available.
If the tap job fails after publication, correct its setup and rerun the failed job instead of publishing again.

The builds are ad-hoc signed and unnotarized, so Gatekeeper may block first launch, including after Homebrew installation.
Check the browser download on macOS 13 and current macOS with quarantine intact.
Verify sleep prevention and launch at login as described in `docs/specs/zzzap.md`.

#### One-time setup

1. In GitHub **Settings → Environments**, create `release` and `homebrew-tap`. In each, set **Deployment branches and tags** to **Selected branches and tags** and allow only the `main` branch.
2. In `release`, set the environment variable `RELEASES_ENABLED=true` to enable public releases.
3. Install a dedicated GitHub App on `jmanuelrosa/homebrew-tap` only, with repository **Contents** and **Pull requests** set to **Read and write**. In the `homebrew-tap` environment in Zzzap, set the variable `TAP_APP_CLIENT_ID` and the secret `TAP_APP_PRIVATE_KEY`. The workflow uses a short-lived installation token and leaves the tap’s PR review rule in place.

To package locally without publishing, run `./Scripts/build.sh --adhoc-release 0.1.0` with Gitleaks installed.
The ZIP, DMG, and `SHA256SUMS.txt` are written to `build/distribution`.

### Notarized release

Version 1.0 and later require a Developer ID Application certificate and notarization.
Keep signing and notarization credentials in the local Keychain, not in GitHub or the repository.

1. Update the app version in Xcode and tag the reviewed commit after CI passes.
2. Build from a fresh checkout of that tag with Gitleaks available.
   Use `security find-identity -v -p codesigning` to obtain the Developer ID Application certificate fingerprint and `xcrun notarytool store-credentials` to set up a local Keychain profile.

   ```bash
   env DEVELOPER_ID_APPLICATION=FINGERPRINT NOTARY_KEYCHAIN_PROFILE=PROFILE ./Scripts/build.sh --release
   ```

3. Use `build/distribution/Zzzap.zip` only after that command succeeds.
   It scans the signed bundle before submitting it to Apple, staples the notarization ticket, then checks the signature, ticket, and Gatekeeper assessment on a copy extracted from the final ZIP.
4. On macOS 13 and current macOS, download and open the archive normally, then verify the sleep assertion and launch-at-login flows in `docs/specs/zzzap.md`.
5. Push the exact tag used for the build and attach the verified ZIP to a draft GitHub Release for that tag.
   Download the uploaded asset and compare its SHA-256 with the build output before publishing the draft.

If an asset changes unexpectedly, stop distribution, verify the release tag and archive digest, remove the affected download, and notify anyone who may have installed it.
If a build credential is exposed, revoke it at the issuer and review its recent use before clearing affected caches.

## Install

Download the ZIP or DMG from the official GitHub release and move `Zzzap.app` to `/Applications`.
When `SHA256SUMS.txt` is provided, use `shasum -a 256 -c SHA256SUMS.txt --ignore-missing` from the download directory to check the file you downloaded.
Once the cask PR merges, you can also use `brew install --cask jmanuelrosa/tap/zzzap`.
If macOS blocks the app, build from reviewed source or report the blocked download.

## Privacy and security

Zzzap has no accounts, analytics, network access, updater, or user-data collection.
macOS remembers the **Open at Login** choice through its Service Management framework; Zzzap stores no separate preference.
It uses one native macOS idle-sleep assertion while enabled and releases it when disabled or when the process exits.

Release builds use Hardened Runtime.
App Sandbox remains off until the sleep assertion and launch-at-login flows pass live testing on macOS 13 and current macOS.
