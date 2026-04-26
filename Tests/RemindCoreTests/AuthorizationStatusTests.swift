import EventKit
import Testing

@testable import RemindCore

struct AuthorizationStatusTests {
  @Test(
    "EKAuthorizationStatus maps to RemindersAuthorizationStatus",
    arguments: [
      (EKAuthorizationStatus.fullAccess, RemindersAuthorizationStatus.fullAccess),
      (EKAuthorizationStatus.writeOnly, RemindersAuthorizationStatus.writeOnly),
      (EKAuthorizationStatus.denied, RemindersAuthorizationStatus.denied),
      (EKAuthorizationStatus.restricted, RemindersAuthorizationStatus.restricted),
      (EKAuthorizationStatus.notDetermined, RemindersAuthorizationStatus.notDetermined),
    ]
  )
  func mapping(ekStatus: EKAuthorizationStatus, expected: RemindersAuthorizationStatus) {
    #expect(RemindersAuthorizationStatus(eventKitStatus: ekStatus) == expected)
  }

  @Test(
    "Display names",
    arguments: [
      (RemindersAuthorizationStatus.fullAccess, "Full access"),
      (RemindersAuthorizationStatus.writeOnly, "Write-only"),
      (RemindersAuthorizationStatus.denied, "Denied"),
      (RemindersAuthorizationStatus.restricted, "Restricted"),
      (RemindersAuthorizationStatus.notDetermined, "Not determined"),
    ]
  )
  func displayNames(status: RemindersAuthorizationStatus, expected: String) {
    #expect(status.displayName == expected)
  }

  @Test(
    "isAuthorized",
    arguments: [
      (RemindersAuthorizationStatus.fullAccess, true),
      (RemindersAuthorizationStatus.writeOnly, false),
      (RemindersAuthorizationStatus.denied, false),
      (RemindersAuthorizationStatus.restricted, false),
      (RemindersAuthorizationStatus.notDetermined, false),
    ]
  )
  func isAuthorized(status: RemindersAuthorizationStatus, expected: Bool) {
    #expect(status.isAuthorized == expected)
  }
}
