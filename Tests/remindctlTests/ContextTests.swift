import Foundation
import RemindCore
import TestSupport
import Testing

@testable import remindctl

final class InMemoryContextStore: ContextStoring, @unchecked Sendable {
  private var current: Context
  init(initial: Context = .empty) {
    self.current = initial
  }
  func load() throws -> Context { current }
  func save(_ context: Context) throws { current = context }
  func clear() throws { current = .empty }
}

struct ContextTests {
  @Test func emptyContextHasNoList() {
    let context = Context.empty
    #expect(context.list == nil)
    #expect(context.isEmpty)
  }

  @Test func contextWithListIsNotEmpty() {
    let context = Context(list: "Work")
    #expect(!context.isEmpty)
    #expect(context.list == "Work")
  }

  @Test func contextRoundtripsThroughJSON() throws {
    let original = Context(list: "Personal")
    let encoder = JSONEncoder()
    let data = try encoder.encode(original)
    let decoded = try JSONDecoder().decode(Context.self, from: data)
    #expect(decoded == original)
  }

  @Test func standardStoreWritesReadsAndClears() throws {
    let tmp = FileManager.default.temporaryDirectory
      .appending(path: "remindctl-context-\(UUID().uuidString).json")
    let store = StandardContextStore(fileURL: tmp)

    // Starts empty when file doesn't exist
    #expect(try store.load() == .empty)

    // Save and reload
    try store.save(Context(list: "Work"))
    #expect(try store.load().list == "Work")

    // Clear
    try store.clear()
    #expect(try store.load() == .empty)

    // Clear on missing file is a no-op
    try store.clear()
  }
}
