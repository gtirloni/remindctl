// MARK: - Fish completion generator

enum FishCompletion {
  static func generate() -> String {
    var lines: [String] = []
    appendHeader(&lines)
    appendSubcommands(&lines)
    appendAliases(&lines)
    appendFilterTokens(&lines)
    appendGlobalFlags(&lines)
    appendCommandOptions(&lines)
    return lines.joined(separator: "\n")
  }

  private static func appendHeader(_ lines: inout [String]) {
    lines.append("# Fish completion for remindctl")
    lines.append("# remindctl completions --shell fish | source")
    lines.append("# Or save to completions dir:")
    lines.append(
      "#   remindctl completions --shell fish > ~/.config/fish/completions/remindctl.fish"
    )
    lines.append("")
    lines.append("# Disable file completions by default")
    lines.append("complete -c remindctl -f")
    lines.append("")
    lines.append("# Condition: no subcommand given yet")
    let subcmdList = CompletionMetadata.allSubcommands.joined(separator: " ")
    lines.append("function __remindctl_no_subcommand")
    lines.append("  not __fish_seen_subcommand_from \(subcmdList)")
    lines.append("end")
    lines.append("")
  }

  private static func appendSubcommands(_ lines: inout [String]) {
    lines.append("# Subcommands")
    let descriptions: [(String, String)] = [
      ("show", "Show reminders"),
      ("list", "List reminder lists or show list contents"),
      ("add", "Add a reminder"),
      ("edit", "Edit a reminder"),
      ("complete", "Mark reminders complete"),
      ("delete", "Delete reminders"),
      ("status", "Show Reminders authorization status"),
      ("authorize", "Request Reminders access"),
      ("completions", "Generate shell completions"),
      ("use", "Set or inspect the current list context"),
    ]
    let cond = "__remindctl_no_subcommand"
    for (name, desc) in descriptions {
      lines.append("complete -c remindctl -n \(cond) -a \(name) -d '\(desc)'")
    }
    lines.append("")
  }

  private static func appendAliases(_ lines: inout [String]) {
    lines.append("# Aliases")
    let aliases: [(String, String)] = [
      ("lists", "Alias for list"),
      ("ls", "Alias for list"),
      ("rm", "Alias for delete"),
      ("done", "Alias for complete"),
    ]
    let cond = "__remindctl_no_subcommand"
    for (name, desc) in aliases {
      lines.append("complete -c remindctl -n \(cond) -a \(name) -d '\(desc)'")
    }
    lines.append("")
  }

  private static func appendFilterTokens(_ lines: inout [String]) {
    lines.append("# Filter tokens (for show and bare usage)")
    let noSub = "__remindctl_no_subcommand"
    let showSub = "'__fish_seen_subcommand_from show'"
    for token in CompletionMetadata.filterTokens {
      lines.append(
        "complete -c remindctl -n \(noSub) -a \(token) -d 'Show \(token) reminders'"
      )
      lines.append(
        "complete -c remindctl -n \(showSub) -a \(token) -d 'Show \(token) reminders'"
      )
    }
    lines.append("")
  }

  private static func appendGlobalFlags(_ lines: inout [String]) {
    lines.append("# Global flags")
    lines.append("complete -c remindctl -s h -l help -d 'Show help'")
    lines.append("complete -c remindctl -s V -l version -d 'Show version'")
    lines.append("complete -c remindctl -l json -d 'Emit machine-readable JSON output'")
    lines.append("complete -c remindctl -l plain -d 'Emit stable line-based output'")
    lines.append("complete -c remindctl -l quiet -d 'Only emit minimal output'")
    lines.append("complete -c remindctl -l no-input -d 'Disable interactive prompts'")
    lines.append("")
  }

  private static func appendCommandOptions(_ lines: inout [String]) {
    appendShowOptions(&lines)
    appendAddOptions(&lines)
    appendEditOptions(&lines)
    appendCompleteDeleteOptions(&lines)
    appendListOptions(&lines)
    appendCompletionsOptions(&lines)
    appendUseOptions(&lines)
  }

