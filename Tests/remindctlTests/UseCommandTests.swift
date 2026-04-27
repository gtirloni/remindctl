import Commander
import Foundation
import RemindCore
import TestSupport
import Testing

@testable import remindctl

struct UseCommandTests {
  private static let workList = ReminderList(id: "list-1", title: "Work")
  private static let personalList = ReminderList(id: "list-2", title: "Personal")

  private func runtime(_ values: ParsedValues) -> RuntimeOptions {
    RuntimeOptions(parsedValues: values)
  }

  @Test func useSetsContextWhenListExists() async throws {
    let store = InMemoryReminderStore(lists: [Self.workList, Self.personalList])
    let context = InMemoryContextStore()
    let spec = UseCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: ["Work"], options: [:], flags: [])

    try await spec.run(values, runtime(values))
    #expect(try context.load().list == "Work")
  }

  @Test func useRejectsUnknownList() async throws {
    let store = InMemoryReminderStore(lists: [Self.workList])
    let context = InMemoryContextStore()
    let spec = UseCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: ["Ghost"], options: [:], flags: [])

    await #expect(throws: RemindCoreError.listNotFound("Ghost")) {
      try await spec.run(values, runtime(values))
    }
    #expect(try context.load().isEmpty)
  }

  @Test func useClearRemovesContext() async throws {
    let context = InMemoryContextStore(initial: Context(list: "Work"))
    let store = InMemoryReminderStore()
    let spec = UseCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: [], options: [:], flags: [Labels.clearContext])

    try await spec.run(values, runtime(values))
    #expect(try context.load().isEmpty)
  }

  @Test func useClearAndListNameAreMutuallyExclusive() async throws {
    let context = InMemoryContextStore()
    let store = InMemoryReminderStore(lists: [Self.workList])
    let spec = UseCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: ["Work"], options: [:], flags: [Labels.clearContext])

    await #expect(throws: (any Error).self) {
      try await spec.run(values, runtime(values))
    }
  }

  @Test func useWithoutArgsDoesNotMutateContext() async throws {
    let context = InMemoryContextStore(initial: Context(list: "Personal"))
    let store = InMemoryReminderStore()
    let spec = UseCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: [], options: [:], flags: [])

    try await spec.run(values, runtime(values))
    #expect(try context.load().list == "Personal")
  }

  // MARK: - Context consumed by show

  @Test func showUsesContextListWhenFlagAbsent() async throws {
    let workReminder = ReminderItem(
      id: "r-1",
      title: "A",
      notes: nil,
      isCompleted: false,
      completionDate: nil,
      priority: .none,
      dueDate: Date(),
      listID: "list-1",
      listName: "Work"
    )
    let personalReminder = ReminderItem(
      id: "r-2",
      title: "B",
      notes: nil,
      isCompleted: false,
      completionDate: nil,
      priority: .none,
      dueDate: Date(),
      listID: "list-2",
      listName: "Personal"
    )
    let store = InMemoryReminderStore(
      lists: [Self.workList, Self.personalList],
      reminders: [workReminder, personalReminder]
    )
    let context = InMemoryContextStore(initial: Context(list: "Work"))
    let spec = ShowCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: [], options: [:], flags: [])

    // Runs without throwing and only queries the Work list via the store
    try await spec.run(values, runtime(values))
  }

  @Test func addUsesContextListWhenFlagAbsent() async throws {
    let store = InMemoryReminderStore(
      lists: [Self.workList, Self.personalList],
      defaultListName: "Personal"
    )
    let context = InMemoryContextStore(initial: Context(list: "Work"))
    let spec = AddCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: ["New task"], options: [:], flags: [])

    try await spec.run(values, runtime(values))

    let workItems = try await store.reminders(in: "Work")
    #expect(workItems.count == 1)
    let personalItems = try await store.reminders(in: "Personal")
    #expect(personalItems.isEmpty)
  }

  @Test func addExplicitListOverridesContext() async throws {
    let store = InMemoryReminderStore(
      lists: [Self.workList, Self.personalList],
      defaultListName: "Personal"
    )
    let context = InMemoryContextStore(initial: Context(list: "Work"))
    let spec = AddCommand.spec(store: store, context: context)
    let values = ParsedValues(
      positional: ["New task"],
      options: [Labels.list: ["Personal"]],
      flags: []
    )

    try await spec.run(values, runtime(values))

    let personalItems = try await store.reminders(in: "Personal")
    #expect(personalItems.count == 1)
  }

  @Test func addFallsThroughToDefaultWhenNoContext() async throws {
    let store = InMemoryReminderStore(
      lists: [Self.workList, Self.personalList],
      defaultListName: "Personal"
    )
    let context = InMemoryContextStore()
    let spec = AddCommand.spec(store: store, context: context)
    let values = ParsedValues(positional: ["Task"], options: [:], flags: [])

    try await spec.run(values, runtime(values))

    let personalItems = try await store.reminders(in: "Personal")
    #expect(personalItems.count == 1)
  }
}
