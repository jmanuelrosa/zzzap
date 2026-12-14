# Implementation Plan: Zzzap

This is the original implementation plan. Follow `README.md` for current signing, distribution, and installation instructions.

Status: Complete

## Overview

Build Zzzap as a universal AppKit-only macOS 13+ menu-bar utility distributed like Triage: an ad-hoc-signed ZIP with no sandbox, hardened runtime, Developer ID, notarization, or App Store submission.
The executable slices prove that the direct IOKit boundary can acquire and release exactly one `PreventUserIdleSystemSleep` assertion while leaving display sleep and locking unchanged.
Presentation, accessibility, original app artwork, packaging, and release validation follow only after that behavior is proven.

Source of truth:

- `docs/specs/zzzap.md`
- `docs/specs/zzzap-ux.md`

Tasks are tracked in `tasks/todo.md`.

## Architecture Decisions

- Use a programmatic AppKit application lifecycle with `LSUIElement`; no SwiftUI, storyboard, Dock icon, or window.
- Use direct IOKit power assertions rather than `ProcessInfo`, a child `caffeinate` process, input simulation, or polling.
- Use `kIOPMAssertPreventUserIdleSystemSleep`; never use its deprecated alias or a display-sleep assertion.
- Start every process session inactive; persist only the user's optional main-app login registration through macOS Service Management.
- Use Triage-style ad-hoc signing without App Sandbox or hardened runtime for both Debug and Release builds.
- Package a universal application and disclose the expected first-launch Gatekeeper step instead of requiring Apple signing credentials.
- Keep one source of truth in `WakeController.State`: `inactive`, `active`, `activationFailure`, or `releaseFailure`.
- Treat acquisition and release as synchronous operations. Publish a new state only after the corresponding IOKit call succeeds.
- On release failure, retain the assertion identifier and remain logically active until retry succeeds or the process exits.
- Use the playful coffee direction approved in the UX spec: `mug`, `mug.fill`, and a warning triangle. Use system-managed size, weight, contrast, and menu appearance.
- Use a dynamic action label without a checkmark: **Keep Mac Awake** or **Allow Mac to Sleep**.
- Use Swift Testing with isolated fakes for deterministic state and presentation coverage. Verify real power behavior separately on a physical Mac.
- Keep the original app icon reproducible as vector artwork and package it as one `.icns` resource for direct distribution.

A separate ADR is not required for v1 because these choices are local to one small application and their rationale is already preserved in the approved specifications and this plan.
If the UI framework, assertion boundary, persistence model, or distribution model changes, record that change before implementation.

## Component Contracts

| Component | Responsibility | Contract |
|---|---|---|
| `AppDelegate` | Process lifecycle and dependency composition | Creates one assertion owner, wake controller, and menu controller; begins inactive; attempts final release during graceful termination |
| `IdleSleepAssertion` | Exclusive ownership of the IOKit assertion identifier | Idempotent throwing `acquire()` and `release()`; stores an identifier only after successful acquisition; clears it only after successful release; best-effort cleanup in `deinit` |
| `WakeController` | User-intent state machine | Is the sole wake-state source; prevents duplicate calls; maps acquire and release results to the four durable states; exposes retry according to failure kind |
| `LoginItemController` | System login-item integration | Reads `SMAppService.mainApp` as the source of truth; registers, unregisters, or opens Login Items settings according to system status |
| `MenuBarController` | AppKit status item, menu, commands, and accessibility | Renders wake and login-item status; forwards commands to the appropriate controller; performs no power management, persistence, polling, or recurring work |

All components are composed and used on the main actor.
No concurrency, background task, timer, notification permission, or signal handler is required.
Abrupt process termination relies on macOS process ownership to remove the assertion.

## Dependency Graph

```text
Task 1: Buildable accessory shell
    |
    v
Task 2A: Assertion state core
    |
    v
Task 2B: Menu-bar vertical slice
    |
    v
Checkpoint A: Core behavior proof
    |
    v
Task 3: Complete UX, failures, and accessibility
    |
    +--------------------+
    |                    |
    v                    v
Task 4: Original icon   Automated quality gates
    |                    |
    +----------+---------+
               v
Task 5: Release configuration
               |
               v
Checkpoint B: Release readiness
               |
               v
Task 6: Release-candidate verification
```

Tasks remain sequential in the main checkout because Tasks 1, 2A, 2B, and 5 modify shared Xcode configuration or compose the same runtime path.
Task 4 is independently design-owned and may be prepared after Task 3 without changing application code.

