@MainActor
final class WakeController {
  enum State: Equatable, Sendable {
    case inactive
    case active
    case activationFailure
    case releaseFailure
  }

  private(set) var state: State = .inactive
  private let assertion: IdleSleepAsserting

  init(assertion: IdleSleepAsserting) {
    self.assertion = assertion
  }

  func enable() {
    guard state == .inactive else { return }

    do {
      try assertion.acquire()
      state = .active
    } catch {
      state = .activationFailure
    }
  }

  func disable() {
    guard state == .active else { return }

    do {
      try assertion.release()
      state = .inactive
    } catch {
      state = .releaseFailure
    }
  }

  func retry() {
    switch state {
    case .activationFailure:
      state = .inactive
      enable()
    case .releaseFailure:
      state = .active
      disable()
    case .inactive, .active:
      return
    }
  }

  func shutdown() {
    guard assertion.isActive else { return }

    do {
      try assertion.release()
      state = .inactive
    } catch {
      state = .releaseFailure
    }
  }
}

extension WakeController.State {
  struct Presentation: Equatable, Sendable {
    let symbolName: String
    let fallbackTitle: String
    let statusAccessibilityLabel: String
    let tooltip: String
    let informationText: String
    let informationAccessibilityLabel: String
    let primaryTitle: String
    let primaryAccessibilityLabel: String
  }

  var presentation: Presentation {
    switch self {
    case .inactive:
      Presentation(
        symbolName: "mug",
        fallbackTitle: "Zzz",
        statusAccessibilityLabel: "Zzzap, inactive, your Mac can sleep",
        tooltip: "Zzzap: Your Mac can sleep",
        informationText: "Your screen can still turn off and lock.",
        informationAccessibilityLabel: "Information: Your screen can still turn off and lock",
        primaryTitle: "Keep Mac Awake",
        primaryAccessibilityLabel: "Keep Mac Awake"
      )
    case .active:
      Presentation(
        symbolName: "mug.fill",
        fallbackTitle: "Zzzap",
        statusAccessibilityLabel: "Zzzap, active, keeping your Mac awake",
        tooltip: "Zzzap: Keeping your Mac awake",
        informationText: "Your screen can still turn off and lock.",
        informationAccessibilityLabel: "Information: Your screen can still turn off and lock",
        primaryTitle: "Allow Mac to Sleep",
        primaryAccessibilityLabel: "Allow Mac to Sleep, currently active"
      )
    case .activationFailure:
      Presentation(
        symbolName: "exclamationmark.triangle",
        fallbackTitle: "Zzzap !",
        statusAccessibilityLabel: "Zzzap, error, your Mac can sleep",
        tooltip: "Zzzap: Couldn't keep your Mac awake",
        informationText: "Couldn't keep your Mac awake.",
        informationAccessibilityLabel: "Error: Couldn't keep your Mac awake",
        primaryTitle: "Try Again",
        primaryAccessibilityLabel: "Try keeping the Mac awake again"
      )
    case .releaseFailure:
      Presentation(
        symbolName: "exclamationmark.triangle",
        fallbackTitle: "Zzzap !",
        statusAccessibilityLabel: "Zzzap, error, your Mac may still be kept awake",
        tooltip: "Zzzap: Couldn't allow your Mac to sleep",
        informationText: "Couldn't allow your Mac to sleep.",
        informationAccessibilityLabel: "Error: Couldn't allow your Mac to sleep",
        primaryTitle: "Try Again",
        primaryAccessibilityLabel: "Try allowing the Mac to sleep again"
      )
    }
  }
}
