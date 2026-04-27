enum CompletionGenerator {
  enum Shell: String, CaseIterable, Sendable {
    case bash
    case zsh
    case fish
  }

  static func generate(for shell: Shell) -> String {
    switch shell {
    case .bash: return BashCompletion.generate()
    case .zsh: return ZshCompletion.generate()
    case .fish: return FishCompletion.generate()
    }
  }
}

// MARK: - Shared metadata

enum CompletionMetadata {
  static let subcommands = [
    "show", "list", "add", "edit", "complete", "delete", "status", "authorize", "completions", "use",
  ]

  static let subcommandAliases = ["lists", "ls", "rm", "done"]

  static let allSubcommands = subcommands + subcommandAliases

  static let filterTokens = [
    "today", "tomorrow", "week", "overdue", "upcoming", "completed", "all",
  ]

  static let globalFlags = [
    "--help", "-h", "--version", "-V", "--json", "--plain", "--quiet", "--no-input",
  ]

  static let priorityValues = ["none", "low", "medium", "high"]

  static let shellValues = ["bash", "zsh", "fish"]
}

// MARK: - Bash

private enum BashCompletion {
  static func generate() -> String {
    let allSubs = CompletionMetadata.allSubcommands.joined(separator: " ")
    let globals = CompletionMetadata.globalFlags.joined(separator: " ")
    let filters = CompletionMetadata.filterTokens.joined(separator: " ")
    let priorities = CompletionMetadata.priorityValues.joined(separator: " ")
    let shells = CompletionMetadata.shellValues.joined(separator: " ")
    let subs = CompletionMetadata.subcommands.joined(separator: " ")
    let editOpts = [
      "--title -t --list -l --due -d --notes -n",
      "--priority -p --clear-due --complete --incomplete",
    ].joined(separator: " ")
    return """
      # Bash completion for remindctl
      # eval "$(remindctl completions --shell bash)"
      # Or add to ~/.bashrc: source <(remindctl completions --shell bash)

      _remindctl() {
        local cur prev words cword
        _init_completion || return

        local subcommands="\(allSubs)"
        local global_flags="\(globals)"
        local filter_tokens="\(filters)"
        local priority_values="\(priorities)"
        local shell_values="\(shells)"

        # Complete priority values after --priority or -p
        if [[ "$prev" == "--priority" || "$prev" == "-p" ]]; then
          COMPREPLY=($(compgen -W "$priority_values" -- "$cur"))
          return
        fi

        # Complete shell values after --shell or -s
        if [[ "$prev" == "--shell" || "$prev" == "-s" ]]; then
          COMPREPLY=($(compgen -W "$shell_values" -- "$cur"))
          return
        fi

        \(bashSubcommandDetection())

        # If no subcommand yet, complete subcommands or global flags
        if [[ -z "$subcmd" ]]; then
          if [[ "$cur" == -* ]]; then
            COMPREPLY=($(compgen -W "$global_flags" -- "$cur"))
          else
            COMPREPLY=($(compgen -W "\(subs) $filter_tokens" -- "$cur"))
          fi
          return
        fi

        \(bashPerSubcommand(editOpts: editOpts))
      }

      complete -F _remindctl remindctl
      """
  }

  private static func bashSubcommandDetection() -> String {
    """
    # Find the subcommand
        local subcmd=""
        local i
        for ((i=1; i < cword; i++)); do
          case "${words[i]}" in
            show|list|lists|ls|add|edit|complete|done|delete|rm|status|authorize|completions|use)
              subcmd="${words[i]}"
              break
              ;;
          esac
        done
    """
  }

  private static func bashPerSubcommand(editOpts: String) -> String {
    """
    # Per-subcommand completions
        case "$subcmd" in
          show)
            if [[ "$cur" == -* ]]; then
              COMPREPLY=($(compgen -W "--list -l $global_flags" -- "$cur"))
            else
              COMPREPLY=($(compgen -W "$filter_tokens" -- "$cur"))
            fi
            ;;
          add)
            COMPREPLY=($(compgen -W "--title --list -l --due -d --notes -n --priority -p $global_flags" -- "$cur"))
            ;;
          edit)
            COMPREPLY=($(compgen -W "\(editOpts) $global_flags" -- "$cur"))
            ;;
          complete|done)
            COMPREPLY=($(compgen -W "--dry-run -n $global_flags" -- "$cur"))
            ;;
          delete|rm)
            COMPREPLY=($(compgen -W "--dry-run -n --force -f $global_flags" -- "$cur"))
            ;;
          list|lists|ls)
            COMPREPLY=($(compgen -W "--rename -r --delete -d --create --force -f $global_flags" -- "$cur"))
            ;;
          completions)
            COMPREPLY=($(compgen -W "--shell -s $global_flags" -- "$cur"))
            ;;
          use)
            COMPREPLY=($(compgen -W "--clear $global_flags" -- "$cur"))
            ;;
          status|authorize)
            COMPREPLY=($(compgen -W "$global_flags" -- "$cur"))
            ;;
        esac
    """
  }
}

// MARK: - Zsh

private enum ZshCompletion {
  static func generate() -> String {
    let filterList = CompletionMetadata.filterTokens.map { "'\($0)'" }.joined(separator: " ")
    let filterDescList = CompletionMetadata.filterTokens
      .map { "'\($0):Filter reminders'" }.joined(separator: " ")
    return """
      #compdef remindctl
      # Zsh completion for remindctl
      # eval "$(remindctl completions --shell zsh)"
      # Or save to fpath: remindctl completions --shell zsh > ~/.zsh/completions/_remindctl

      _remindctl() {
        \(zshMainBody(filterList: filterList))
      }

      \(zshShowFunction(filterDescList: filterDescList))

      \(zshAddFunction())

      \(zshEditFunction())

      \(zshCompleteFunction())

      \(zshDeleteFunction())

      \(zshListFunction())

      \(zshCompletionsFunction())

      \(zshUseFunction())

      _remindctl "$@"
      """
  }

