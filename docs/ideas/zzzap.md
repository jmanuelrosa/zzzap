# Zzzap

## Problem Statement

How might we give any Mac user one obvious, trustworthy control that prevents computer sleep without affecting display sleep or screen locking?

## Recommended Direction

Build a native menu-bar utility with one explicit state-changing command: **Keep Mac Awake** when inactive and **Allow Mac to Sleep** when active.
The menu-bar icon must make the current state immediately recognizable.
The secondary commands are **Open at Login** and **Quit Zzzap**.

Active mode lasts only for the current app session.
Quitting the app, logging out, or restarting the Mac restores normal sleep behavior.
The optional login launch starts inactive, preserving the safety and predictability of session-only wake state.

The app should make a narrow performance promise: it adds negligible overhead beyond the unavoidable energy cost of keeping the computer awake.
It performs no polling, networking, analytics, or unrelated background work.

## Key Assumptions to Validate

- [ ] Users can distinguish active and inactive states without opening the menu. Test alternative icons with a small usability study.
- [ ] Users understand that the display may turn off and lock while the computer remains awake. Test the wording with non-technical Mac users.
- [ ] Session-only behavior feels safe rather than broken. Verify that users expect normal sleep behavior to return after quitting or restarting.
- [ ] Users accept the documented first-launch Gatekeeper step required by an unnotarized direct download.
- [ ] The utility produces no meaningful CPU usage or periodic wakeups while idle. Verify with macOS performance and energy tools.

## MVP Scope

- Native macOS menu-bar app
- No Dock icon and no application window
- Explicit **Keep Mac Awake** and **Allow Mac to Sleep** states
- Menu-bar icon that visibly reflects the current state
- Prevent computer idle sleep only
- Preserve normal display sleep and screen locking
- Reset to normal sleep when the app session ends
- Optional system-managed launch at login
- Accessible labels and keyboard-operable menu commands
- Universal ad-hoc-signed ZIP for direct download, following Triage's distribution model

## Not Doing (and Why)

- **Timers and session durations** - they introduce configuration into a one-choice product.
- **Automatic rules** - users should never wonder why their Mac is awake.
- **State restoration after restart** - session-only behavior is safer and was deliberately chosen.
- **Preventing display sleep or locking** - this is outside the product's single job.
- **Battery thresholds** - automatic overrides would make the enabled state unreliable.
- **Preferences window** - the single **Open at Login** setting belongs in the status menu.
- **Statistics, notifications, analytics, or accounts** - none help perform the core job.
- **Automatic updates** - defer until distribution volume justifies the additional machinery.
- **Mac App Store release** - direct distribution is the first target.

## Open Questions

- What is the minimum supported macOS version?
- What icon treatment communicates state clearly without adding menu-bar clutter?
- Should the source code be public to strengthen trust?
- Should first launch briefly explain the distinction between computer sleep and display sleep?
- What product name is distinctive and legally usable? **Zzzap** is the chosen v1 name; formal trademark clearance is still open.
