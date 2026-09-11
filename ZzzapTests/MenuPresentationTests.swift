import Testing

@testable import Zzzap

@MainActor
struct MenuPresentationTests {
  struct Case: Sendable {
    let state: WakeController.State
    let expected: WakeController.State.Presentation

    static let all = [
      Case(
        state: .inactive,
        expected: .init(
          symbolName: "mug",
          fallbackTitle: "Zzz",
          statusAccessibilityLabel: "Zzzap, inactive, your Mac can sleep",
          tooltip: "Zzzap: Your Mac can sleep",
          informationText: "Your screen can still turn off and lock.",
          informationAccessibilityLabel: "Information: Your screen can still turn off and lock",
          primaryTitle: "Keep Mac Awake",
          primaryAccessibilityLabel: "Keep Mac Awake"
        )
      ),
      Case(
        state: .active,
        expected: .init(
          symbolName: "mug.fill",
          fallbackTitle: "Zzzap",
          statusAccessibilityLabel: "Zzzap, active, keeping your Mac awake",
          tooltip: "Zzzap: Keeping your Mac awake",
          informationText: "Your screen can still turn off and lock.",
          informationAccessibilityLabel: "Information: Your screen can still turn off and lock",
          primaryTitle: "Allow Mac to Sleep",
          primaryAccessibilityLabel: "Allow Mac to Sleep, currently active"
        )
      ),
      Case(
        state: .activationFailure,
        expected: .init(
          symbolName: "exclamationmark.triangle",
          fallbackTitle: "Zzzap !",
          statusAccessibilityLabel: "Zzzap, error, your Mac can sleep",
          tooltip: "Zzzap: Couldn't keep your Mac awake",
          informationText: "Couldn't keep your Mac awake.",
          informationAccessibilityLabel: "Error: Couldn't keep your Mac awake",
          primaryTitle: "Try Again",
          primaryAccessibilityLabel: "Try keeping the Mac awake again"
        )
      ),
      Case(
        state: .releaseFailure,
        expected: .init(
          symbolName: "exclamationmark.triangle",
          fallbackTitle: "Zzzap !",
          statusAccessibilityLabel: "Zzzap, error, your Mac may still be kept awake",
          tooltip: "Zzzap: Couldn't allow your Mac to sleep",
          informationText: "Couldn't allow your Mac to sleep.",
          informationAccessibilityLabel: "Error: Couldn't allow your Mac to sleep",
          primaryTitle: "Try Again",
          primaryAccessibilityLabel: "Try allowing the Mac to sleep again"
        )
      ),
    ]
  }

  @Test(arguments: Case.all)
  func stateMapsToItsCompletePresentation(testCase: Case) {
    #expect(testCase.state.presentation == testCase.expected)
  }
}
