# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this is

remindctl is a macOS CLI for Apple Reminders, built in Swift 6 with strict concurrency (swift-tools-version 6.3, macOS 26+). It wraps EventKit behind a clean library/CLI split.

## Build and development commands

```bash
make check                       # lint + test + coverage gate (the full pre-push check)
make remindctl ARGS="status"     # clean build + run with arguments
make lint                        # swift-format lint + swiftlint
make test                        # generate version files, then swift test with coverage
make format                      # swift-format in-place
make build                       # release build into bin/ (ad-hoc codesigned)
make clean                       # swift package clean
```

Run a single test:

```bash
swift test --filter RemindCoreTests.DateParsingTests
swift test --filter RemindCoreTests.DateParsingTests/testParseToday
```

Version files (`Version.swift`, `Info.plist`) are generated from `version.env` by `scripts/generate-version.sh`. This runs automatically via `make test` and `make build`, but must be run manually before `swift test` or `swift build` if you bypass the Makefile.

## Architecture

Two Swift Package Manager targets:

- **RemindCore** (library) — Domain layer. Models (`ReminderItem`, `ReminderList`, `ReminderDraft`, `ReminderUpdate`), `RemindersStore` actor (EventKit bridge), date parsing, filtering, ID resolution, error types. No CLI dependencies. Links `EventKit` framework directly.
- **remindctl** (executable) — CLI layer. Uses [Commander](https://github.com/steipete/Commander) for argument parsing. `CommandRouter` dispatches to `CommandSpec` structs (one per subcommand in `Commands/`). Output formatting (`--json`, `--plain`, `--quiet`) is handled by `OutputRenderer`.

Key patterns:

- `RemindersStore` is an `actor` — all EventKit access is isolated there. The `fetchReminders` callback bridge uses a local `Sendable` struct to cross the isolation boundary. Batch operations (`completeReminders`, `deleteReminders`) use `commit: false` with a single `eventStore.commit()` for transactional semantics.
- `CommandSpec` holds a command's name, signature, usage examples, and a `@Sendable` async closure. Commands are registered in `CommandRouter.init()`. No `@unchecked Sendable` anywhere in the codebase.
- `Labels` enum in `CommandSignatures.swift` centralizes all flag/option label strings as `static let` constants. Never use bare string labels.
- `FieldUpdate<T>` enum (`.unchanged`, `.set(T)`, `.clear`) replaces double-optional (`Date??`) for update semantics in `ReminderUpdate`.
- `ReminderItem` conforms to `Comparable` (sorted by due date, then title). `ReminderFiltering.sort` uses `.sorted()`.
- `IDResolver` accepts both 1-based display indices and UUID prefixes (minimum 4 chars) to identify reminders.
- `ReminderFilter` / `ReminderFiltering` handles filter parsing (`today`, `tomorrow`, `week`, date strings) and application. The `show` command is implicit — bare filter tokens like `remindctl today` are rewritten to `remindctl show today`.
- `Info.plist` is embedded into the binary via linker flags (`-sectcreate __TEXT __info_plist`) so the Reminders TCC permission prompt shows the app name.

## Code style

- Swift 6 strict concurrency (`swiftLanguageModes: [.v6]`). All types use proper `Sendable` conformance — no `@unchecked Sendable`.
- 2-space indentation, 120-char line length (configured in `.swift-format` and `.swiftlint.yml`).
- Formatting: `swift format` (config in `.swift-format`). Linting: `swiftlint` (config in `.swiftlint.yml`).
- File-scoped declarations use `private` (not `fileprivate`).
- Date parsing uses cached `DateFormatter` instances and `Date.ISO8601FormatStyle` (no per-call allocation). Display formatting uses `Date.FormatStyle`.

## Testing

Two test targets: `RemindCoreTests` (core logic) and `remindctlTests` (CLI helpers). Tests use Swift Testing (`@Test`, `#expect`) with parameterized `@Test(arguments:)` where applicable. No `@MainActor` on test structs (the code under test is not actor-isolated).

`EventKitStore.swift` is excluded from the coverage gate (it requires live Reminders access). Coverage minimum is 80% over `Sources/RemindCore/` (configurable via `COVERAGE_MIN` env var). Manual test procedures are in `docs/manual-tests.md`.

## Release process

Documented in `docs/RELEASING.md`. Version source of truth is `version.env` (`MARKETING_VERSION=X.Y.Z`). Signing and notarization happen locally via `scripts/sign-and-notarize.sh`, not in CI. The release workflow (`.github/workflows/release.yml`) is for manual rebuilds only.

## CI

GitHub Actions on macOS 26. Runs: swift-format lint, swiftlint, test with coverage gate, release build. See `.github/workflows/ci.yml`.
