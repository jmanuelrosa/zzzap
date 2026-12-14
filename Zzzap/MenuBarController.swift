import AppKit
import OSLog

@MainActor
final class MenuBarController: NSObject {
  private static let logger = Logger(
    subsystem: Bundle.main.bundleIdentifier ?? "", category: "LoginItem"
  )

  private let wakeController: WakeController
  private let loginItemController: LoginItemController
  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let statusMenu = NSMenu()
  private let informationItem = NSMenuItem()
  private let primaryItem = NSMenuItem()
  private let openAtLoginItem = NSMenuItem()

  init(wakeController: WakeController, loginItemController: LoginItemController) {
    self.wakeController = wakeController
    self.loginItemController = loginItemController
    super.init()
    configureMenu()
    render()
  }

  private func configureMenu() {
    informationItem.isEnabled = false

    primaryItem.target = self
    primaryItem.action = #selector(performPrimaryAction)

    openAtLoginItem.target = self
    openAtLoginItem.action = #selector(toggleOpenAtLogin)

    let quitItem = NSMenuItem(
      title: "Quit Zzzap",
      action: #selector(quit),
      keyEquivalent: "q"
    )
    quitItem.target = self

    statusMenu.autoenablesItems = false
    statusMenu.addItem(informationItem)
    statusMenu.addItem(.separator())
    statusMenu.addItem(primaryItem)
    statusMenu.addItem(.separator())
    statusMenu.addItem(openAtLoginItem)
    statusMenu.addItem(.separator())
    statusMenu.addItem(quitItem)

    if let button = statusItem.button {
      button.target = self
      button.action = #selector(handleStatusItemClick)
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
  }

  private func render() {
    let presentation = wakeController.state.presentation
    let image = NSImage(
      systemSymbolName: presentation.symbolName,
      accessibilityDescription: presentation.statusAccessibilityLabel
    )
    image?.isTemplate = true

    if let button = statusItem.button {
      button.image = image
      button.imagePosition = image == nil ? .noImage : .imageOnly
      button.title = image == nil ? presentation.fallbackTitle : ""
      button.toolTip = presentation.tooltip
      button.setAccessibilityLabel(presentation.statusAccessibilityLabel)
    }

    informationItem.title = presentation.informationText
    informationItem.setAccessibilityLabel(presentation.informationAccessibilityLabel)

    primaryItem.title = presentation.primaryTitle
    primaryItem.state = .off
    primaryItem.setAccessibilityLabel(presentation.primaryAccessibilityLabel)

    loginItemController.refresh()
    let loginItemPresentation = loginItemController.presentation
    openAtLoginItem.title = loginItemPresentation.title
    openAtLoginItem.state = loginItemPresentation.isChecked ? .on : .off
    openAtLoginItem.isEnabled = loginItemPresentation.isEnabled
    openAtLoginItem.setAccessibilityLabel(loginItemPresentation.accessibilityLabel)
  }

  @objc private func handleStatusItemClick() {
    guard NSApplication.shared.currentEvent?.type == .rightMouseUp else {
      performPrimaryAction()
      return
    }

    render()
    statusItem.menu = statusMenu
    statusItem.button?.performClick(nil)
    statusItem.menu = nil
  }

  @objc private func performPrimaryAction() {
    switch wakeController.state {
    case .inactive:
      wakeController.enable()
    case .active:
      wakeController.disable()
    case .activationFailure, .releaseFailure:
      wakeController.retry()
    }
    render()
  }

  @objc private func toggleOpenAtLogin() {
    do {
      try loginItemController.toggle()
    } catch {
      let toggleError = error as NSError
      Self.logger.error(
        "Open at Login toggle failed (domain: \(toggleError.domain, privacy: .public), code: \(toggleError.code, privacy: .public))"
      )
      NSSound.beep()
    }
    render()
  }

  @objc private func quit() {
    NSApplication.shared.terminate(nil)
  }
}
