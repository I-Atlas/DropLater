# Validate the native foundation

## Why

DropLater needs to collect files from several folders and pass them to another application in one operation. The Mac prototype exercises the shelf and picker, but cross-app transfer evidence is incomplete. Windows currently has a model and command-line probe.

## What Changes

- Finish the Milestone 0 build and shared fixture checks for macOS 14+ arm64 and Windows 11 x64.
- Build the Windows 11 x64 desktop app around the existing Rust model. Launch it from Explorer and manage its floating shelf from the system tray.
- Complete and validate Milestone 1 on each desktop. Reveal the shelf during a drag, accept real files, copy them out together and inspect unsent share drafts.
- Record [native results](tasks.md#native-results) separately for Finder and Explorer.
- Keep mixed content, advanced share actions, [distribution and automatic updates](tasks.md#planned-follow-up), and history deferred. Preserve the existing macOS interface.

## Capabilities

### New Capabilities

- `platform-builds` — reproducible native builds and a shared fixture suite.
- `native-transfers` — desktop activation, real file input, outbound drag and the operating system share picker.

### Modified Capabilities

None. The [shelf](../../specs/shelf/spec.md), [sharing](../../specs/sharing/spec.md) and [macOS shelf](../../specs/macos-shelf/spec.md) contracts remain the baseline.

## Impact

Work is confined to the native projects, their tests and the associated documentation. Windows needs locked UI, drag and WinRT dependencies. The Mac build remains Apple Silicon only. No account, external service, system security change or publication is required.

See the [design](design.md) and [tasks](tasks.md).
