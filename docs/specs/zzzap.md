# Spec: Zzzap

Status: Approved

## Objective

Zzzap is a native macOS menu-bar utility for people who need a Mac to continue working while they step away.
It provides one explicit choice: prevent idle computer sleep for the current app session, or allow macOS to manage sleep normally.
It does not prevent display sleep, screen locking, lid-close sleep, explicit user-requested sleep, or protective system sleep caused by low battery or thermal conditions.

The v1 product is named **Zzzap**, uses the bundle identifier `com.jmanuelrosa.Zzzap`, and supports macOS 13 and later on Apple Silicon and Intel.
The workflow publishes universal 0.x ZIP and DMG downloads and labels them ad-hoc signed and unnotarized.
Version 1.0 and later require Developer ID signing and Apple notarization outside the App Store.

### User experience

- The application runs only as a menu-bar accessory, with no Dock icon or application window.
- Every launch begins inactive, regardless of the previous session.
- The status item visibly distinguishes inactive, active, and failure states without relying on color alone.
- Clicking the status item toggles between keeping the Mac awake and allowing normal idle sleep.
- Clicking the status item in a failure state retries the failed action.
- Right-clicking the status item opens a menu with a concise explanation that computer sleep is affected while display sleep and locking remain unchanged.
- When inactive, the menu's primary command is **Keep Mac Awake**.
- When active, the menu's primary command is **Allow Mac to Sleep**.
- The menu includes an **Open at Login** checkbox and **Quit Zzzap**.
- **Open at Login** uses the system login-item registration as its source of truth, and directs the user to Login Items settings when macOS requires approval.
- A launch at login begins inactive and does not create a power assertion.
- Enabling creates one idle-system-sleep assertion.
- Disabling releases that assertion immediately.
- Quitting, logging out, process termination, or restarting releases the assertion and restores normal idle sleep behavior.
- If assertion creation fails, the application remains inactive, shows an activation-failure status, and reports the failure inside the menu without presenting a window or claiming that the Mac is being kept awake.
- If assertion release fails, the application retains the assertion identifier, remains logically active, shows a release-failure status, and offers retry or quit rather than claiming that normal sleep has resumed.

### Performance promise

Zzzap adds negligible overhead beyond the unavoidable energy cost of preventing idle system sleep.
The application is event-driven and performs no polling, repeating timer work, networking, analytics, app-managed persistence, or unrelated background activity.
The optional login-item registration is stored and enforced by macOS.

## Tech Stack

- Xcode 26.4.1 development baseline
- Swift 6 language mode
- macOS 13.0 minimum deployment target
- AppKit for application lifecycle, status item, menu, and accessibility
- Service Management through `SMAppService.mainApp` for optional launch at login
- IOKit power management through `IOPMAssertionCreateWithName`, `kIOPMAssertPreventUserIdleSystemSleep`, and `IOPMAssertionRelease`
- Swift Testing for unit tests, with the test bundle targeting macOS 14 or later because Xcode 26's bundled Testing framework requires it
- Local builds and automated 0.x releases use ad-hoc signing; Release enables Hardened Runtime and App Sandbox remains off pending runtime compatibility checks
- Version 1.0 and later are built on a trusted Mac with a Developer ID Application certificate and notarization
- No third-party packages or runtime services

The deprecated `kIOPMAssertionTypeNoIdleSleep` alias must not be used.
The application must hold at most one power assertion and must update visible state only after assertion acquisition or release succeeds.

## Commands

Open `Zzzap.xcodeproj` from Finder rather than from a shell that may export credentials.

Format source and tests:

```bash
xcrun swift-format format --in-place --recursive Zzzap ZzzapTests
```

Lint source and tests:

```bash
xcrun swift-format lint --strict --recursive Zzzap ZzzapTests
```

Build the debug application:

```bash
./Scripts/xcodebuild.sh -project Zzzap.xcodeproj -scheme Zzzap -configuration Debug -destination 'platform=macOS' -derivedDataPath build/DerivedData build
```

Run the test suite:

```bash
./Scripts/xcodebuild.sh -project Zzzap.xcodeproj -scheme Zzzap -destination 'platform=macOS' -derivedDataPath build/DerivedData test
```

Build the universal application for local use:

```bash
./Scripts/build.sh
```

Follow `README.md` to package and verify either an ad-hoc-signed 0.x release or a Developer ID signed release.

## Project Structure

