import Commander
import Foundation
import RemindCore

enum CompletionsCommand {
  static func spec(store: (any ReminderStoring)? = nil) -> CommandSpec {
    _ = store
    return CommandSpec(
      name: "completions",
      abstract: "Generate shell completions",
      discussion: "Outputs a completion script for the specified shell.",
      signature: CommandSignatures.withRuntimeFlags(
        CommandSignature(
          options: [
            .make(
              label: Labels.shell,
              names: [.short("s"), .long("shell")],
              help: "bash|zsh|fish",
              parsing: .singleValue
            )
          ]
        )
      ),
      usageExamples: [
        "remindctl completions --shell bash",
        "remindctl completions --shell zsh",
        "remindctl completions --shell fish",
        "eval \"$(remindctl completions --shell bash)\"",
      ]
    ) { values, _ in
      guard let shellValue = values.option(Labels.shell) else {
        throw RemindCoreError.operationFailed("Missing --shell option (use bash|zsh|fish)")
      }
      guard let shell = CompletionGenerator.Shell(rawValue: shellValue.lowercased()) else {
        throw RemindCoreError.operationFailed(
          "Invalid shell: \"\(shellValue)\" (use bash|zsh|fish)")
      }
      Swift.print(CompletionGenerator.generate(for: shell))
    }
  }
}
