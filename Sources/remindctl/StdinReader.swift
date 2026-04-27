import Foundation

protocol StdinReading: Sendable {
  func readLines() -> [String]
}

struct StandardStdinReader: StdinReading {
  func readLines() -> [String] {
    var lines: [String] = []
    while let line = Swift.readLine() {
      let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
      if !trimmed.isEmpty {
        lines.append(trimmed)
      }
    }
    return lines
  }
}
