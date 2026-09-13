# UX spec: Zzzap

Status: Approved

## Design system inventory

**Platform:** macOS 13+, AppKit, menu-bar-only accessory app (LSUIElement)
**Existing design system:** None. This is a greenfield project with no prior codebase.

| Layer | Source | Available |
|-------|--------|-----------|
| Icons | SF Symbols (system) | Full SF Symbols 4+ library via `NSImage(systemSymbolName:accessibilityDescription:)` |
| Menu primitives | AppKit | `NSStatusItem`, `NSMenu`, `NSMenuItem`, `NSMenuItem.separator()` |
| Typography | System | `.menu` font via `NSFont.menuFont(ofSize:)`, `.menuBarFont(ofSize:)` |
| Accessibility | AppKit | `NSAccessibility` protocol, `accessibilityLabel`, `accessibilityRole`, VoiceOver |
| Appearance | System | Automatic light/dark mode, high contrast via `NSAppearance` |

**Closest existing screens:** N/A, no prior surfaces exist. Reference patterns from macOS system menu extras (Wi-Fi, Bluetooth, Focus) for idiom alignment.

---

## Flows

### Flow: Launch

1. The process starts through Finder, Spotlight, or another standard macOS launch path.
2. The application registers as an accessory (`LSUIElement = YES`), suppressing the Dock icon.
3. The status item appears in the **inactive** state.
4. No window opens and no assertion is created.
5. The menu-bar item is available to pointer, keyboard, and VoiceOver users.

**Outcome:** The Mac follows its normal sleep settings.

---

### Flow: Change Open at Login

1. The user right-clicks the status item and selects **Open at Login**.
2. When disabled, Zzzap registers its main app with macOS Service Management and the item becomes checked.
3. When enabled, Zzzap unregisters its main app and the item becomes unchecked.
4. If macOS requires approval, the item says **Open at Login (Approval Required)** and selecting it opens Login Items settings.
5. If registration or removal fails, the item keeps the system's current checked state and offers the failed action again.

**Outcome when enabled:** macOS launches Zzzap after the user signs in, and Zzzap starts inactive without creating a power assertion.
**Outcome when disabled:** macOS does not launch Zzzap at login.

---

### Flow: Activate (Keep Awake)

1. The user clicks the inactive status item.
2. The application attempts to acquire `kIOPMAssertPreventUserIdleSystemSleep`.
3. On success, the state becomes **active** and the status item updates.
4. On failure, the state becomes **activation failure** and the status item changes to the warning symbol. Right-clicking the status item shows the error and retry command.

The user can also right-click the status item and select **Keep Mac Awake**.

**Outcome on success:** Idle system sleep is prevented while display sleep and locking remain unchanged.
**Outcome on failure:** The Mac follows its normal sleep settings and the application never claims otherwise.

---

### Flow: Deactivate (Allow Sleep)

1. The user clicks the active status item.
2. The application attempts to release its assertion.
3. On success, the state becomes **inactive** and the status item updates.
4. On failure, the state becomes **release failure**, retains the assertion identifier, and remains logically active. Right-clicking the status item shows the error and retry command.

The user can also right-click the status item and select **Allow Mac to Sleep**.

**Outcome on success:** The Mac resumes normal idle-sleep behavior immediately.
**Outcome on failure:** Zzzap conservatively reports that it may still be preventing idle sleep.

---

### Flow: Retry After Activation Failure

1. The user clicks the warning status item, or right-clicks it and selects **Try Again**.
2. The application retries assertion acquisition.
3. Success enters **active**; failure remains in **activation failure**.

---

### Flow: Retry After Release Failure

1. The user clicks the warning status item, or right-clicks it and selects **Try Again**.
2. The application retries assertion release using the retained identifier.
3. Success enters **inactive**; failure remains in **release failure**.

---

### Flow: Quit

1. The user right-clicks the status item and selects **Quit Zzzap**.
2. If an assertion identifier is held, the application makes a final release attempt.
3. The application terminates even if that attempt fails because macOS removes process-owned assertions when the process exits.

**Outcome:** The process exits, no wake state persists, and normal sleep behavior resumes. The system-managed **Open at Login** choice remains unchanged.

---

### Flow: External Termination

1. During graceful termination, `applicationWillTerminate` makes a final release attempt.
2. During abrupt termination, the process exits without app-level cleanup and macOS removes its process-owned assertion.
3. The application installs no custom signal handlers.

**Outcome:** The assertion does not survive the process.

---

## Surfaces

### Surface: Status Item (Menu Bar Icon)

The status item is the only persistent visual element. It must communicate state without relying on color alone, per WCAG and macOS accessibility guidelines.

