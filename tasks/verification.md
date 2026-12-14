# Verification: Zzzap v1

This report records the original pre-notarization build. Follow `README.md` for current signing, distribution, and installation instructions.

Status: Build passed; updated test execution and login-item verification pending

## Artifact

- Application: `build/release/Zzzap.app`
- Archive: `build/Zzzap.zip`
- Archive size: 965,045 bytes
- SHA-256: `c194f746a7bfa0ca06a9baf25ba4500a4e3e8dca6f13b4bb782b61a0c7f4f712`
- Application disk size: 1,392,640 bytes
- Architectures: `x86_64 arm64`
- Bundle identifier: `com.jmanuelrosa.Zzzap`
- Minimum macOS: 13.0
- Signature: valid ad-hoc signature
- Entitlements: none
- App Sandbox: disabled by approved distribution decision
- Hardened runtime: disabled by approved distribution decision
- Notarization: not performed by approved distribution decision

## Automated verification

| Check | Result | Evidence |
|---|---|---|
| Swift formatting | Passed | `xcrun swift-format format --in-place --recursive Zzzap ZzzapTests` |
| Strict Swift lint | Passed | `xcrun swift-format lint --strict --recursive Zzzap ZzzapTests` |
| Test compilation | Passed | `xcodebuild ... build-for-testing` ended with `TEST BUILD SUCCEEDED`, including the new login-item tests |
| Test execution | Pending | Pi's sandbox prevented communication with `com.apple.testmanagerd.control`; run the documented `xcodebuild ... test` command outside Pi |
| Static analysis | Passed | Release `xcodebuild analyze` ended with `ANALYZE SUCCEEDED` |
| Release build | Passed | `./Scripts/build.sh` ended with `BUILD SUCCEEDED` on repeated runs |
| Universal binary | Passed | `lipo -archs` reported `x86_64 arm64` |
| Signature integrity | Passed | `codesign --verify --deep --strict --verbose=4` validated the built and ZIP-extracted apps |
| App icon | Passed | Packaged Info.plist names `Zzzap`; `Contents/Resources/Zzzap.icns` exists |
| ZIP integrity | Passed | ZIP expands to one expected application bundle with no `__MACOSX` or AppleDouble metadata |
| Secret scan | Passed | No credential patterns found in product files |
| Source activity scan | Passed | No timer, polling, network, or app-managed file-write APIs found; login registration uses macOS Service Management |

The App Intents metadata extractor reports that no App Intents dependency exists.
This is an expected Xcode tool warning and does not indicate an application warning.

## Behavior verification

- Launch creates one menu-bar status item with no Dock icon or application window.
- Every launch begins inactive.
- Enabling creates exactly one named `PreventUserIdleSystemSleep` assertion.
- Disabling releases the assertion immediately.
- Quitting while active removes the assertion.
- Abrupt process termination removes the process-owned assertion.
- Repeated enable and disable operations do not duplicate or leak assertions.
- Acquisition and release failures remain truthful and retryable in unit tests.
- Login-item action and presentation tests compile for disabled, enabled, approval-required, unavailable, and operation-failure states.
- Manual registration, removal, approval-required, and launch-at-login checks are pending.
- The selected assertion type leaves display sleep, screen locking, explicit Sleep, lid-close sleep, low-battery sleep, and thermal protection under macOS control.
- The packaged Release build was launched and its active assertion was confirmed from the user's Terminal.

## UX and accessibility verification

- The user approved the outlined and filled coffee-mug state treatment.
- The user approved the original application icon.
- Inactive, active, activation-failure, and release-failure presentation values are covered by parameterized tests.
- The user completed the keyboard and VoiceOver walkthrough and confirmed both state announcements.
- Status meaning uses symbol shape, explicit text, tooltip, and accessibility labels rather than color.
- Menus use native AppKit focus, keyboard, appearance, and contrast behavior.
- The **Open at Login** item exposes checked, unchecked, approval-required, unavailable, and retry labels.
- State changes are immediate and contain no custom animation.

## Performance verification

A release-optimized harness using the production `IdleSleepAssertion` and `WakeController` code ran each state for 10 seconds.

| State | User CPU | System CPU | Maximum resident memory |
|---|---:|---:|---:|
| Inactive | 0.00 seconds | 0.00 seconds | 5,849,088 bytes |
| Active | 0.00 seconds | 0.00 seconds | 6,176,768 bytes |

- Active memory delta in the measured core: 327,680 bytes.
- No network connections appeared in either state.
- Active mode held one assertion and released it on exit.
- Source inspection found no recurring work that could wake the process.

The user accepted this optimized harness evidence for v1 because Pi cannot attach Instruments or `sample` to a GUI-session process.
The measurement therefore excludes AppKit's process baseline and does not replace a future Instruments trace if the UI or runtime behavior grows.
No optimization was added because measurement found no application-logic bottleneck.

## Packaging and first launch

- The release follows the approved Triage-style policy: universal ZIP, ad-hoc signature, no sandbox, and no notarization.
- A quarantined extracted copy was rejected as expected for an unnotarized app.
- Removing quarantine from that specific copy preserved signature validity and produced a runnable application.
- `README.md` prefers right-click Open and documents targeted quarantine removal as an alternative.
- Publication remains outside this verification and requires a separate human decision.

## Accepted limitations

- Intel runtime was tested through Rosetta rather than physical Intel hardware. The user explicitly accepted this reduced-confidence evidence for v1.
- GUI-process Instruments attachment was replaced by the release-optimized harness. The user explicitly accepted this for v1.
- The updated test suite has compiled but still needs execution outside Pi because the sandbox cannot connect to the test runner.
- The system-managed login-item flow still needs a physical sign-out and sign-in check.
- The package is intentionally not trusted by Developer ID or Apple's notarization service, so downloaded copies can trigger Gatekeeper.
- The project directory is not currently a Git repository, so the artifact has no commit-level provenance. Do not publish it until repository and release ownership are decided.

## Review verdict

The updated universal release builds and packages successfully.
Run the test suite outside Pi and complete the login-item manual checks before treating it as a release candidate.
Do not publish publicly without a separate release decision and a final check of the source repository, product-name clearance, and distribution location.
