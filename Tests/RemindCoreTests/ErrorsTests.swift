import Testing

@testable import RemindCore

struct ErrorsTests {
  @Test("Error descriptions contain relevant details")
  func descriptions() {
    let accessDenied = RemindCoreError.accessDenied.localizedDescription
    #expect(accessDenied.contains("Reminders"))
    #expect(accessDenied.contains("denied"))

    let writeOnly = RemindCoreError.writeOnlyAccess.localizedDescription
    #expect(writeOnly.contains("write-only"))
    #expect(writeOnly.contains("Full Access"))

    let listNotFound = RemindCoreError.listNotFound("Work").localizedDescription
    #expect(listNotFound.contains("Work"))
    #expect(listNotFound.contains("not found"))

    let reminderNotFound = RemindCoreError.reminderNotFound("abc123").localizedDescription
    #expect(reminderNotFound.contains("abc123"))

    let ambiguous = RemindCoreError.ambiguousIdentifier("abcd", matches: ["abcd1", "abcd2"]).localizedDescription
    #expect(ambiguous.contains("abcd"))
    #expect(ambiguous.contains("abcd1"))
    #expect(ambiguous.contains("abcd2"))

    let invalidId = RemindCoreError.invalidIdentifier("x").localizedDescription
    #expect(invalidId.contains("x"))
    #expect(invalidId.contains("Invalid"))

    let invalidDate = RemindCoreError.invalidDate("bad").localizedDescription
    #expect(invalidDate.contains("bad"))

    let unsupported = RemindCoreError.unsupported("nope").localizedDescription
    #expect(unsupported == "nope")

    let failed = RemindCoreError.operationFailed("fail").localizedDescription
    #expect(failed == "fail")
  }
}
