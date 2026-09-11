import AppKit

@MainActor
final class MenuBarController: NSObject {
  private let wakeController: WakeController
  private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
  private let informationItem = NSMenuItem()
  private let primaryItem = NSMenuItem()

  init(wakeController: WakeController) {
    self.wakeController = wakeController
    super.init()
    configureMenu()
    render()
  }

  private func configureMenu() {
    informationItem.isEnabled = false

    primaryItem.target = self
    primaryItem.action = #selector(performPrimaryAction)

    let quitItem = NSMenuItem(
      title: "Quit Zzzap",
      action: #selector(quit),
      keyEquivalent: "q"
    )
    quitItem.target = self

    let menu = NSMenu()
    menu.autoenablesItems = false
    menu.addItem(informationItem)
    menu.addItem(.separator())
    menu.addItem(primaryItem)
    menu.addItem(.separator())
    menu.addItem(quitItem)
    statusItem.menu = menu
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

  @objc private func quit() {
    NSApplication.shared.terminate(nil)
  }
}
