import AppKit

@main
@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
  private let idleSleepAssertion = IdleSleepAssertion()
  private var wakeController: WakeController?
  private var menuBarController: MenuBarController?

  static func main() {
    let application = NSApplication.shared
    let delegate = AppDelegate()
    application.delegate = delegate
    application.setActivationPolicy(.accessory)
    withExtendedLifetime(delegate) {
      application.run()
    }
  }

  func applicationDidFinishLaunching(_ notification: Notification) {
    let wakeController = WakeController(assertion: idleSleepAssertion)
    self.wakeController = wakeController
    menuBarController = MenuBarController(
      wakeController: wakeController,
      loginItemController: LoginItemController()
    )
  }

  func applicationWillTerminate(_ notification: Notification) {
    wakeController?.shutdown()
  }
}
