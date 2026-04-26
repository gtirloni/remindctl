import Testing

@testable import RemindCore

struct ReminderFilterParseTests {
  @Test(
    "Parse filter token",
    arguments: [
      ("today", ReminderFilter.today),
      ("tday", ReminderFilter.today),
      ("tomorrow", ReminderFilter.tomorrow),
      ("t", ReminderFilter.tomorrow),
      ("week", ReminderFilter.week),
      ("w", ReminderFilter.week),
      ("overdue", ReminderFilter.overdue),
      ("o", ReminderFilter.overdue),
      ("upcoming", ReminderFilter.upcoming),
      ("u", ReminderFilter.upcoming),
      ("completed", ReminderFilter.completed),
      ("done", ReminderFilter.completed),
      ("c", ReminderFilter.completed),
      ("all", ReminderFilter.all),
      ("a", ReminderFilter.all),
    ]
  )
  func parseToken(input: String, expected: ReminderFilter) {
    #expect(ReminderFiltering.parse(input) == expected)
  }

  @Test("Parse date string returns .date filter")
  func parseDate() {
    let parsed = ReminderFiltering.parse("2026-01-03")
    #expect(parsed != nil)
  }

  @Test("Invalid input returns nil")
  func invalidInput() {
    #expect(ReminderFiltering.parse("nonsense") == nil)
    #expect(ReminderFiltering.parse("") == nil)
  }
}
