import Testing

@testable import remindctl

struct CompletionGeneratorTests {
  // MARK: - Bash

  @Test("Bash output contains _remindctl function")
  func bashContainsFunction() {
    let output = CompletionGenerator.generate(for: .bash)
    #expect(output.contains("_remindctl()"))
  }

  @Test("Bash output registers with complete -F")
  func bashRegistersCompletion() {
    let output = CompletionGenerator.generate(for: .bash)
    #expect(output.contains("complete -F _remindctl remindctl"))
  }

  // MARK: - Zsh

  @Test("Zsh output contains #compdef directive")
  func zshContainsCompdef() {
    let output = CompletionGenerator.generate(for: .zsh)
    #expect(output.contains("#compdef remindctl"))
  }

  // MARK: - Fish

  @Test("Fish output contains complete -c remindctl")
  func fishContainsComplete() {
    let output = CompletionGenerator.generate(for: .fish)
    #expect(output.contains("complete -c remindctl"))
  }

  // MARK: - Subcommand coverage

  private static let expectedSubcommands = [
    "show", "list", "add", "edit", "complete", "delete", "status", "authorize", "completions", "use",
  ]

  @Test("All shells mention all subcommands", arguments: CompletionGenerator.Shell.allCases)
  func allSubcommands(shell: CompletionGenerator.Shell) {
    let output = CompletionGenerator.generate(for: shell)
    for subcommand in CompletionGeneratorTests.expectedSubcommands {
      #expect(output.contains(subcommand), "Missing subcommand '\(subcommand)' in \(shell.rawValue) output")
    }
  }

  // MARK: - Priority values

  private static let expectedPriorities = ["none", "low", "medium", "high"]

  @Test("All shells include priority values", arguments: CompletionGenerator.Shell.allCases)
  func priorityValues(shell: CompletionGenerator.Shell) {
    let output = CompletionGenerator.generate(for: shell)
    for priority in CompletionGeneratorTests.expectedPriorities {
      #expect(output.contains(priority), "Missing priority '\(priority)' in \(shell.rawValue) output")
    }
  }

  // MARK: - Filter tokens

  private static let expectedFilters = ["today", "tomorrow", "week", "overdue", "upcoming", "completed", "all"]

  @Test("All shells include filter tokens for show", arguments: CompletionGenerator.Shell.allCases)
  func filterTokens(shell: CompletionGenerator.Shell) {
    let output = CompletionGenerator.generate(for: shell)
    for filter in CompletionGeneratorTests.expectedFilters {
      #expect(output.contains(filter), "Missing filter '\(filter)' in \(shell.rawValue) output")
    }
  }

  // MARK: - Shell enum

  @Test("Shell enum parses valid values", arguments: ["bash", "zsh", "fish"])
  func shellParsing(value: String) {
    #expect(CompletionGenerator.Shell(rawValue: value) != nil)
  }

  @Test("Shell enum rejects invalid values")
  func shellRejectsInvalid() {
    #expect(CompletionGenerator.Shell(rawValue: "powershell") == nil)
  }
}
