import Commander
import Foundation
import RemindCore

enum CompleteCommand {
  static func spec(
    store: (any ReminderStoring)? = nil,
    stdin: (any StdinReading)? = nil
  ) -> CommandSpec {
    CommandSpec(
      name: "complete",
      abstract: "Mark reminders complete",
      discussion: "Use indexes or ID prefixes from show output.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          arguments: [
            .make(label: Labels.ids, help: "Indexes or ID prefixes", isOptional: true)
          ],
          flags: [
            .make(label: Labels.dryRun, names: [.short("n"), .long("dry-run")], help: "Preview without changes")
          ]
        )
      ),
      usageExamples: [
        "remindctl complete 1",
        "remindctl complete 1 2 3",
        "remindctl complete 4A83",
        "echo '4A83\\n9F12' | remindctl complete -",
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

      let updated = try await store.completeReminders(ids: resolved.map { $0.id })
      OutputRenderer.printReminders(updated, format: runtime.outputFormat)
    }
  }
}