  private static func zshMainBody(filterList: String) -> String {
    """
    local -a subcommands
        subcommands=(
          'show:Show reminders'
          'list:List reminder lists or show list contents'
          'add:Add a reminder'
          'edit:Edit a reminder'
          'complete:Mark reminders complete'
          'delete:Delete reminders'
          'status:Show Reminders authorization status'
          'authorize:Request Reminders access'
          'completions:Generate shell completions'
          'use:Set or inspect the current list context'
        )

        local -a aliases
        aliases=(
          'lists:Alias for list'
          'ls:Alias for list'
          'rm:Alias for delete'
          'done:Alias for complete'
        )

        _arguments -C \\
          '(-h --help)'{-h,--help}'[Show help]' \\
          '(-V --version)'{-V,--version}'[Show version]' \\
          '--json[Emit machine-readable JSON output]' \\
          '--plain[Emit stable line-based output]' \\
          '--quiet[Only emit minimal output]' \\
          '--no-input[Disable interactive prompts]' \\
          '1:command:->command' \\
          '*::arg:->args'

        case "$state" in
          command)
            _describe -t subcommands 'remindctl command' subcommands
            _describe -t aliases 'remindctl alias' aliases
            local -a filters
            filters=(\(filterList))
            _describe -t filters 'filter' filters
            ;;
          args)
            case "${words[1]}" in
              show) _remindctl_show ;;
              add) _remindctl_add ;;
              edit) _remindctl_edit ;;
              complete|done) _remindctl_complete ;;
              delete|rm) _remindctl_delete ;;
              list|lists|ls) _remindctl_list ;;
              completions) _remindctl_completions ;;
              use) _remindctl_use ;;
            esac
            ;;
        esac
    """
  }

  private static func zshShowFunction(filterDescList: String) -> String {
    """
    _remindctl_show() {
        local -a filters
        filters=(\(filterDescList))
        _arguments \\
          '(-l --list)'{-l,--list}'[Limit to a specific list]:list name' \\
          \(zshRuntimeFlags())
          '1:filter:->filter'
        case "$state" in
          filter)
            _describe -t filters 'filter' filters
            ;;
        esac
      }
    """
  }

  private static func zshAddFunction() -> String {
    """
    _remindctl_add() {
        _arguments \\
          '--title[Reminder title]:title' \\
          '(-l --list)'{-l,--list}'[List name]:list name' \\
          '(-d --due)'{-d,--due}'[Due date]:due date' \\
          '(-n --notes)'{-n,--notes}'[Notes]:notes' \\
          '(-p --priority)'{-p,--priority}'[Priority]:priority:(none low medium high)' \\
          \(zshRuntimeFlags())
          '1:title:_default'
      }
    """
  }

  private static func zshEditFunction() -> String {
    """
    _remindctl_edit() {
        _arguments \\
          '(-t --title)'{-t,--title}'[New title]:title' \\
          '(-l --list)'{-l,--list}'[Move to list]:list name' \\
          '(-d --due)'{-d,--due}'[Set due date]:due date' \\
          '(-n --notes)'{-n,--notes}'[Set notes]:notes' \\
          '(-p --priority)'{-p,--priority}'[Priority]:priority:(none low medium high)' \\
          '--clear-due[Clear due date]' \\
          '--complete[Mark completed]' \\
          '--incomplete[Mark incomplete]' \\
          \(zshRuntimeFlags())
          '1:id:_default'
      }
    """
  }

  private static func zshCompleteFunction() -> String {
    """
    _remindctl_complete() {
        _arguments \\
          '(-n --dry-run)'{-n,--dry-run}'[Preview without changes]' \\
          \(zshRuntimeFlags())
          '*:id:_default'
      }
    """
  }

  private static func zshDeleteFunction() -> String {
    """
    _remindctl_delete() {
        _arguments \\
          '(-n --dry-run)'{-n,--dry-run}'[Preview without changes]' \\
          '(-f --force)'{-f,--force}'[Skip confirmation]' \\
          \(zshRuntimeFlags())
          '*:id:_default'
      }
    """
  }

  private static func zshListFunction() -> String {
    """
    _remindctl_list() {
        _arguments \\
          '(-r --rename)'{-r,--rename}'[Rename the list]:new name' \\
          '(-d --delete)'{-d,--delete}'[Delete the list]' \\
          '--create[Create list if missing]' \\
          '(-f --force)'{-f,--force}'[Skip confirmation prompts]' \\
          \(zshRuntimeFlags())
          '1:name:_default'
      }
    """
  }

  private static func zshCompletionsFunction() -> String {
    """
    _remindctl_completions() {
        _arguments \\
          '(-s --shell)'{-s,--shell}'[Shell type]:shell:(bash zsh fish)' \\
          \(zshRuntimeFlags().replacingOccurrences(of: " \\\\", with: ""))
      }
    """
  }

  private static func zshUseFunction() -> String {
    """
    _remindctl_use() {
        _arguments \\
          '--clear[Clear the current context]' \\
          \(zshRuntimeFlags())
          '1:list:_default'
      }
    """
  }

  private static func zshRuntimeFlags() -> String {
    """
    '--json[Emit machine-readable JSON output]' \\
          '--plain[Emit stable line-based output]' \\
          '--quiet[Only emit minimal output]' \\
          '--no-input[Disable interactive prompts]' \\
    """
  }
}
