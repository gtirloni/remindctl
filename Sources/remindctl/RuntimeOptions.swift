import Commander

struct RuntimeOptions: Sendable {
  let jsonOutput: Bool
  let plainOutput: Bool
  let quiet: Bool
  let noInput: Bool

  init(parsedValues: ParsedValues) {
    self.jsonOutput = parsedValues.flags.contains(Labels.jsonOutput)
    self.plainOutput = parsedValues.flags.contains(Labels.plainOutput)
    self.quiet = parsedValues.flags.contains(Labels.quiet)
    self.noInput = parsedValues.flags.contains(Labels.noInput)
  }

  var outputFormat: OutputFormat {
    if jsonOutput { return .json }
    if plainOutput { return .plain }
    if quiet { return .quiet }
    return .standard
  }
}