  private static func appendShowOptions(_ lines: inout [String]) {
    lines.append("# show options")
    let cond = "'__fish_seen_subcommand_from show'"
    lines.append(
      "complete -c remindctl -n \(cond) -s l -l list -r -d 'Limit to a specific list'"
    )
    lines.append("")
  }

  private static func appendAddOptions(_ lines: inout [String]) {
    lines.append("# add options")
    let cond = "'__fish_seen_subcommand_from add'"
    lines.append("complete -c remindctl -n \(cond) -l title -r -d 'Reminder title'")
    lines.append("complete -c remindctl -n \(cond) -s l -l list -r -d 'List name'")
    lines.append("complete -c remindctl -n \(cond) -s d -l due -r -d 'Due date'")
    lines.append("complete -c remindctl -n \(cond) -s n -l notes -r -d 'Notes'")
    lines.append(
      "complete -c remindctl -n \(cond) -s p -l priority -r -a 'none low medium high' -d 'Priority'"
    )
    lines.append("")
  }

  private static func appendEditOptions(_ lines: inout [String]) {
    lines.append("# edit options")
    let cond = "'__fish_seen_subcommand_from edit'"
    lines.append("complete -c remindctl -n \(cond) -s t -l title -r -d 'New title'")
    lines.append("complete -c remindctl -n \(cond) -s l -l list -r -d 'Move to list'")
    lines.append("complete -c remindctl -n \(cond) -s d -l due -r -d 'Set due date'")
    lines.append("complete -c remindctl -n \(cond) -s n -l notes -r -d 'Set notes'")
    lines.append(
      "complete -c remindctl -n \(cond) -s p -l priority -r -a 'none low medium high' -d 'Priority'"
    )
    lines.append("complete -c remindctl -n \(cond) -l clear-due -d 'Clear due date'")
    lines.append("complete -c remindctl -n \(cond) -l complete -d 'Mark completed'")
    lines.append("complete -c remindctl -n \(cond) -l incomplete -d 'Mark incomplete'")
    lines.append("")
  }

  private static func appendCompleteDeleteOptions(_ lines: inout [String]) {
    lines.append("# complete/done options")
    let completeCond = "'__fish_seen_subcommand_from complete done'"
    lines.append(
      "complete -c remindctl -n \(completeCond) -s n -l dry-run -d 'Preview without changes'"
    )
    lines.append("")

    lines.append("# delete/rm options")
    let deleteCond = "'__fish_seen_subcommand_from delete rm'"
    lines.append(
      "complete -c remindctl -n \(deleteCond) -s n -l dry-run -d 'Preview without changes'"
    )
    lines.append(
      "complete -c remindctl -n \(deleteCond) -s f -l force -d 'Skip confirmation'"
    )
    lines.append("")
  }

  private static func appendListOptions(_ lines: inout [String]) {
    lines.append("# list/lists/ls options")
    let cond = "'__fish_seen_subcommand_from list lists ls'"
    lines.append(
      "complete -c remindctl -n \(cond) -s r -l rename -r -d 'Rename the list'"
    )
    lines.append(
      "complete -c remindctl -n \(cond) -s d -l delete -d 'Delete the list'"
    )
    lines.append(
      "complete -c remindctl -n \(cond) -l create -d 'Create list if missing'"
    )
    lines.append(
      "complete -c remindctl -n \(cond) -s f -l force -d 'Skip confirmation prompts'"
    )
    lines.append("")
  }

  private static func appendCompletionsOptions(_ lines: inout [String]) {
    lines.append("# completions options")
    let cond = "'__fish_seen_subcommand_from completions'"
    lines.append(
      "complete -c remindctl -n \(cond) -s s -l shell -r -a 'bash zsh fish' -d 'Shell type'"
    )
  }

  private static func appendUseOptions(_ lines: inout [String]) {
    lines.append("# use options")
    let cond = "'__fish_seen_subcommand_from use'"
    lines.append("complete -c remindctl -n \(cond) -l clear -d 'Clear the current context'")
  }
}
