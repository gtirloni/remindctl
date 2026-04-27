import Commander
import Foundation
import RemindCore

enum UseCommand {
  static func spec(
    store: (any ReminderStoring)? = nil,
    context: (any ContextStoring)? = nil
  ) -> CommandSpec {
    CommandSpec(
      name: "use",
      abstract: "Set or inspect the current list context",
      discussion: "When set, show and add use this list by default. --list flags still override.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.name, help: "List name", isOptional: true)
          ],
          flags: [
            .make(label: Labels.clearContext, names: [.long("clear")], help: "Clear the current context")
          ]
        )
      ),
      usageExamples: [
        "remindctl use Work",
        "remindctl use",
        "remindctl use --clear",
      ]
    ) { values, runtime in
      let contextStore = context ?? StandardContextStore()
      let listName = values.argument(0)
      let clearFlag = values.flag(Labels.clearContext)

      if clearFlag && listName != nil {
        throw RemindCoreError.operationFailed("Use either a list name or --clear, not both")
      }

      if clearFlag {
        try contextStore.clear()
        if runtime.outputFormat == .standard {
          Swift.print("Context cleared")
        }
        return
      }

      if let listName {
        let store = store ?? RemindersStore()
        try await store.requestAccess()
        let lists = await store.lists()
        guard lists.contains(where: { $0.title == listName }) else {
          throw RemindCoreError.listNotFound(listName)
        }
        try contextStore.save(Context(list: listName))
        if runtime.outputFormat == .standard {
          Swift.print("Context set to list \"\(listName)\"")
        }
        return
      }

      let current = try contextStore.load()
      switch runtime.outputFormat {
      case .standard:
        if let list = current.list {
          Swift.print("Context list: \(list)")
        } else {
          Swift.print("No context set")
        }
      case .plain:
        Swift.print(current.list ?? "")
      case .json:
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .prettyPrinted]
        let data = try encoder.encode(current)
        if let string = String(data: data, encoding: .utf8) {
          Swift.print(string)
        }
      case .quiet:
        Swift.print(current.list == nil ? "0" : "1")
      }
    }
  }
}
