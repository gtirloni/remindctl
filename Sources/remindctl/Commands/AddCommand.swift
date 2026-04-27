import Commander
import Foundation
import RemindCore

enum AddCommand {
  static func spec(store: (any ReminderStoring)? = nil) -> CommandSpec {
    CommandSpec(
      name: "add",
      abstract: "Add a reminder",
      discussion: "Provide a title as an argument or via --title.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.title, help: "Reminder title", isOptional: true)
          ],
          options: [
            .make(label: Labels.title, names: [.long("title")], help: "Reminder title", parsing: .singleValue),
            .make(label: Labels.list, names: [.short("l"), .long("list")], help: "List name", parsing: .singleValue),
            .make(label: Labels.due, names: [.short("d"), .long("due")], help: "Due date", parsing: .singleValue),
            .make(label: Labels.notes, names: [.short("n"), .long("notes")], help: "Notes", parsing: .singleValue),
            .make(
              label: Labels.priority,
              names: [.short("p"), .long("priority")],
              help: "none|low|medium|high",
              parsing: .singleValue
            ),
            .make(
              label: Labels.repeat_,
              names: [.long("repeat")],
              help: "daily|weekly|monthly|yearly",
              parsing: .singleValue
            ),
            .make(
              label: Labels.every,
              names: [.long("every")],
              help: "Repeat interval (default 1)",
              parsing: .singleValue
            ),
          ]
        )
      ),
      usageExamples: [
        "remindctl add \"Buy milk\"",
        "remindctl add --title \"Call mom\" --list Personal --due tomorrow",
        "remindctl add \"Review docs\" --priority high",
        "remindctl add \"Take vitamins\" --repeat daily",
        "remindctl add \"Team standup\" --repeat weekly --every 2",
      ]
    ) { values, runtime in
      let titleOption = values.option(Labels.title)
      let titleArg = values.argument(0)
      if titleOption != nil && titleArg != nil {
        throw RemindCoreError.operationFailed("Provide title either as argument or via --title")
      }

      var title = titleOption ?? titleArg
      if title == nil {
        if runtime.noInput || !Console.isTTY {
          throw RemindCoreError.operationFailed("Missing title. Provide it as an argument or via --title.")
        }
        title = Console.readLine(prompt: "Title:")?.trimmingCharacters(in: .whitespacesAndNewlines)
        if title?.isEmpty == true { title = nil }
      }

      guard let title else {
        throw RemindCoreError.operationFailed("Missing title.")
      }

      let listName = values.option(Labels.list)
      let notes = values.option(Labels.notes)
      let dueValue = values.option(Labels.due)
      let priorityValue = values.option(Labels.priority)
      let repeatValue = values.option(Labels.repeat_)
      let everyValue = values.option(Labels.every)

      let dueDate = try dueValue.map(CommandHelpers.parseDueDate)
      let priority = try priorityValue.map(CommandHelpers.parsePriority) ?? .none
      let recurrenceRule = try CommandHelpers.parseRecurrence(repeat: repeatValue, every: everyValue)

      let store = store ?? RemindersStore()
      try await store.requestAccess()

      let targetList: String?
      if let listName {
        targetList = listName
      } else {
        targetList = await store.defaultListName()
      }
      guard let targetList else {
        throw RemindCoreError.operationFailed("No default list found. Specify --list.")
      }

      let draft = ReminderDraft(
        title: title,
        notes: notes,
        dueDate: dueDate,
        priority: priority,
        recurrenceRule: recurrenceRule
      )
      let reminder = try await store.createReminder(draft, listName: targetList)
      OutputRenderer.printReminder(reminder, format: runtime.outputFormat)
    }
  }
}
