import Foundation
import Testing

@testable import RemindCore

struct RecurrenceRuleTests {
  @Test("Frequency eventKit raw value mapping")
  func frequencyRawValues() {
    #expect(RecurrenceRule.Frequency.daily.eventKitRawValue == 0)
    #expect(RecurrenceRule.Frequency.weekly.eventKitRawValue == 1)
    #expect(RecurrenceRule.Frequency.monthly.eventKitRawValue == 2)
    #expect(RecurrenceRule.Frequency.yearly.eventKitRawValue == 3)
  }

  @Test("Frequency init from eventKit raw value")
  func frequencyFromRawValue() {
    #expect(RecurrenceRule.Frequency(eventKitRawValue: 0) == .daily)
    #expect(RecurrenceRule.Frequency(eventKitRawValue: 1) == .weekly)
    #expect(RecurrenceRule.Frequency(eventKitRawValue: 2) == .monthly)
    #expect(RecurrenceRule.Frequency(eventKitRawValue: 3) == .yearly)
    #expect(RecurrenceRule.Frequency(eventKitRawValue: 99) == nil)
  }

  @Test("Init from eventKit frequency raw value")
  func initFromEventKitRawValue() {
    let rule = RecurrenceRule(eventKitFrequencyRawValue: 1, interval: 2, end: nil)
    #expect(rule != nil)
    #expect(rule?.frequency == .weekly)
    #expect(rule?.interval == 2)
    #expect(rule?.end == nil)
  }

  @Test("Init from invalid eventKit frequency returns nil")
  func initFromInvalidRawValue() {
    let rule = RecurrenceRule(eventKitFrequencyRawValue: 42, interval: 1, end: nil)
    #expect(rule == nil)
  }

  @Test("Interval clamped to minimum 1")
  func intervalClamped() {
    let rule = RecurrenceRule(frequency: .daily, interval: 0)
    #expect(rule.interval == 1)

    let rule2 = RecurrenceRule(frequency: .daily, interval: -5)
    #expect(rule2.interval == 1)
  }

  @Test("Codable roundtrip")
  func codableRoundtrip() throws {
    let endDate = Date(timeIntervalSince1970: 1_800_000_000)
    let original = RecurrenceRule(frequency: .weekly, interval: 3, end: endDate)
    let encoder = JSONEncoder()
    encoder.dateEncodingStrategy = .iso8601
    let data = try encoder.encode(original)
    let decoder = JSONDecoder()
    decoder.dateDecodingStrategy = .iso8601
    let decoded = try decoder.decode(RecurrenceRule.self, from: data)
    #expect(decoded == original)
  }

  @Test("Default interval is 1")
  func defaultInterval() {
    let rule = RecurrenceRule(frequency: .monthly)
    #expect(rule.interval == 1)
  }

  @Test("Equatable conformance")
  func equatable() {
    let a = RecurrenceRule(frequency: .daily, interval: 1)
    let b = RecurrenceRule(frequency: .daily, interval: 1)
    let c = RecurrenceRule(frequency: .weekly, interval: 1)
    #expect(a == b)
    #expect(a != c)
  }

  @Test(
    "All frequencies roundtrip through eventKit raw value",
    arguments: RecurrenceRule.Frequency.allCases
  )
  func allFrequencies(frequency: RecurrenceRule.Frequency) {
    let rawValue = frequency.eventKitRawValue
    let roundTripped = RecurrenceRule.Frequency(eventKitRawValue: rawValue)
    #expect(roundTripped == frequency)
  }
}