#### Visual Direction: Coffee Mug Theme

The coffee mug is the universal symbol for staying awake: playful, happy, and immediately understood. A filled mug means caffeinated and alert; an outlined mug means ready for coffee but resting for now. This theme is:

- **Playful and memorable:** Coffee is a cheerful morning ritual everyone recognizes
- **Semantically clear:** Caffeinated = awake, not caffeinated = can sleep
- **Display-neutral:** A coffee mug has no implication of screen brightness or display state
- **Distinctive:** Not the typical sleep/wake moon/sun iconography

#### State Matrix

| State | SF Symbol | Accessibility Label | Tooltip | Visual Distinction |
|-------|-----------|---------------------|---------|-------------------|
| **Inactive** | `mug` | "Zzzap, inactive, your Mac can sleep" | "Zzzap: Your Mac can sleep" | Outlined mug (empty) |
| **Active** | `mug.fill` | "Zzzap, active, keeping your Mac awake" | "Zzzap: Keeping your Mac awake" | Filled mug (caffeinated) |
| **Activation failure** | `exclamationmark.triangle` | "Zzzap, error, your Mac can sleep" | "Zzzap: Couldn't keep your Mac awake" | Warning triangle glyph |
| **Release failure** | `exclamationmark.triangle` | "Zzzap, error, your Mac may still be kept awake" | "Zzzap: Couldn't allow your Mac to sleep" | Warning triangle glyph |

**Symbol rationale:**
- `mug`: Outlined coffee mug signals "ready but not active," your Mac can rest until you need it caffeinated. Available macOS 12+ (SF Symbols 3.0), verified on macOS 13.
- `mug.fill`: Filled mug signals "caffeinated and alert," your Mac will not idle-sleep. The filled glyph provides clear visual distinction from the outlined inactive state. Available macOS 12+ (SF Symbols 3.0), verified on macOS 13.
- `exclamationmark.triangle`: Standard system warning idiom used for either failure; the tooltip and accessibility label state the consequence.

**Behavior:**
- **Click:** Performs the current primary action: enable, disable, or retry
- **Right-click or Control-click:** Opens the associated contextual `NSMenu`
- **VoiceOver focus:** Announces accessibility label
- **VoiceOver activate:** Performs the current primary action
- **VoiceOver show menu:** Opens the contextual menu

**Appearance adaptation:**
- Symbols render in template mode, inheriting menu bar foreground color
- Automatic light/dark mode support via `NSImage.isTemplate = true`
- High-contrast mode: System handles increased stroke weight

**Responsive:** N/A, system-managed symbol size and menu-bar spacing

**Focus order:** Status item is a single focusable element in the menu bar region

**Copy owner:** Defined in this spec

---

### Surface: Status Menu

The menu provides state explanation, the wake command, the **Open at Login** setting, and quit. It uses no submenus or separate settings window.

#### Menu Structure by State

**Inactive State:**

```
+---------------------------------------------+
| Your screen can still turn off and lock.    |  <- Guidance (disabled, informational)
+---------------------------------------------+
| Keep Mac Awake                              |  <- Primary command
+---------------------------------------------+
| [ ] Open at Login                           |  <- Login-item setting
+---------------------------------------------+
| Quit Zzzap                                  |  <- Quit command
+---------------------------------------------+
```

**Active State:**

```
+---------------------------------------------+
| Your screen can still turn off and lock.    |  <- Guidance (disabled, informational)
+---------------------------------------------+
| Allow Mac to Sleep                          |  <- Primary command
+---------------------------------------------+
| [x] Open at Login                           |  <- Login-item setting, independently enabled
+---------------------------------------------+
| Quit Zzzap                                  |  <- Quit command
+---------------------------------------------+
```

**Activation Failure State:**

```
+---------------------------------------------+
| Couldn't keep your Mac awake.               |  <- Error message (disabled, system-styled)
+---------------------------------------------+
| Try Again                                   |  <- Retry acquisition
+---------------------------------------------+
| [ ] Open at Login                           |  <- Login-item setting
+---------------------------------------------+
| Quit Zzzap                                  |  <- Quit command
+---------------------------------------------+
```

**Release Failure State:**

```
+---------------------------------------------+
| Couldn't allow your Mac to sleep.           |  <- Error message (disabled, system-styled)
+---------------------------------------------+
| Try Again                                   |  <- Retry release
+---------------------------------------------+
| [ ] Open at Login                           |  <- Login-item setting
+---------------------------------------------+
| Quit Zzzap                                  |  <- Quit command
+---------------------------------------------+
```

