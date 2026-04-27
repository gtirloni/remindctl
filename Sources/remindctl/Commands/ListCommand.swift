import Commander
import Foundation
import RemindCore

enum ListCommand {
  static func spec(store: (any ReminderStoring)? = nil) -> CommandSpec {
    CommandSpec(
      name: "list",
      abstract: "List reminder lists or show list contents",
      discussion: "Without a name, shows all lists. With a name, shows reminders in that list.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.name, help: "List name", isOptional: true)
          ],
          options: [
            .make(
              label: Labels.rename,
              names: [.short("r"), .long("rename")],
              help: "Rename the list",
              parsing: .singleValue
            )
          ],
          flags: [
            .make(label: Labels.delete, names: [.short("d"), .long("delete")], help: "Delete the list"),
            .make(label: Labels.create, names: [.long("create")], help: "Create list if missing"),
            .make(label: Labels.force, names: [.short("f"), .long("force")], help: "Skip confirmation prompts"),
          ]
        )
      ),
      usageExamples: [
        "remindctl list",
        "remindctl list Work",
        "remindctl list Work --rename Office",
        "remindctl list Work --delete",
        "remindctl list Projects --create",
      ]
    ) { values, runtime in
      let name = values.argument(0)
      let renameTo = values.option(Labels.rename)
      let deleteList = values.flag(Labels.delete)
      let createList = values.flag(Labels.create)
      let force = values.flag(Labels.force)

      let store = store ?? RemindersStore()
      try await store.requestAccess()

      if let name {
        if deleteList {
          if !force && !runtime.noInput && Console.isTTY {
            if !Console.confirm("Delete list \"\(name)\"?", defaultValue: false) {
              return
            }
          }
          try await store.deleteList(name: name)
          if runtime.outputFormat == .standard {
            Swift.print("Deleted list \"\(name)\"")
          }
          return
        }

        if let renameTo {
          try await store.renameList(oldName: name, newName: renameTo)
          if runtime.outputFormat == .standard {
            Swift.print("Renamed list \"\(name)\" -> \"\(renameTo)\"")
          }
          return
        }

        if createList {
          let list = try await store.createList(name: name)
          if runtime.outputFormat == .json {
            OutputRenderer.printLists(
              [ListSummary(id: list.id, title: list.title, reminderCount: 0, overdueCount: 0)],
              format: runtime.outputFormat
            )
          } else if runtime.outputFormat == .standard {
            Swift.print("Created list \"\(list.title)\"")
          }
          return
        }

        let reminders = try await store.reminders(in: name)
        OutputRenderer.printReminders(reminders, format: runtime.outputFormat)
        return
      }

      let lists = await store.lists()
      let reminders = try await store.reminders(in: nil)

      let startOfToday = Calendar.current.startOfDay(for: Date())
      var counts: [String: (total: Int, overdue: Int)] = [:]
      for reminder in reminders where !reminder.isCompleted {
        let entry = counts[reminder.listID] ?? (0, 0)
        let overdue = (reminder.dueDate.map { $0 < startOfToday } ?? false) ? 1 : 0
        counts[reminder.listID] = (entry.total + 1, entry.overdue + overdue)
      }

      let summaries = lists.map { list in
        let entry = counts[list.id] ?? (0, 0)
        return ListSummary(
          id: list.id,
          title: list.title,
          reminderCount: entry.total,
          overdueCount: entry.overdue
        )
      }

      OutputRenderer.printLists(summaries, format: runtime.outputFormat)
    }
  }
}
