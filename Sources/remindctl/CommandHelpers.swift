import Foundation
import RemindCore

enum CommandHelpers {
  static func parsePriority(_ value: String) throws -> ReminderPriority {
    switch value.lowercased() {
    case "none":
      return .none
    case "low":
      return .low
    case "medium", "med":
      return .medium
    case "high":
      return .high
    default:
      throw RemindCoreError.operationFailed("Invalid priority: \"\(value)\" (use none|low|medium|high)")
    }
  }

  static func parseDueDate(_ value: String) throws -> Date {
    guard let date = DateParsing.parseUserDate(value) else {
      throw RemindCoreError.invalidDate(value)
    }
    return date
  }

  static func parseRecurrence(repeat repeatValue: String?, every everyValue: String?) throws -> RecurrenceRule? {
    guard let repeatValue else { return nil }
    guard let frequency = RecurrenceRule.Frequency(rawValue: repeatValue.lowercased()) else {
      let valid = RecurrenceRule.Frequency.allCases.map(\.rawValue).joined(separator: "|")
      throw RemindCoreError.operationFailed("Invalid repeat value: \"\(repeatValue)\" (use \(valid))")
    }
    var interval = 1
    if let everyValue {
      guard let parsed = Int(everyValue), parsed >= 1 else {
        throw RemindCoreError.operationFailed(
          "Invalid --every value: \"\(everyValue)\" (must be a positive integer)")
      }
      interval = parsed
    }
    return RecurrenceRule(frequency: frequency, interval: interval)
  }
}
