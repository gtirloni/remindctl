import Foundation

struct Context: Codable, Sendable, Equatable {
  var list: String?

  static let empty = Context(list: nil)

  var isEmpty: Bool { list == nil }
}

protocol ContextStoring: Sendable {
  func load() throws -> Context
  func save(_ context: Context) throws
  func clear() throws
}

struct StandardContextStore: ContextStoring {
  private let fileURL: URL

  init(fileURL: URL? = nil) {
    if let fileURL {
      self.fileURL = fileURL
    } else {
      let base =
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        ?? URL(fileURLWithPath: NSHomeDirectory())
      self.fileURL = base.appending(path: "remindctl/context.json")
    }
  }

  func load() throws -> Context {
    guard FileManager.default.fileExists(atPath: fileURL.path) else {
      return .empty
    }
    let data = try Data(contentsOf: fileURL)
    return try JSONDecoder().decode(Context.self, from: data)
  }

  func save(_ context: Context) throws {
    let directory = fileURL.deletingLastPathComponent()
    try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
    let encoder = JSONEncoder()
    encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
    let data = try encoder.encode(context)
    try data.write(to: fileURL, options: .atomic)
  }

  func clear() throws {
    guard FileManager.default.fileExists(atPath: fileURL.path) else { return }
    try FileManager.default.removeItem(at: fileURL)
  }
}
