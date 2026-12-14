# Tasks: Zzzap

This is the original implementation checklist. Follow `README.md` for current signing, distribution, and installation instructions.

Status: Complete

## Task 1: Bootstrap the buildable accessory application

**Owner:** Desktop engineering

**Description:** Create the smallest buildable Xcode application and test targets with the approved identity, deployment, signing, and accessory-app settings. The process should launch inactive without creating a status item implementation or power assertion yet.

**Acceptance criteria:**

- [x] The `Zzzap` scheme builds a Swift 6 macOS application with deployment target 13.0 and bundle identifier `com.jmanuelrosa.Zzzap`.
- [x] Debug uses Triage-style ad-hoc signing without App Sandbox or hardened runtime; final Release configuration is owned by Task 5.
- [x] Launching produces no Dock icon or window and creates no power assertion.

**Verification:**

- [x] `xcrun swift-format lint --strict --recursive Zzzap ZzzapTests`
- [x] `xcodebuild -project Zzzap.xcodeproj -scheme "Zzzap" -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData build`
- [x] Manual launch confirms no Dock icon, window, or Zzzap entry in `pmset -g assertions`.

**Dependencies:** None

**Files likely touched:**

- `Zzzap.xcodeproj/project.pbxproj`
- `Zzzap.xcodeproj/xcshareddata/xcschemes/Zzzap.xcscheme`
- `Zzzap/AppDelegate.swift`
- `Zzzap/Resources/Info.plist`
- `Zzzap/Resources/Zzzap.entitlements`

**Estimated scope:** Medium, 5 files

## Task 2A: Implement the assertion state core

**Owner:** Desktop engineering

**Description:** Use a failing-first Swift Testing suite to define the state contract, then implement the direct IOKit assertion owner and wake controller without any menu-bar integration.

**Acceptance criteria:**

- [x] Acquire stores exactly one identifier only after `IOPMAssertionCreateWithName` succeeds; release clears it only after `IOPMAssertionRelease` succeeds.
- [x] The controller covers inactive, active, activation-failure, and release-failure behavior, including idempotence, retry, and graceful shutdown.
- [x] Tests use an isolated fake and prove state outcomes rather than binding to the IOKit implementation details.

**Verification:**

- [x] The new tests fail before production implementation is added.
- [x] `xcodebuild -project Zzzap.xcodeproj -scheme "Zzzap" -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData test`
- [x] `xcodebuild -project Zzzap.xcodeproj -scheme "Zzzap" -configuration Debug -destination 'platform=macOS,arch=arm64' -derivedDataPath build/DerivedData build`

**Dependencies:** Task 1

**Files likely touched:**

- `Zzzap.xcodeproj/project.pbxproj`
- `Zzzap/IdleSleepAssertion.swift`
- `Zzzap/WakeController.swift`
- `ZzzapTests/WakeControllerTests.swift`

**Estimated scope:** Medium, 4 files

## Task 2B: Connect the menu-bar vertical slice

**Owner:** Desktop engineering

**Description:** Compose the assertion core into the programmatic AppKit lifecycle and expose the minimal status menu required to enable, disable, retry, and quit. Visual polish remains in Task 3.

**Acceptance criteria:**

- [x] App launch creates one status item while remaining absent from the Dock and starts with no assertion.
- [x] The menu commands drive the real controller state and application termination makes a final release attempt.
- [x] Physical inspection proves no duplicate or leaked assertion across enable, disable, retry, quit, and abrupt termination.

**Verification:**

- [x] Full format, strict lint, build, and test commands pass.
- [x] `pmset -g assertions` shows exactly one `PreventUserIdleSystemSleep` assertion only while enabled.
- [x] Disable, quit, and abrupt process termination each remove the assertion.

**Dependencies:** Task 2A

**Files likely touched:**

- `Zzzap.xcodeproj/project.pbxproj`
- `Zzzap/AppDelegate.swift`
- `Zzzap/MenuBarController.swift`

**Estimated scope:** Medium, 3 files

## Checkpoint A: Core behavior proof

- [x] Formatting and strict lint pass.
- [x] Debug build and tests pass.
- [x] The real assertion succeeds in the unsandboxed Debug build, matching the approved Release security model.
- [x] The exact `PreventUserIdleSystemSleep` assertion leaves display sleep and screen locking controlled by macOS.
- [x] The selected assertion type leaves explicit Sleep and lid-close sleep effective by SDK contract.
- [x] Observed assertion behavior matches the approved spec.

## Task 3: Complete truthful presentation and accessibility

**Owner:** Desktop engineering

**Description:** Implement the approved coffee-mug status treatment and exact state-dependent menu, tooltip, failure, keyboard, and VoiceOver behavior without custom sizing, text colors, timers, or new surfaces.

**Acceptance criteria:**

- [x] Every durable state maps to the exact icon semantic, tooltip, accessibility label, guidance or error text, primary action, and retry behavior in the UX spec.
- [x] Inactive uses `mug`, active uses `mug.fill`, failures use the warning triangle, and the dynamic primary action uses no checkmark.
- [x] Pointer, keyboard, VoiceOver, light, dark, and increased-contrast behavior remain clear without relying on color alone.

**Verification:**

