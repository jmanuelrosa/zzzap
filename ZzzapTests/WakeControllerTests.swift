import Testing

@testable import Zzzap

@MainActor
struct WakeControllerTests {
  @Test
  func startsInactive() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)

    #expect(controller.state == .inactive)
    #expect(!assertion.isActive)
  }

  @Test
  func enablingAcquiresTheAssertionBeforeBecomingActive() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)

    controller.enable()

    #expect(controller.state == .active)
    #expect(assertion.isActive)
  }

  @Test
  func enablingWhileActiveDoesNotAcquireAgain() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)

    controller.enable()
    controller.enable()

    #expect(controller.state == .active)
    #expect(assertion.acquireCount == 1)
  }

  @Test
  func disablingReleasesTheAssertionBeforeBecomingInactive() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)
    controller.enable()

    controller.disable()

    #expect(controller.state == .inactive)
    #expect(!assertion.isActive)
  }

  @Test
  func disablingWhileInactiveDoesNotReleaseAgain() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)

    controller.disable()
    controller.disable()

    #expect(controller.state == .inactive)
    #expect(assertion.releaseCount == 0)
  }

  @Test
  func acquisitionFailureRemainsInactiveAndCanRetry() {
    let assertion = FakeIdleSleepAssertion(acquireShouldFail: true)
    let controller = WakeController(assertion: assertion)

    controller.enable()

    #expect(controller.state == .activationFailure)
    #expect(!assertion.isActive)

    assertion.acquireShouldFail = false
    controller.retry()

    #expect(controller.state == .active)
    #expect(assertion.isActive)
  }

  @Test
  func releaseFailureRemainsLogicallyActiveAndCanRetry() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)
    controller.enable()
    assertion.releaseShouldFail = true

    controller.disable()

    #expect(controller.state == .releaseFailure)
    #expect(assertion.isActive)

    assertion.releaseShouldFail = false
    controller.retry()

    #expect(controller.state == .inactive)
    #expect(!assertion.isActive)
  }

  @Test
  func shutdownReleasesAnActiveAssertion() {
    let assertion = FakeIdleSleepAssertion()
    let controller = WakeController(assertion: assertion)
    controller.enable()

    controller.shutdown()

    #expect(controller.state == .inactive)
    #expect(!assertion.isActive)
  }
}

private final class FakeIdleSleepAssertion: IdleSleepAsserting {
  enum Failure: Error {
    case acquire
    case release
  }

  private(set) var isActive = false
  private(set) var acquireCount = 0
  private(set) var releaseCount = 0
  var acquireShouldFail: Bool
  var releaseShouldFail: Bool

  init(acquireShouldFail: Bool = false, releaseShouldFail: Bool = false) {
    self.acquireShouldFail = acquireShouldFail
    self.releaseShouldFail = releaseShouldFail
  }

  func acquire() throws {
    acquireCount += 1
    if acquireShouldFail {
      throw Failure.acquire
    }
    isActive = true
  }

  func release() throws {
    releaseCount += 1
    if releaseShouldFail {
      throw Failure.release
    }
    isActive = false
  }
}
