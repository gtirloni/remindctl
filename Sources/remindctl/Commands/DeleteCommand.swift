import Commander
import Foundation
import RemindCore

enum DeleteCommand {
  static func spec(
    store: (any ReminderStoring)? = nil,
    stdin: (any StdinReading)? = nil
  ) -> CommandSpec {
    CommandSpec(
      name: "delete",
      abstract: "Delete reminders",
      discussion: "Use indexes or ID prefixes from show output.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.ids, help: "Indexes or ID prefixes", isOptional: true)
          ],
          flags: [
            .make(label: Labels.dryRun, names: [.short("n"), .long("dry-run")], help: "Preview without changes"),
            .make(label: Labels.force, names: [.short("f"), .long("force")], help: "Skip confirmation"),
          ]
        )
      ),
      usageExamples: [
        "remindctl delete 1",
        "remindctl delete 4A83",
        "remindctl delete 1 2 3 --force",
        "echo '4A83\\n9F12' | remindctl delete - --force",
      ]
    ) { values, runtime in
      var inputs = values.positional
      if inputs == ["-"] {
        let reader = stdin ?? StandardStdinReader()
        inputs = reader.readLines()
      }
      guard !inputs.isEmpty else {
        throw ParsedValuesError.missingArgument("ids")
      }

      let store = store ?? RemindersStore()
      try await store.requestAccess()
      let reminders = try await store.reminders(in: nil)
      let resolved = try IDResolver.resolve(inputs, from: reminders)

      if values.flag(Labels.dryRun) {
        OutputRenderer.printReminders(resolved, format: runtime.outputFormat)
        return
      }

      if !values.flag(Labels.force) && !runtime.noInput && Console.isTTY {
        let prompt = "Delete \(resolved.count) reminder(s)?"
        if !Console.confirm(prompt, defaultValue: false) {
          return
        }
      }

      try await store.deleteReminders(ids: resolved.map { $0.id })
      OutputRenderer.printDeleteResult(resolved.count, format: runtime.outputFormat)
    }
  }
}
