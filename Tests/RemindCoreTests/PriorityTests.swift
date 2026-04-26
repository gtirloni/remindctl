import Testing

@testable import RemindCore

struct PriorityTests {
  @Test(
    "EventKit int maps to ReminderPriority",
    arguments: [
      (0, ReminderPriority.none),
      (1, ReminderPriority.high),
      (2, ReminderPriority.high),
      (4, ReminderPriority.high),
      (5, ReminderPriority.medium),
      (6, ReminderPriority.low),
      (8, ReminderPriority.low),
      (9, ReminderPriority.low),
      (10, ReminderPriority.none),
      (-1, ReminderPriority.none),
    ]
  )
  func fromEventKit(value: Int, expected: ReminderPriority) {
    #expect(ReminderPriority(eventKitValue: value) == expected)
  }

  @Test(
    "ReminderPriority maps to EventKit int",
    arguments: [
      (ReminderPriority.none, 0),
      (ReminderPriority.high, 1),
      (ReminderPriority.medium, 5),
      (ReminderPriority.low, 9),
    ]
  )
  func toEventKit(priority: ReminderPriority, expected: Int) {
    #expect(priority.eventKitValue == expected)
  }
}
