import ServiceManagement
import Testing

@testable import Zzzap

@MainActor
struct LoginItemControllerTests {
  struct PresentationCase: Sendable {
    let status: LoginItemController.Status
    let expected: LoginItemController.Status.Presentation

    static let all = [
      PresentationCase(
        status: .disabled,
        expected: .init(
          title: "Open at Login",
          isChecked: false,
          isEnabled: true,
          accessibilityLabel: "Open at Login, disabled"
        )
      ),
      PresentationCase(
        status: .enabled,
        expected: .init(
          title: "Open at Login",
          isChecked: true,
          isEnabled: true,
          accessibilityLabel: "Open at Login, enabled"
        )
      ),
      PresentationCase(
        status: .requiresApproval,
        expected: .init(
          title: "Open at Login (Approval Required)",
          isChecked: false,
          isEnabled: true,
          accessibilityLabel: "Open at Login, approval required, opens Login Items settings"
        )
      ),
      PresentationCase(
        status: .unavailable,
        expected: .init(
          title: "Open at Login Unavailable",
          isChecked: false,
          isEnabled: false,
          accessibilityLabel: "Open at Login unavailable"
        )
      ),
    ]
  }

  @Test(arguments: [SMAppService.Status.notFound, .notRegistered])
  func registrationWaitsForUserActionAndSystemStatus(systemStatus: SMAppService.Status) throws {
    let service = FakeLoginItemService(status: .init(systemStatus: systemStatus))
    let controller = LoginItemController(service: service)
    controller.refresh()

    #expect(service.registerCount == 0)
    #expect(controller.presentation.isEnabled)
    #expect(!controller.presentation.isChecked)

    try controller.toggle()

    #expect(service.registerCount == 1)
    #expect(!controller.presentation.isChecked)

    service.status = .init(systemStatus: .enabled)
    controller.refresh()

    #expect(controller.presentation.isEnabled)
    #expect(controller.presentation.isChecked)
  }

  @Test
  func disablingUnregistersTheMainApp() throws {
    let service = FakeLoginItemService(status: .enabled)
    let controller = LoginItemController(service: service)

    try controller.toggle()

    #expect(service.unregisterCount == 1)
    #expect(controller.status == .disabled)
  }

  @Test
  func approvalRequiredOpensLoginItemSettings() throws {
    let service = FakeLoginItemService(status: .requiresApproval)
    let controller = LoginItemController(service: service)

    try controller.toggle()

    #expect(service.openSystemSettingsCount == 1)
    #expect(service.registerCount == 0)
    #expect(service.unregisterCount == 0)
  }

  @Test
  func unavailableServicePerformsNoAction() throws {
    let service = FakeLoginItemService(status: .unavailable)
    let controller = LoginItemController(service: service)

    try controller.toggle()

    #expect(service.registerCount == 0)
    #expect(service.unregisterCount == 0)
    #expect(service.openSystemSettingsCount == 0)
  }

  @Test
  func registrationFailureOffersRetry() {
    let service = FakeLoginItemService(status: .disabled, shouldFail: true)
    let controller = LoginItemController(service: service)

    #expect(throws: FakeLoginItemService.Failure.self) {
      try controller.toggle()
    }

    #expect(
      controller.presentation
        == .init(
          title: "Try Enabling Open at Login",
          isChecked: false,
          isEnabled: true,
          accessibilityLabel: "Open at Login could not be enabled, try again"
        )
    )
  }

  @Test
  func unregistrationFailureOffersRetry() {
    let service = FakeLoginItemService(status: .enabled, shouldFail: true)
    let controller = LoginItemController(service: service)

    #expect(throws: FakeLoginItemService.Failure.self) {
      try controller.toggle()
    }

    #expect(
      controller.presentation
        == .init(
          title: "Try Disabling Open at Login",
          isChecked: true,
          isEnabled: true,
          accessibilityLabel: "Open at Login could not be disabled, try again"
        )
    )
  }

  @Test(arguments: PresentationCase.all)
  func statusMapsToItsPresentation(testCase: PresentationCase) {
    #expect(testCase.status.presentation == testCase.expected)
  }
}

@MainActor
private final class FakeLoginItemService: LoginItemServicing {
  enum Failure: Error {
    case operation
  }

  var status: LoginItemController.Status
  private(set) var registerCount = 0
  private(set) var unregisterCount = 0
  private(set) var openSystemSettingsCount = 0
  private let shouldFail: Bool

  init(status: LoginItemController.Status, shouldFail: Bool = false) {
    self.status = status
    self.shouldFail = shouldFail
  }

  func register() throws {
    registerCount += 1
    if shouldFail {
      throw Failure.operation
    }
  }

  func unregister() throws {
    unregisterCount += 1
    if shouldFail {
      throw Failure.operation
    }
    status = .disabled
  }

  func openSystemSettings() {
    openSystemSettingsCount += 1
  }
}
