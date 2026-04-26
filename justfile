# justfile for remindctl

# Show available recipes
default:
    @just --list

# swift-format in-place
format:
    swift format --in-place --recursive Sources Tests

# swift-format lint + swiftlint
lint:
    swift format lint --recursive Sources Tests
    swiftlint

# Sync version files from version.env
version-sync:
    scripts/generate-version.sh

# Run tests with coverage
test: version-sync
    swift test --disable-sandbox --enable-code-coverage

# Lint + test + coverage gate
check: lint test
    scripts/check-coverage.sh

# Release build into bin/ (ad-hoc codesigned)
build: version-sync
    mkdir -p bin
    swift build -c release --product remindctl
    cp .build/release/remindctl bin/remindctl
    codesign --force --sign - --identifier com.steipete.remindctl bin/remindctl

# Clean rebuild + run debug binary
run *ARGS: version-sync
    swift package clean
    swift build -c debug --product remindctl
    ./.build/debug/remindctl {{ARGS}}

# swift package clean
clean:
    swift package clean
