# Platform builds

## Purpose

Make both native projects reproducible on their initial host architectures and test their shared file behavior against the same examples.

## ADDED Requirements

### Requirement: Apple Silicon builds

The macOS project SHALL build Debug and Release for macOS 14 or newer with Swift 6, a shared Xcode scheme and `ARCHS = arm64` in both configurations. It MUST exclude Intel, Universal and Rosetta build paths.

#### Scenario: Check an arm64 checkout

- **WHEN** a developer runs `./apps/macos/check.sh` from a clean checkout with full Xcode on Apple Silicon
- **THEN** the XCTest bundle passes and both local app signatures verify
- **AND** `lipo -archs` reports exactly `arm64` for each executable

### Requirement: Windows x64 builds

The Windows project SHALL provide a reproducible Windows 11 x64 build and test entry point using stable Rust and a checked-in Cargo.lock. Native Windows ARM64 support is deferred.

#### Scenario: Verify the dependency lock

- **WHEN** a developer runs `cargo test --locked` and `cargo build --release --locked` in `apps/windows` on a clean Windows x64 host with the required toolchain
- **THEN** tests pass and the release executable builds without rewriting the lockfile

### Requirement: Windows desktop entry point

The Windows x64 application SHALL launch from Explorer without requiring a terminal and expose its shelf through a system tray menu.

#### Scenario: Launch and reopen the Windows shelf

- **WHEN** a user opens the release EXE in Explorer and hides the shelf
- **THEN** the tray menu can reopen the shelf without starting another instance
- **AND** choosing Quit removes the tray icon and exits the application

### Requirement: Shared behavior examples

Both suites SHALL consume the same `specs/fixtures/cases.tsv` and local fixture files. They MUST compare the frozen payload, final references and final selection.

#### Scenario: Compare platform results

- **WHEN** each suite runs the same-name, duplicate, missing, cancelled-drag, failed-share and selection-change rows
- **THEN** both meet the expected results for every row
- **AND** the two same-named fixture files have distinct contents
