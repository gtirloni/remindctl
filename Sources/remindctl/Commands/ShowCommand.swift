import Commander
import Foundation
import RemindCore

enum ShowCommand {
  static func spec(
    store: (any ReminderStoring)? = nil,
    context: (any ContextStoring)? = nil
  ) -> CommandSpec {
    CommandSpec(
      name: "show",
      abstract: "Show reminders",
      discussion: "Filters: today, tomorrow, week, overdue, upcoming, completed, all, or a date string.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(
              label: Labels.filter,
              help: "today|tomorrow|week|overdue|upcoming|completed|all|<date>",
              isOptional: true
            )
          ],
          options: [
            .make(
              label: Labels.list,
              names: [.short("l"), .long("list")],
              help: "Limit to a specific list",
              parsing: .singleValue
            )
          ]
        )
      ),
      usageExamples: [
        "remindctl",
        "remindctl today",
        "remindctl show overdue",
        "remindctl show 2026-01-04",
        "remindctl show --list Work",
      ]
    ) { values, runtime in
      let explicitList = values.option(Labels.list)
      let filterToken = values.argument(0)

      let filter: ReminderFilter
      if let token = filterToken {
        guard let parsed = ReminderFiltering.parse(token) else {
          throw RemindCoreError.operationFailed("Unknown filter: \"\(token)\"")
        }
        filter = parsed
      } else {
        filter = .today
      }

      let listName: String?
      if let explicitList {
        listName = explicitList
      } else {
        let contextStore = context ?? StandardContextStore()
        listName = (try? contextStore.load())?.list
      }

      let store = store ?? RemindersStore()
      try await store.requestAccess()
      let reminders = try await store.reminders(in: listName)
      let filtered = ReminderFiltering.apply(reminders, filter: filter)
      OutputRenderer.printReminders(filtered, format: runtime.outputFormat)
    }
  }
}