The **Open at Login** checkmark is independent of wake state; the examples show both values across the state diagrams.

#### State Matrix: Menu Items

| Item | State | Title | Enabled | Key Equivalent | Accessibility Label |
|------|-------|-------|---------|----------------|---------------------|
| Guidance (inactive/active) | Inactive, Active | "Your screen can still turn off and lock." | No | (none) | "Information: Your screen can still turn off and lock" |
| Activation error | Activation failure | "Couldn't keep your Mac awake." | No | (none) | "Error: Couldn't keep your Mac awake" |
| Release error | Release failure | "Couldn't allow your Mac to sleep." | No | (none) | "Error: Couldn't allow your Mac to sleep" |
| Primary (inactive) | Inactive | "Keep Mac Awake" | Yes | (none) | "Keep Mac Awake" |
| Primary (active) | Active | "Allow Mac to Sleep" | Yes | (none) | "Allow Mac to Sleep, currently active" |
| Retry acquisition | Activation failure | "Try Again" | Yes | (none) | "Try keeping the Mac awake again" |
| Retry release | Release failure | "Try Again" | Yes | (none) | "Try allowing the Mac to sleep again" |
| Open at login | Disabled | "Open at Login" | Yes, unchecked | (none) | "Open at Login, disabled" |
| Open at login | Enabled | "Open at Login" | Yes, checked | (none) | "Open at Login, enabled" |
| Open at login | Approval required | "Open at Login (Approval Required)" | Yes, unchecked | (none) | "Open at Login, approval required, opens Login Items settings" |
| Open at login | Unavailable | "Open at Login Unavailable" | No | (none) | "Open at Login unavailable" |
| Open at login retry | Registration failed | "Try Enabling Open at Login" | Yes, unchecked | (none) | "Open at Login could not be enabled, try again" |
| Open at login retry | Removal failed | "Try Disabling Open at Login" | Yes, checked | (none) | "Open at Login could not be disabled, try again" |
| Quit | All | "Quit Zzzap" | Yes | Cmd+Q | "Quit Zzzap" |

**Guidance copy rationale:** "Your screen can still turn off and lock." is:
- Clear about both display sleep and screen locking
- Personal ("your" addresses the user directly, warmer tone)
- Affirmative (what *does* happen, not what does not)
- Uses plain language ("dims and locks") over technical terms
- Period at end signals it is informational, not a command

**Error copy rationale:** Both failure messages:
- State which requested action failed and its consequence
- Use personal, concise language with no technical error code
- Depend on explicit copy and the warning symbol rather than custom color

**Menu keyboard behavior:**
- Arrow keys navigate items
- Return/Space activates highlighted item
- Escape closes menu
- Cmd+Q quits application (standard app shortcut, works when menu is open)

**Focus order (VoiceOver):**
1. Guidance/error text (read as informational)
2. Primary wake command
3. Open at Login
4. Quit command

**Responsive:** Menu width adapts to content; macOS manages minimum/maximum

**Copy owner:** Defined in this spec

---

## State Transitions

| Current state | User action | Successful result | Failed result |
|---------------|-------------|-------------------|---------------|
| Inactive | Click or Keep Mac Awake | Active | Activation failure |
| Activation failure | Click or Try Again | Active | Activation failure |
| Active | Click or Allow Mac to Sleep | Inactive | Release failure |
| Release failure | Click or Try Again | Inactive | Release failure |
| Any | Quit Zzzap | Terminated | Terminated after best-effort release |

| Current login-item status | User action | Result |
|---------------------------|-------------|--------|
| Disabled | Open at Login | Register main app |
| Enabled | Open at Login | Unregister main app |
| Approval required | Open at Login (Approval Required) | Open Login Items settings |
| Unavailable | Open at Login Unavailable | No action |
| Registration or removal failed | Retry item | Retry the failed action |

Acquisition and release are synchronous operations with no separately rendered loading state.
The status item remains in its previous truthful state until the operation returns.
Activation failure is logically inactive.
Release failure is logically active because the assertion identifier remains held.
Abrupt process termination relies on macOS process ownership to remove the assertion.

---

## Accessibility Specification

### VoiceOver Announcements

| Event | Announcement |
|-------|--------------|
| Status item focused | "[Accessibility label], menu bar extra" |
| Status item activated | Performs the current primary action |
| Contextual menu opened | "Zzzap menu, [item count] items" |
| Guidance item focused | "Information: Your screen can still turn off and lock" |
| Activation error focused | "Error: Couldn't keep your Mac awake" |
| Release error focused | "Error: Couldn't allow your Mac to sleep" |
| Open at Login focused | Announces its checked, unchecked, approval-required, unavailable, or retry label |
| Command activated | "[Command name], activated" followed by menu close |
| State change to active | (No automatic announcement; user must re-focus status item) |
| State change to inactive | (No automatic announcement; user must re-focus status item) |

