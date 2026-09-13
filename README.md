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

Open the project:

```bash
open Zzzap.xcodeproj
```

Format and lint:

```bash
xcrun swift-format format --in-place --recursive Zzzap ZzzapTests
xcrun swift-format lint --strict --recursive Zzzap ZzzapTests
```

Build and test:

```bash
xcodebuild -project Zzzap.xcodeproj -scheme "Zzzap" -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData build
xcodebuild -project Zzzap.xcodeproj -scheme "Zzzap" -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData test
```

## Build the direct-download package

```bash
./Scripts/build.sh
```

The script creates:

- `build/release/Zzzap.app`
- `build/Zzzap.zip`

The application is universal for Apple Silicon and Intel Macs.
It is ad-hoc signed, not sandboxed, and not notarized, following the same direct-distribution approach as Triage.

## Continuous integration

Every pull request runs Swift formatting checks, the test suite, and a full-history Gitleaks scan.

## Release

Update the app version in Xcode, commit the change, then push a version tag:

```bash
git tag -a v1.0.0 -m "Zzzap 1.0.0"
git push origin v1.0.0
```

The release workflow reruns linting and tests, builds `Zzzap.zip`, and publishes it to a GitHub Release with generated notes.
The published archive remains ad-hoc signed and is not notarized.

## Install

1. Expand `Zzzap.zip`.
2. Move `Zzzap.app` to `/Applications`.
3. On first launch, right-click the app and choose **Open**.
4. Confirm **Open** in the macOS prompt.

If macOS still blocks the app, remove quarantine from this specific installed application:

```bash
xattr -dr com.apple.quarantine "/Applications/Zzzap.app"
```

Only run that command for an archive you built yourself or obtained from a source you trust.

## Privacy and security

Zzzap has no accounts, analytics, network access, updater, or user-data collection.
macOS remembers the **Open at Login** choice through its Service Management framework; Zzzap stores no separate preference.
It uses one native macOS idle-sleep assertion while enabled and releases it when disabled or when the process exits.

Because the direct-download package is not notarized, macOS cannot verify it through Apple's notarization service.
Users who want the strongest provenance can inspect the source and build the app locally.
