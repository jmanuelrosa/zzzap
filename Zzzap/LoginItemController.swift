import ServiceManagement

@MainActor
final class LoginItemController {
  enum Status: Equatable, Sendable {
    case disabled
    case enabled
    case requiresApproval
    case unavailable

    init(systemStatus: SMAppService.Status) {
      switch systemStatus {
      case .notRegistered, .notFound:
        // Let Service Management decide whether registration is possible when the user opts in.
        self = .disabled
      case .enabled:
        self = .enabled
      case .requiresApproval:
        self = .requiresApproval
      @unknown default:
        self = .unavailable
      }
    }
  }

  private let service: LoginItemServicing
  private var failedStatus: Status?

  var status: Status {
    service.status
  }

  var presentation: Status.Presentation {
    guard failedStatus == status else { return status.presentation }

    switch status {
    case .disabled:
      return Status.Presentation(
        title: "Try Enabling Open at Login",
        isChecked: false,
        isEnabled: true,
        accessibilityLabel: "Open at Login could not be enabled, try again"
      )
    case .enabled:
      return Status.Presentation(
        title: "Try Disabling Open at Login",
        isChecked: true,
        isEnabled: true,
        accessibilityLabel: "Open at Login could not be disabled, try again"
      )
    case .requiresApproval, .unavailable:
      return status.presentation
    }
  }

  convenience init() {
    self.init(service: SystemLoginItemService())
  }

  init(service: LoginItemServicing) {
    self.service = service
  }

  func refresh() {
    if failedStatus != status {
      failedStatus = nil
    }
  }

  func toggle() throws {
    let currentStatus = status

    do {
      switch currentStatus {
      case .disabled:
        try service.register()
      case .enabled:
        try service.unregister()
      case .requiresApproval:
        service.openSystemSettings()
      case .unavailable:
        return
      }
      failedStatus = nil
    } catch {
      failedStatus = currentStatus
      throw error
    }
  }
}

extension LoginItemController.Status {
  struct Presentation: Equatable, Sendable {
    let title: String
    let isChecked: Bool
    let isEnabled: Bool
    let accessibilityLabel: String
  }

  var presentation: Presentation {
    switch self {
    case .disabled:
      Presentation(
        title: "Open at Login",
        isChecked: false,
        isEnabled: true,
        accessibilityLabel: "Open at Login, disabled"
      )
    case .enabled:
      Presentation(
        title: "Open at Login",
        isChecked: true,
        isEnabled: true,
        accessibilityLabel: "Open at Login, enabled"
      )
    case .requiresApproval:
      Presentation(
        title: "Open at Login (Approval Required)",
        isChecked: false,
        isEnabled: true,
        accessibilityLabel: "Open at Login, approval required, opens Login Items settings"
      )
    case .unavailable:
      Presentation(
        title: "Open at Login Unavailable",
        isChecked: false,
        isEnabled: false,
        accessibilityLabel: "Open at Login unavailable"
      )
    }
  }
}

@MainActor
protocol LoginItemServicing: AnyObject {
  var status: LoginItemController.Status { get }

  func register() throws
  func unregister() throws
  func openSystemSettings()
}

@MainActor
private final class SystemLoginItemService: LoginItemServicing {
  private let service = SMAppService.mainApp

  var status: LoginItemController.Status {
    .init(systemStatus: service.status)
  }

  func register() throws {
    try service.register()
  }

  func unregister() throws {
    try service.unregister()
  }

  func openSystemSettings() {
    SMAppService.openSystemSettingsLoginItems()
  }
}
