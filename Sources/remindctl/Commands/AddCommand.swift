import Commander
import Foundation
import RemindCore

enum AddCommand {
  static func spec(
    store: (any ReminderStoring)? = nil,
    stdin: (any StdinReading)? = nil,
    context: (any ContextStoring)? = nil
  ) -> CommandSpec {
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
        "cat todos.txt | remindctl add - --list Errands",
      ]
    ) { values, runtime in
      let titleOption = values.option(Labels.title)
      let titleArg = values.argument(0)
      if titleOption != nil && titleArg != nil {
        throw RemindCoreError.operationFailed("Provide title either as argument or via --title")
      }

      let rawTitle = titleOption ?? titleArg
      let titles: [String]
      if rawTitle == "-" {
        let reader = stdin ?? StandardStdinReader()
        let lines = reader.readLines()
        if lines.isEmpty {
          throw RemindCoreError.operationFailed("No titles received on stdin.")
        }
        titles = lines
      } else if let rawTitle {
        titles = [rawTitle]
      } else {
        if runtime.noInput || !Console.isTTY {
          throw RemindCoreError.operationFailed("Missing title. Provide it as an argument or via --title.")
        }
        let prompted = Console.readLine(prompt: "Title:")?.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let prompted, !prompted.isEmpty else {
          throw RemindCoreError.operationFailed("Missing title.")
        }
        titles = [prompted]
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
        let contextStore = context ?? StandardContextStore()
        if let contextList = (try? contextStore.load())?.list {
          targetList = contextList
        } else {
          targetList = await store.defaultListName()
        }
      }
      guard let targetList else {
        throw RemindCoreError.operationFailed("No default list found. Specify --list.")
      }

      let draft: (String) -> ReminderDraft = { title in
        ReminderDraft(
          title: title,
          notes: notes,
          dueDate: dueDate,
          priority: priority,
          recurrenceRule: recurrenceRule
        )
      }
      for title in titles {
        let reminder = try await store.createReminder(draft(title), listName: targetList)
        OutputRenderer.printReminder(reminder, format: runtime.outputFormat)
      }
    }
  }
}
