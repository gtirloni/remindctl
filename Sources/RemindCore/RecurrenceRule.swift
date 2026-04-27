import Foundation

public struct RecurrenceRule: Sendable, Codable, Equatable {
  public enum Frequency: String, Sendable, Codable, CaseIterable {
    case daily
    case weekly
    case monthly
    case yearly

    public var eventKitRawValue: Int {
      switch self {
      case .daily: return 0
      case .weekly: return 1
      case .monthly: return 2
      case .yearly: return 3
      }
    }

    public init?(eventKitRawValue: Int) {
      switch eventKitRawValue {
      case 0: self = .daily
      case 1: self = .weekly
      case 2: self = .monthly
      case 3: self = .yearly
      default: return nil
      }
    }
  }

  public let frequency: Frequency
  public let interval: Int
  public let end: Date?

  public init(frequency: Frequency, interval: Int = 1, end: Date? = nil) {
    self.frequency = frequency
    self.interval = max(1, interval)
    self.end = end
  }

  public init?(eventKitFrequencyRawValue: Int, interval: Int, end: Date?) {
    guard let frequency = Frequency(eventKitRawValue: eventKitFrequencyRawValue) else {
      return nil
    }
    self.frequency = frequency
    self.interval = max(1, interval)
    self.end = end
  }
}
