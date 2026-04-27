import Commander
import Foundation
import RemindCore

enum EditCommand {
  static func spec(store: (any ReminderStoring)? = nil) -> CommandSpec {
    CommandSpec(
      name: "edit",
      abstract: "Edit a reminder",
      discussion: "Use an index or ID prefix from the show output.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.id, help: "Index or ID prefix", isOptional: false)
          ],
          options: [
            .make(label: Labels.title, names: [.short("t"), .long("title")], help: "New title", parsing: .singleValue),
            .make(
              label: Labels.list, names: [.short("l"), .long("list")], help: "Move to list", parsing: .singleValue),
            .make(label: Labels.due, names: [.short("d"), .long("due")], help: "Set due date", parsing: .singleValue),
            .make(label: Labels.notes, names: [.short("n"), .long("notes")], help: "Set notes", parsing: .singleValue),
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
          ],
          flags: [
            .make(label: Labels.clearDue, names: [.long("clear-due")], help: "Clear due date"),
            .make(label: Labels.clearRepeat, names: [.long("clear-repeat")], help: "Clear recurrence"),
            .make(label: Labels.complete, names: [.long("complete")], help: "Mark completed"),
            .make(label: Labels.incomplete, names: [.long("incomplete")], help: "Mark incomplete"),
          ]
        )
      ),
      usageExamples: [
        "remindctl edit 1 --title \"New title\"",
        "remindctl edit 4A83 --due tomorrow",
        "remindctl edit 2 --priority high --notes \"Call before noon\"",
        "remindctl edit 3 --clear-due",
        "remindctl edit 1 --repeat weekly",
        "remindctl edit 2 --clear-repeat",
      ]
    ) { values, runtime in
      guard let input = values.argument(0) else {
        throw ParsedValuesError.missingArgument("id")
      }

      let store = store ?? RemindersStore()
      try await store.requestAccess()
      let reminders = try await store.reminders(in: nil)
      let resolved = try IDResolver.resolve([input], from: reminders)
      guard let reminder = resolved.first else {
        throw RemindCoreError.reminderNotFound(input)
      }

      let title = values.option(Labels.title)
      let listName = values.option(Labels.list)
      let notes = values.option(Labels.notes)

      var dueUpdate: FieldUpdate<Date> = .unchanged
      if let dueValue = values.option(Labels.due) {
        dueUpdate = .set(try CommandHelpers.parseDueDate(dueValue))
      }
      if values.flag(Labels.clearDue) {
        if case .set = dueUpdate {
          throw RemindCoreError.operationFailed("Use either --due or --clear-due, not both")
        }
        dueUpdate = .clear
      }

      var priority: ReminderPriority?
      if let priorityValue = values.option(Labels.priority) {
        priority = try CommandHelpers.parsePriority(priorityValue)
      }

      let completeFlag = values.flag(Labels.complete)
      let incompleteFlag = values.flag(Labels.incomplete)
      if completeFlag && incompleteFlag {
        throw RemindCoreError.operationFailed("Use either --complete or --incomplete, not both")
      }
      let isCompleted: Bool? = completeFlag ? true : (incompleteFlag ? false : nil)

      let repeatValue = values.option(Labels.repeat_)
      let everyValue = values.option(Labels.every)
      let clearRepeatFlag = values.flag(Labels.clearRepeat)
      if repeatValue != nil && clearRepeatFlag {
        throw RemindCoreError.operationFailed("Use either --repeat or --clear-repeat, not both")
      }
      var recurrenceUpdate: FieldUpdate<RecurrenceRule> = .unchanged
      if clearRepeatFlag {
        recurrenceUpdate = .clear
      } else if let rule = try CommandHelpers.parseRecurrence(repeat: repeatValue, every: everyValue) {
        recurrenceUpdate = .set(rule)
      }

      let hasChanges = title != nil || listName != nil || notes != nil || priority != nil || isCompleted != nil
      if !hasChanges, case .unchanged = dueUpdate, case .unchanged = recurrenceUpdate {
        throw RemindCoreError.operationFailed("No changes specified")
      }

      let update = ReminderUpdate(
        title: title,
        notes: notes,
        dueDate: dueUpdate,
        priority: priority,
        listName: listName,
        isCompleted: isCompleted,
        recurrenceRule: recurrenceUpdate
      )

      let updated = try await store.updateReminder(id: reminder.id, update: update)
      OutputRenderer.printReminder(updated, format: runtime.outputFormat)
    }
  }
}