```text
Zzzap.xcodeproj/                    Xcode project and shared scheme
Artwork/
  ZzzapIcon.svg                    Editable original application-icon source
  README.md                              System-tool icon generation instructions
Zzzap/
  AppDelegate.swift                      Application lifecycle and dependency composition
  MenuBarController.swift                Status item, menu rendering, commands, and accessibility
  LoginItemController.swift              System-managed launch-at-login registration
  WakeController.swift                   Session state transitions and UI-facing outcomes
  IdleSleepAssertion.swift               Direct IOKit assertion ownership and release
  Resources/
    Zzzap.icns                     Packaged application icon
    Info.plist                            Accessory-app and bundle configuration
ZzzapTests/
  LoginItemControllerTests.swift         Login-item actions and presentation
  WakeControllerTests.swift              State transition and failure behavior
  MenuPresentationTests.swift            Menu labels and state presentation
Scripts/
  build.sh                               Universal build and signed release packaging
  xcodebuild.sh                          Xcode build with an allowlisted environment
README.md                                Build, release, and installation guidance
docs/
  ideas/zzzap.md                  Approved product idea
  specs/zzzap.md                  Product and engineering specification
tasks/                                   Implementation plan and task list, created after spec approval
```

The project uses a programmatic AppKit lifecycle and contains no storyboard or SwiftUI scene.
`LSUIElement` is enabled so the process has no Dock icon.

## Code Style

Use swift-format defaults, including two-space indentation, one primary type per source file, and explicit access control.
Types use `UpperCamelCase`; methods, properties, and enum cases use `lowerCamelCase`.
Prefer `final` concrete classes, small protocols only at test boundaries, and value types for presentation state.
AppKit interaction stays on the main actor.
IOKit return codes become narrow Swift errors at the framework boundary.
Do not force unwrap, suppress errors, or mirror assertion state separately from the owning object.

```swift
protocol IdleSleepAsserting: AnyObject {
  var isActive: Bool { get }
  func acquire() throws
  func release() throws
}

@MainActor
final class WakeController {
  private(set) var state: WakeState = .inactive
  private let assertion: IdleSleepAsserting

  init(assertion: IdleSleepAsserting) {
    self.assertion = assertion
  }
}
```

The IOKit implementation releases its assertion explicitly and in `deinit` as a final lifecycle safeguard.
Application termination also requests release before the process exits.

## Testing Strategy

### Unit tests

Use Swift Testing in `ZzzapTests` with isolated fakes and no real power assertions.
Tests run in parallel and must not depend on ordering, sleeps, shared mutable state, files, or the network.

Required unit behaviors:

- Initial state is inactive.
- Enabling acquires exactly one assertion before publishing active state.
- Disabling releases the active assertion before publishing inactive state.
- Repeated enable requests do not create duplicate assertions.
- Repeated disable requests are harmless and do not release twice.
- Acquisition failure leaves the controller inactive and produces the activation-failure presentation.
- A successful retry after activation failure becomes active.
- Release failure retains the assertion identifier, remains logically active, and produces the release-failure presentation.
- A successful retry after release failure becomes inactive.
- Shutdown releases an active assertion.
- Every wake state maps to the required menu title, status-item accessibility label, tooltip, and icon semantic.
- Login-item states map to checked, unchecked, approval-required, or unavailable menu presentation.
- The login-item command registers, unregisters, or opens Login Items settings according to the current system status.

Use `#expect` by default and `#require` only when later assertions depend on a prerequisite.
Import `Testing` only in the test target.

### System integration checks

Run these checks against both the Debug build and the packaged Release build because they cross the process-to-power-management boundary:

- With Zzzap inactive, `pmset -g assertions` contains no assertion owned by Zzzap.
- After clicking the inactive status item or selecting **Keep Mac Awake**, `pmset -g assertions` reports one `PreventUserIdleSystemSleep` assertion owned by Zzzap.
- After clicking the active status item or selecting **Allow Mac to Sleep**, the assertion disappears immediately.
- After enabling and quitting, the assertion disappears immediately.
- Repeated enable and disable cycles never leave more than one assertion or leak an assertion after disable.
- Display idle behavior and screen locking remain controlled by macOS settings while Zzzap is active.
- Closing the lid and choosing Sleep from the Apple menu remain effective while Zzzap is active.
- Enabling **Open at Login** registers the main app, disabling it unregisters the main app, and a login launch still begins inactive.
- Revoking login-item approval in System Settings changes the menu to an approval-required state.

Before enabling App Sandbox by default, repeat these checks with a Developer ID signed Release build using `ENABLE_APP_SANDBOX=YES` in clean test accounts on macOS 13 and current macOS.
Confirm the sandbox entitlement is present and the flows produce no sandbox denials.
Verify that enabling **Open at Login** launches Zzzap inactive after signing out and back in, then disable it and verify that Zzzap does not launch on the next login.
Repeat the login checks after an in-place upgrade with **Open at Login** enabled.