### Keyboard Navigation

| Context | Key | Action |
|---------|-----|--------|
| Menu bar | Arrow keys | Move between status items |
| Menu bar | Space/Return | Perform the focused status item's primary action |
| Menu bar | VoiceOver show-menu action | Open the focused status item's contextual menu |
| Menu open | Up/Down | Navigate menu items |
| Menu open | Return/Space | Activate highlighted item |
| Menu open | Escape | Close menu |
| Menu open | Cmd+Q | Quit application |
| Any | Cmd+Tab | Switch apps (standard, not intercepted) |

### Accessibility Attributes (NSAccessibility)

**Status Item:**
- `accessibilityRole`: `.menuBarItem`
- `accessibilityLabel`: Dynamic per state (see Status Item state matrix)
- `accessibilityValue`: nil (state is in label)
- `isAccessibilityElement`: true

**Menu Items:**
- Guidance/error items: `isEnabled = false`, `accessibilityRole`: `.staticText`
- Command items: `isEnabled = true`, `accessibilityRole`: `.menuItem`

### Reduced Motion

No animations are specified. State changes are immediate. If future versions add transitions, they must respect `NSWorkspace.shared.accessibilityDisplayShouldReduceMotion`.

### Increase Contrast

- Status item symbols render in template mode; system applies high-contrast treatment
- Menu text uses standard system styling and contrast behavior

---

## Appearance States

### Light/Dark Mode

| Element | Light Mode | Dark Mode |
|---------|------------|-----------|
| Status item symbol | Black glyph (template) | White glyph (template) |
| Menu background | System menu background | System menu background |
| Menu text | System label color | System label color |
| Disabled guidance | System secondary label | System secondary label |
| Error text | System disabled label | System disabled label |

**Implementation:** Use standard `NSMenuItem` appearance without custom text colors.

### High Contrast

System handles automatically when "Increase contrast" is enabled in Accessibility settings:
- Menu items gain stronger visual separation
- Text contrast increases
- Status item symbol stroke may thicken

### Menu Bar Appearance Variants

The status item must remain legible across:
- Standard light menu bar
- Standard dark menu bar
- Translucent menu bar (desktop picture shows through)
- Active (white background highlight when menu is open)

**Implementation:** `NSImage.isTemplate = true` ensures correct adaptation.

---

## New system pieces needed

None. All required primitives exist in AppKit and SF Symbols:
- `NSStatusItem`, `NSStatusBarButton`, `NSMenu`, `NSMenuItem`: standard AppKit
- SF Symbols `mug`, `mug.fill`, `exclamationmark.triangle`: available macOS 12+ (SF Symbols 3.0), verified on macOS 13
- Semantic colors and template images: system-provided

**Design decisions (resolved):**

1. **Symbol selection (resolved):** Coffee mug theme selected. `mug` (inactive), `mug.fill` (active), `exclamationmark.triangle` (failure). The coffee metaphor is playful, universally understood, and does not imply display brightness. Both mug symbols render clearly at menu bar size in regular weight.

2. **Checkmark usage (resolved):** No checkmark. The active command is the action **Allow Mac to Sleep**, not a checked state label. The filled status icon communicates current state.

3. **Error text color (resolved):** Use standard disabled menu-item styling. The failure status icon and explicit error copy communicate failure without custom attributed text or color dependence.

4. **Symbol weight (resolved):** Regular weight. The `mug` and `mug.fill` symbols use system-managed sizing and match the visual weight of other menu-bar items.

---

## Resolved design questions

All visual design questions have been resolved with the coffee mug direction (September 2026).

1. **Symbol selection (resolved):** Coffee mug theme. `mug` for inactive, `mug.fill` for active, `exclamationmark.triangle` for failure. The coffee metaphor is playful, happy, and universally understood as "staying awake" without implying display brightness. All symbols verified available on macOS 13 (SF Symbols 3.0+).

2. **Checkmark rendering (resolved):** No checkmark. The dynamic command title states the next action, while the status icon communicates current state.

3. **Error text color (resolved):** Standard disabled menu-item styling. Failure remains clear through the warning status icon and explicit copy.

4. **Symbol weight (resolved):** Regular weight with system-managed sizing.

---

## Mockups

Not applicable. This spec is complete without mockups. Visual validation occurs during implementation via VoiceOver testing and appearance mode testing.