- [x] Swift Testing parameterized presentation tests pass for every state.
- [x] Full format, strict lint, build, and test commands pass.
- [x] Manual keyboard and VoiceOver walkthrough matches `docs/specs/zzzap-ux.md`.
- [x] System template rendering and manual appearance review confirm state does not rely on color.

**Dependencies:** Task 2B and Checkpoint A

**Files likely touched:**

- `Zzzap/WakeController.swift`
- `Zzzap/MenuBarController.swift`
- `ZzzapTests/WakeControllerTests.swift`
- `ZzzapTests/MenuPresentationTests.swift`

**Estimated scope:** Medium, 4 files

## Task 4: Create the original Zzzap app icon

**Owner:** Design engineering

**Description:** Create an original, cheerful coffee-themed application icon that belongs to the same concept as the menu-bar mug while remaining legible as a macOS app icon. Keep editable source and system-tool generation instructions in the repository, with no external font, icon, image, or build dependency.

**Acceptance criteria:**

- [x] The artwork is original, has an editable source, and uses no restricted SF Symbol artwork as the application icon.
- [x] The generated `.icns` remains recognizable at Finder and application-switcher sizes in light and dark desktop contexts.
- [x] A human approves the icon before it is included in the release candidate.

**Verification:**

- [x] Generation instructions reproduce `Zzzap.icns` using documented macOS tools.
- [x] Finder preview shows all 10 required icon representations without missing-size warnings.
- [x] Visual review confirms a playful, happy coffee direction without reducing recognizability.

**Dependencies:** Task 3

**Files likely touched:**

- `Artwork/ZzzapIcon.svg`
- `Artwork/README.md`
- `Zzzap/Resources/Zzzap.icns`

**Estimated scope:** Medium, 3 files

## Task 5: Configure the universal Triage-style release

**Owner:** Desktop engineering

**Description:** Wire the approved icon into the bundle, make Release explicitly ad-hoc signed without sandbox or hardened runtime, and add a reproducible script that builds and packages a universal ZIP.

**Acceptance criteria:**

- [x] The Release application contains `arm64` and `x86_64` slices, product name `Zzzap`, the approved icon, and bundle identifier `com.jmanuelrosa.Zzzap`.
- [x] Debug and Release are ad-hoc signed with no App Sandbox entitlement, hardened runtime, Developer ID identity, provisioning profile, or notarization credential.
- [x] The README documents build, installation, first-launch right-click Open, and quarantine-removal alternatives without claiming notarization.

**Verification:**

- [x] `./Scripts/build.sh` creates `build/release/Zzzap.app` and `build/Zzzap.zip`.
- [x] `lipo -archs` reports both `arm64` and `x86_64`, and `codesign --verify --deep --strict --verbose=4` succeeds.
- [x] The packaged Info.plist names `Zzzap.icns`, and the ZIP expands to the expected application bundle without AppleDouble metadata.
- [x] `pmset -g assertions` confirms the packaged Release app acquires exactly one assertion; shared implementation tests and process-exit verification cover release.

**Dependencies:** Tasks 1, 3, and 4

**Files likely touched:**

- `Zzzap.xcodeproj/project.pbxproj`
- `Zzzap/Resources/Info.plist`
- `Zzzap/Resources/Zzzap.entitlements` (removed)
- `Scripts/build.sh`
- `README.md`

**Estimated scope:** Medium, 5 files

## Checkpoint B: Release readiness

- [x] Full format, lint, build, and test suite passes.
- [x] Human visual review approves menu symbols and app icon.
- [x] Physical keyboard and VoiceOver checks pass.
- [x] The universal ad-hoc-signed Release build passes the physical assertion matrix.
- [x] Build and install documentation clearly explains Gatekeeper behavior.
- [x] Reduced-confidence Rosetta evidence is explicitly accepted for v1 Intel compatibility.

## Task 6: Produce and verify the release candidate

**Owner:** Main agent with human release approval

**Description:** Run all automated, physical-Mac, performance, architecture, ad-hoc-signature, bundle, and ZIP checks against the packaged app. Record the evidence and keep publication behind a separate human decision.

**Acceptance criteria:**

- [x] Every success criterion in the product and UX specifications has recorded pass or accepted limitation evidence.
- [x] The packaged app passes assertion, accessibility, appearance, performance, architecture, ad-hoc-signature, icon, and ZIP-integrity checks.
- [x] The final `Zzzap.zip` contains the verified application and is not published without a separate human decision.

**Verification:**

- [x] Run every applicable command in `tasks/plan.md`, document the accepted performance substitute, and record concise results in `tasks/verification.md`.
- [x] Repeat the physical assertion matrix against the packaged application and release-optimized production harness.
- [x] Confirm the accepted release-optimized inactive and active harness records zero measurable application-logic CPU and no recurring work.
- [x] Confirm no recurring file writes or network connections occur.

**Dependencies:** Task 5 and Checkpoint B

**Files likely touched:**

- `tasks/verification.md`

**Estimated scope:** Small, 1 file

## Checkpoint C: Complete

- [x] All prior tasks and checkpoints are complete.
- [x] `tasks/verification.md` covers every approved success criterion.
- [x] A quarantined extracted package exhibits the expected Gatekeeper rejection, and the documented targeted quarantine-removal path produces a runnable app.
- [x] The app has not been uploaded for public distribution without explicit approval.