## Task List

### Phase 1: Foundation

- [x] Task 1: Bootstrap the buildable accessory application
- [x] Task 2A: Implement the assertion state core
- [x] Task 2B: Connect the menu-bar vertical slice

### Checkpoint A: Core behavior proof

- [x] Formatting, lint, build, and tests pass
- [x] A physical-Mac Debug check proves acquire, release, disable, and quit behavior through `pmset -g assertions`
- [x] The exact assertion type leaves display sleep, locking, explicit sleep, and lid-close behavior unaffected by SDK contract
- [x] Observed semantics match the approved Triage-style release contract

### Phase 2: Product completion

- [x] Task 3: Complete truthful presentation and accessibility
- [x] Task 4: Create the original Zzzap app icon
- [x] Task 5: Configure the universal Triage-style release

### Checkpoint B: Release readiness

- [x] Automated checks pass after all product and packaging changes
- [x] Coffee-mug status symbols and app icon receive visual review in light, dark, and increased-contrast appearances
- [x] VoiceOver and keyboard operation match the UX state matrix
- [x] The universal ad-hoc-signed Release app passes the complete `pmset` assertion matrix
- [x] Build and install documentation explains first-launch Gatekeeper behavior

### Phase 3: Verification

- [x] Task 6: Produce and verify the release candidate

### Checkpoint C: Complete

- [x] Every success criterion in both approved specs has evidence or an explicit accepted limitation
- [x] Universal architecture, ad-hoc signature, app icon, and ZIP-package checks pass
- [x] Physical assertion checks and the accepted release-optimized performance harness pass
- [x] Public distribution remains blocked on a separate human approval

## Verification Commands

Run from the repository root.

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

Inspect the physical-Mac assertion before enabling, after enabling, after disabling, and after quitting:

```bash
pmset -g assertions
```

The preferred future performance check is an inactive and active Time Profiler trace:

```bash
xcrun xctrace record --template 'Time Profiler' --attach 'Zzzap' --time-limit 60s --output build/Zzzap-idle.trace
```

For v1, the user explicitly accepted the release-optimized production harness evidence recorded in `tasks/verification.md` because Pi cannot attach Instruments to the GUI-session process.

Build and package the universal ad-hoc-signed Release:

```bash
./Scripts/build.sh
```

Inspect architecture, signature, bundle icon, and ZIP contents:

```bash
lipo -archs "build/release/Zzzap.app/Contents/MacOS/Zzzap"
codesign --verify --deep --strict --verbose=4 "build/release/Zzzap.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "build/release/Zzzap.app/Contents/Info.plist"
ditto -x -k build/Zzzap.zip build/package-check
```

## Risks and Mitigations

### Release-build IOKit behavior

Tasks 2A and 2B prove the direct IOKit behavior in Debug.
Task 5 repeats the complete assertion matrix in the universal ad-hoc-signed Release build before release readiness can pass.
If the Release proof fails, stop and diagnose the build difference rather than adding polling, input simulation, or `caffeinate`.

### Truthful release failure

`IOPMAssertionRelease` returns an `IOReturn`.
The approved specification now requires a distinct release-failure state that retains the identifier and avoids falsely claiming normal sleep has resumed.
Unit tests cover retry and process shutdown, while the physical check verifies assertion removal.

### Menu-bar UI automation

Status-item UI automation is brittle and does not prove power semantics.
Use unit tests for state-to-presentation mapping and physical checks for pointer, keyboard, VoiceOver, appearance, and `pmset` behavior.

### Abrupt termination

`applicationWillTerminate` is not guaranteed for forced termination.
Do not add signal handlers.
Verify that macOS removes the process-owned assertion after abrupt termination.

### Gatekeeper friction

An ad-hoc-signed, unnotarized ZIP may trigger Gatekeeper after download.
The README must prefer right-click Open for first launch and may document quarantine removal as a terminal alternative.
Do not imply that the package is notarized or warning-free.

### Intel confidence

A universal archive proves both executable slices exist but not runtime behavior on Intel hardware.
Prefer a physical Intel Mac running macOS 13 or later for the final compatibility check; otherwise record Rosetta testing as reduced-confidence evidence.

## Out of Scope

- Timers, schedules, rules, keyboard shortcuts, or wake-state restoration
- Display-sleep or screen-lock prevention
- Settings windows, Dock UI, onboarding, notifications, accounts, analytics, network access, or updating
- App Store packaging
- CI setup
- Publication or deployment without a separate human decision
