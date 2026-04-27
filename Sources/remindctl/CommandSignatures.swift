import Commander

enum Labels {
  static let jsonOutput = "jsonOutput"
  static let plainOutput = "plainOutput"
  static let quiet = "quiet"
  static let noInput = "noInput"
  static let list = "list"
  static let title = "title"
  static let due = "due"
  static let notes = "notes"
  static let priority = "priority"
  static let rename = "rename"
  static let delete = "delete"
  static let create = "create"
  static let force = "force"
  static let dryRun = "dryRun"
  static let clearDue = "clearDue"
  static let complete = "complete"
  static let incomplete = "incomplete"
  static let filter = "filter"
  static let id = "id"
  static let name = "name"
  static let ids = "ids"
  static let repeat_ = "repeat"
  static let every = "every"
  static let clearRepeat = "clearRepeat"
  static let shell = "shell"
  static let clearContext = "clearContext"
}

enum CommandSignatures {
  static func runtimeFlags() -> [FlagDefinition] {
    [
      .make(
        label: Labels.jsonOutput,
        names: [.short("j"), .long("json"), .aliasLong("json-output"), .aliasLong("jsonOutput")],
        help: "Emit machine-readable JSON output"
      ),
      .make(
        label: Labels.plainOutput,
        names: [.long("plain")],
        help: "Emit stable line-based output"
      ),
      .make(
        label: Labels.quiet,
        names: [.short("q"), .long("quiet")],
        help: "Only emit minimal output"
      ),
      .make(
        label: Labels.noInput,
        names: [.long("no-input")],
        help: "Disable interactive prompts"
      ),
    ]
  }

  static func withRuntimeFlags(_ signature: CommandSignature) -> CommandSignature {
    CommandSignature(
      arguments: signature.arguments,
      options: signature.options,
      flags: signature.flags + runtimeFlags(),
      optionGroups: signature.optionGroups
    )
  }
}