### Performance checks

- A Time Profiler trace while inactive shows no repeating application work after startup settles.
- A Time Profiler trace while active shows no repeating application work after assertion acquisition.
- Toggling repeatedly does not produce sustained CPU activity.
- Resident memory returns to a stable range after repeated toggles and does not grow over an extended idle session.
- The process opens no network connections and performs no recurring file writes.

### Release checks

- The archive contains both `arm64` and `x86_64` executable slices.
- The application icon is present in the packaged bundle.
- The extracted app passes code signature verification and the downloaded archive matches the build checksum.
- Version 1.0 and later pass notarization ticket and Gatekeeper checks and open normally on the supported macOS test machines.
- An ad-hoc-signed 0.x release is labeled unnotarized and documents that Gatekeeper may block first launch, even through Homebrew.
- VoiceOver announces the application name, current state, and primary command.
- The application exposes no Dock icon or main window.

## Boundaries

### Always

- Start every app session inactive.
- Use only `kIOPMAssertPreventUserIdleSystemSleep` for the keep-awake behavior.
- Hold at most one assertion and release it on disable and termination.
- Keep display sleep, screen locking, lid-close sleep, explicit sleep, and protective system sleep unchanged.
- Keep the status item, command title, tooltip, and accessibility labels synchronized with the actual assertion state.
- Remain truthful on failure, never display active state before successful assertion creation, and never display inactive state before successful assertion release.
- Keep all AppKit UI work on the main actor.
- Use `SMAppService.mainApp` as the only source of truth for launch-at-login state.
- Distribute ad-hoc builds only for explicitly labeled unnotarized 0.x releases and retain Hardened Runtime in all distributed builds.
- Keep signing and notarization credentials off CI and publish only verified artifacts from reviewed commits.
- Leave quarantine intact in all distribution channels, including Homebrew.
- Require automated checks before publishing 0.x releases. Manual system checks are not a publication gate for these releases.

### Ask first

- Add any dependency, entitlement, permission, network access, persistence beyond the system-managed login-item registration, analytics, updater, or additional UI surface.
- Change the minimum macOS version, supported architectures, bundle identifier, signing model, or distribution channel.
- Add timers, schedules, automation rules, keyboard shortcuts, battery rules, or state restoration.
- Change the assertion type or prevent display sleep, screen locking, lid-close sleep, or explicit user-requested sleep.
- Change the public product name or introduce brand assets beyond the required app and status icons.
- Add or modify CI configuration.

### Never

- Simulate keyboard or pointer activity to keep the Mac awake.
- Spawn or supervise `caffeinate` instead of owning the native assertion.
- Use deprecated or private power-management APIs.
- Poll system state to maintain the assertion.
- Claim that Zzzap prevents every form of sleep.
- Store or transmit user activity, power state, device identifiers, or usage data.
- Introduce or commit signing certificates, notarization credentials, keychain material, or other secrets.
- Remove or weaken a failing test to make verification pass.

## Success Criteria

- Launching Zzzap creates one menu-bar status item, no Dock icon, and no application window.
- Every launch begins inactive and permits normal macOS idle sleep.
- Clicking the inactive status item or selecting **Keep Mac Awake** creates exactly one named `PreventUserIdleSystemSleep` assertion and changes all visible and accessible state to active only after success.
- While active, idle computer sleep is prevented while display sleep and screen locking remain unchanged.
- Clicking the active status item or selecting **Allow Mac to Sleep** releases the assertion immediately and restores inactive presentation.
- Quitting or terminating the process releases any active assertion without persistence into the next launch.
- Assertion failure remains visibly inactive, exposes a menu-level error, and allows retry.
- **Open at Login** reflects macOS login-item status and can register, unregister, or guide the user to approval settings.
- A login launch begins inactive and does not create a power assertion.
- Unit tests cover wake-state transitions, login-item actions, duplicate-operation protection, failure, retry, shutdown, and presentation mapping.
- Manual integration checks confirm assertion creation and release through `pmset -g assertions`.
- Performance traces show no polling, repeating timers, recurring application work, network activity, recurring file writes, or sustained CPU use in either state.
- Automated 0.x releases provide versioned ZIP and DMG downloads of the universal ad-hoc-signed app, with checksums and a cask update proposed to the Homebrew tap.
- Version 1.0 and later use a universal Developer ID signed and notarized application with bundle identifier `com.jmanuelrosa.Zzzap`, packaged in `build/distribution/Zzzap.zip`.
- Notarized releases open without requiring a Gatekeeper override.

## Open Questions

- Has the **Zzzap** name been checked for trademark and distribution conflicts?
