import Commander
import Foundation
import RemindCore
import TestSupport
import Testing

@testable import remindctl

struct StdinBatchTests {
  private struct FakeStdinReader: StdinReading {
    let lines: [String]
    func readLines() -> [String] { lines }
  }

  private static let workList = ReminderList(id: "list-1", title: "Work")

  private func makeStore() async -> InMemoryReminderStore {
    InMemoryReminderStore(
      lists: [Self.workList],
      reminders: [],
      authorizationStatus: .fullAccess,
      defaultListName: "Work"
    )
  }

  private func runtime(_ values: ParsedValues) -> RuntimeOptions {
    RuntimeOptions(parsedValues: values)
  }

  // MARK: - add

  @Test func addReadsTitlesFromStdinAndCreatesReminderPerLine() async throws {
    let store = await makeStore()
    let stdin = FakeStdinReader(lines: ["Buy milk", "Call dentist", "Pick up mail"])
    let spec = AddCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(positional: ["-"], options: [:], flags: [])

    try await spec.run(values, runtime(values))

    let created = try await store.reminders(in: "Work")
    #expect(created.count == 3)
    #expect(created.map(\.title).sorted() == ["Buy milk", "Call dentist", "Pick up mail"])
  }

  @Test func addAppliesSharedFlagsToAllStdinTitles() async throws {
    let store = await makeStore()
    let stdin = FakeStdinReader(lines: ["A", "B"])
    let spec = AddCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(
      positional: ["-"],
      options: [Labels.priority: ["high"], Labels.list: ["Work"]],
      flags: []
    )

    try await spec.run(values, runtime(values))

    let created = try await store.reminders(in: "Work")
    #expect(created.count == 2)
    #expect(created.allSatisfy { $0.priority == .high })
  }

  @Test func addThrowsWhenStdinIsEmpty() async throws {
    let store = await makeStore()
    let stdin = FakeStdinReader(lines: [])
    let spec = AddCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(positional: ["-"], options: [:], flags: [])

    await #expect(throws: (any Error).self) {
      try await spec.run(values, runtime(values))
    }
  }

  @Test func addStopsAtFirstErrorInBatch() async throws {
    let store = await makeStore()
    let stdin = FakeStdinReader(lines: ["First", "Second"])
    let spec = AddCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(
      positional: ["-"],
      options: [Labels.list: ["NonExistentList"]],
      flags: []
    )

    await #expect(throws: (any Error).self) {
      try await spec.run(values, runtime(values))
    }

    let created = try await store.reminders(in: "Work")
    #expect(created.isEmpty)
  }

  @Test func addSingleTitleStillWorks() async throws {
    let store = await makeStore()
    let spec = AddCommand.spec(store: store)
    let values = ParsedValues(positional: ["Just one"], options: [:], flags: [])

    try await spec.run(values, runtime(values))

    let created = try await store.reminders(in: "Work")
    #expect(created.count == 1)
    #expect(created[0].title == "Just one")
  }

  private static func reminder(id: String, title: String) -> ReminderItem {
    ReminderItem(
      id: id,
      title: title,
      notes: nil,
      isCompleted: false,
      completionDate: nil,
      priority: .none,
      dueDate: nil,
      listID: "list-1",
      listName: "Work"
    )
  }

  // MARK: - complete

  @Test func completeReadsIDsFromStdin() async throws {
    let r1 = Self.reminder(id: "id-AAAA", title: "A")
    let r2 = Self.reminder(id: "id-BBBB", title: "B")
    let store = InMemoryReminderStore(lists: [Self.workList], reminders: [r1, r2])
    let stdin = FakeStdinReader(lines: ["id-AAAA", "id-BBBB"])
    let spec = CompleteCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(positional: ["-"], options: [:], flags: [])

    try await spec.run(values, runtime(values))

    let all = try await store.reminders(in: String?.none)
    for item in all { #expect(item.isCompleted) }
  }

  // MARK: - delete

  @Test func deleteReadsIDsFromStdin() async throws {
    let r1 = Self.reminder(id: "id-AAAA", title: "A")
    let r2 = Self.reminder(id: "id-BBBB", title: "B")
    let store = InMemoryReminderStore(lists: [Self.workList], reminders: [r1, r2])
    let stdin = FakeStdinReader(lines: ["id-AAAA"])
    let spec = DeleteCommand.spec(store: store, stdin: stdin)
    let values = ParsedValues(positional: ["-"], options: [:], flags: [Labels.force])

    try await spec.run(values, runtime(values))

    let remaining = try await store.reminders(in: String?.none)
    #expect(remaining.count == 1)
    #expect(remaining[0].id == "id-BBBB")
  }
}
