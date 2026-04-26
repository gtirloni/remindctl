import Foundation

public enum DateParsing {
  // MARK: - Cached ISO 8601 format styles (value types, Sendable)

  private static let isoWithFraction: Date.ISO8601FormatStyle =
    .iso8601.year().month().day().time(includingFractionalSeconds: true)

  private static let isoWithoutFraction: Date.ISO8601FormatStyle =
    .iso8601.year().month().day().time(includingFractionalSeconds: false)

  // MARK: - Cached DateFormatters for fixed format strings

  private static let cachedFormatters: [DateFormatter] = {
    let formats = [
      "yyyy-MM-dd",
      "yyyy-MM-dd HH:mm",
      "yyyy-MM-dd HH:mm:ss",
      "MM/dd/yyyy",
      "MM/dd/yyyy HH:mm",
      "dd-MM-yy",
      "dd-MM-yyyy",
    ]
    return formats.map { format in
      let formatter = DateFormatter()
      formatter.locale = Locale(identifier: "en_US_POSIX")
      formatter.timeZone = TimeZone.current
      formatter.dateFormat = format
      return formatter
    }
  }()

  // MARK: - Public API

  public static func parseUserDate(
    _ input: String,
    now: Date = Date(),
    calendar: Calendar = .current
  ) -> Date? {
    let trimmed = input.trimmingCharacters(in: .whitespacesAndNewlines)
    let lower = trimmed.lowercased()

    if let relative = parseRelativeDate(lower, now: now, calendar: calendar) {
      return relative
    }

    if let date = try? Date(trimmed, strategy: isoWithFraction) {
      return date
    }
    if let date = try? Date(trimmed, strategy: isoWithoutFraction) {
      return date
    }

    for formatter in cachedFormatters {
      if let date = formatter.date(from: trimmed) {
        return date
      }
    }

    return nil
  }

  public static func formatDisplay(_ date: Date, calendar: Calendar = .current) -> String {
    date.formatted(
      Date.FormatStyle(
        date: .abbreviated,
        time: .shortened,
        locale: Locale.current,
        calendar: calendar,
        timeZone: calendar.timeZone
      )
    )
  }

  // MARK: - Relative date parsing

  private static func parseRelativeDate(_ input: String, now: Date, calendar: Calendar) -> Date? {
    switch input {
    case "today":
      return calendar.startOfDay(for: now)
    case "tomorrow":
      return calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now))
    case "yesterday":
      return calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: now))
    case "now":
      return now
    default:
      return nil
    }
  }
}
