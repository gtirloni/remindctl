import Commander
import Foundation
import RemindCore

enum StatusCommand {
  static func spec(store: (any ReminderStoring)? = nil) -> CommandSpec {
    CommandSpec(
      name: "status",
      abstract: "Show Reminders authorization status",
      discussion: "Reports the current Reminders permission state without prompting.",
      signature: CommandSignatures.withRuntimeFlags(CommandSignature()),
      usageExamples: [
        "remindctl status",
        "remindctl status --json",
        "remindctl status --plain",
      ]
    ) { _, runtime in
      let store = store ?? RemindersStore()
      let status = await store.authorizationStatus()
      OutputRenderer.printAuthorizationStatus(status, format: runtime.outputFormat)
      if runtime.outputFormat == .standard, !status.isAuthorized {
        for line in PermissionsHelp.guidanceLines(for: status) {
          Swift.print(line)
        }
      }
    }
  }
}
