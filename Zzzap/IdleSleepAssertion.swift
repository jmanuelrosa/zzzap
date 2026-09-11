import Foundation
import IOKit.pwr_mgt

protocol IdleSleepAsserting: AnyObject {
  var isActive: Bool { get }

  func acquire() throws
  func release() throws
}

final class IdleSleepAssertion: IdleSleepAsserting {
  enum Failure: Error, Equatable {
    case acquisition(IOReturn)
    case release(IOReturn)
  }

  private var assertionID: IOPMAssertionID?

  var isActive: Bool {
    assertionID != nil
  }

  func acquire() throws {
    guard assertionID == nil else { return }

    var newAssertionID = IOPMAssertionID(kIOPMNullAssertionID)
    let result = IOPMAssertionCreateWithName(
      kIOPMAssertPreventUserIdleSystemSleep as CFString,
      IOPMAssertionLevel(kIOPMAssertionLevelOn),
      "Zzzap is keeping this Mac awake" as CFString,
      &newAssertionID
    )
    guard result == kIOReturnSuccess else {
      throw Failure.acquisition(result)
    }

    assertionID = newAssertionID
  }

  func release() throws {
    guard let assertionID else { return }

    let result = IOPMAssertionRelease(assertionID)
    guard result == kIOReturnSuccess else {
      throw Failure.release(result)
    }

    self.assertionID = nil
  }

  deinit {
    guard let assertionID else { return }
    _ = IOPMAssertionRelease(assertionID)
  }
}
