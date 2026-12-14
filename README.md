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

Every pull request runs Swift formatting checks, the test suite, a universal build, and a full-history Gitleaks scan.
CI has no release-write permission and never publishes files.

## Release

Build releases locally from a fresh checkout of a reviewed version tag after CI passes.
Keep signing and notarization credentials in the local Keychain, not in GitHub or the repository.

### Beta without Developer ID

With Gitleaks installed, run:

```bash
./Scripts/build.sh --beta
```

Attach `build/distribution/Zzzap-beta.zip` and `build/distribution/Zzzap-beta.zip.sha256` to a draft GitHub prerelease for the exact tag used to build the ZIP.
Download the uploaded ZIP and run `shasum -a 256 -c Zzzap-beta.zip.sha256` beside the checksum file before publishing the draft.

The beta is ad-hoc signed, not notarized, and may be blocked by Gatekeeper.
Check first launch on macOS 13 and current macOS and report any restriction in the release notes.
Verify sleep prevention and launch at login as described in `docs/specs/zzzap.md`.

After the public prerelease is available, a third-party cask in `jmanuelrosa/homebrew-tap` can use its ZIP URL and SHA-256.
Test the cask on a clean Mac and leave quarantine intact.
Homebrew checks the download against the cask checksum; it doesn't make the app trusted by Gatekeeper.

### Notarized release

Use this path when a Developer ID Application certificate is available.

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

Download `Zzzap.zip` from the official GitHub Release, expand it, move `Zzzap.app` to `/Applications`, and open it normally.
If you're trying a beta, use `Zzzap-beta.zip` and its matching checksum instead.
If macOS blocks the app, build from reviewed source or report the blocked download.

## Privacy and security

Zzzap has no accounts, analytics, network access, updater, or user-data collection.
macOS remembers the **Open at Login** choice through its Service Management framework; Zzzap stores no separate preference.
It uses one native macOS idle-sleep assertion while enabled and releases it when disabled or when the process exits.

Release builds use Hardened Runtime.
App Sandbox remains off until the sleep assertion and launch-at-login flows pass live testing on macOS 13 and current macOS.
