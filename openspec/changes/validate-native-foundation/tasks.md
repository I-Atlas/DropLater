# Validate the native foundation

Resume the first unchecked task for the available platform. Follow the [native test checklist](design.md#native-test-checklist) and record [results](#native-results) separately from implementation work.

## 1. Milestone 0 — repository and builds

- [x] 1.1 Define shelf and sharing contracts and inspect the six rows of [cases.tsv](../../../specs/fixtures/cases.tsv) against the shared fixture files.
- [x] 1.2 Provide the shared Xcode scheme and XCTest target. Run `./apps/macos/check.sh` and verify both signatures and arm64-only binaries.
- [x] 1.3 Add the Rust model, probe, manifest, candidate Cargo.lock and tests. Verify the test source consumes the same fixture table.
- [ ] 1.4 On Windows 11 x64, verify or regenerate the lockfile with Cargo and include it in version control. From a clean checkout run the [locked commands](../../../README.md#windows-development) and record results.
- [ ] 1.5 Compare the Windows test results with XCTest for all six shared rows, including distinct contents for the two sample.txt files. Record both outcomes below.

## 2. Milestone 1 — macOS

- [x] 2.1 Implement the menu bar panel, shortcut and shake detector. Verify placement and synthetic shake tests locally.
- [x] 2.2 Provide native file input, copy-only output and Share. Run the file URL and provider tests and inspect the picker with synthetic files.
- [x] 2.3 Verify the chooser, selection, shelf windows, docking, colors and picker dismissal on a Mac.
- [ ] 2.4 Exercise the menu and configurable shortcut at display edges, across Spaces and on a second display with full-screen Finder. Verify focus before and after a deliberate click.
- [ ] 2.5 Collect two files from different Finder folders using shortcut and shake during live drags. Record whether the same drag lands, monitoring prompts, false triggers and fallback behavior.
- [ ] 2.6 Drag both files to Finder in one operation. Compare both copies with `cmp`, cancel a second drag with Escape and check that the originals and shelf are unchanged.
- [ ] 2.7 Inspect a direct two-file drop into a blank draft, then Share one selected file and all files in separate drafts. Check names and counts, repeat with same-named files and discard the test drafts without sending.
- [ ] 2.8 Check drops onto tabs and between shelves, self-drop rejection, Reduce Motion and saved preferences after relaunch. Record outcomes separately from the transfer checks.

## 3. Windows desktop app

For Milestone 1, build a native Windows 11 x64 version of DropLater in `apps/windows/`. Use the existing Rust model and shared fixtures. Keep the CLI probe available for development.

- [ ] 3.1 Add and lock eframe, drag and windows-rs on a connected Rust host. Verify the locked build and tests on Windows 11 x64.
- [ ] 3.2 Build the desktop executable with a tray menu, a borderless topmost shelf and a configurable shortcut. Verify reveal, hide, reopen and Quit across displays and virtual desktops without stealing focus during a drag.
- [ ] 3.3 Test real Explorer file input from two directories. If OLE replacement is necessary, verify one registration per HWND and clean teardown on window close.
- [ ] 3.4 Implement shake during an external drag. Verify same-drag acceptance, single reveal, false triggers and shortcut fallback.
- [ ] 3.5 Test a copy-only two-file drag to Explorer and an unsent Outlook draft. Compare copies with `fc.exe /b`, check attachments and verify Escape prevents any copy.
- [ ] 3.6 Show Windows Share from the shelf HWND. Inspect selection and whole-shelf payloads, repeat invocation and cancel without sending. Record any unavailable target.
- [ ] 3.7 Launch the x64 release EXE directly from Explorer without a terminal. Collect files from two folders, inspect names and counts, select a subset, drag or share it, and cancel. Confirm the shelf retains both files and the originals are unchanged.

## 4. Foundation exit

- [ ] 4.1 Complete the [native results table](#native-results) with separate Finder and Explorer evidence. Leave this task open while required interactions remain unobserved.
- [ ] 4.2 Compare the recorded results against [platform builds](specs/platform-builds/spec.md) and [native transfers](specs/native-transfers/spec.md). Reproduce and resolve failures before declaring Milestones 0–1 complete.

## Planned follow-up

These tasks belong to later milestones and do not block foundation validation.

- **Milestone 4 — [Distribute the desktop apps](../../roadmap.md#distribution-tasks).** Produce a macOS arm64 DMG and a Windows x64 EXE installer. Verify both on clean machines and prepare checksums for GitHub Releases.
- **Milestone 5 — [Add automatic software updates](../../roadmap.md#automatic-update-tasks).** Check for newer versions on both platforms, verify downloads and install at a safe restart. Test a real upgrade and recovery from a failed update.

## Native results

On 2026-12-22, `./apps/macos/check.sh` passed all 16 tests, including the six shared fixture cases, on macOS 27.0.1 (26A434) arm64 with Xcode 27.2 and Swift 6.4.2. Debug and Release both passed signature checks and contained only arm64. The script runs the XCTest bundle directly because the sandbox blocked the Xcode test manager. The macOS 14 deployment target was checked but has not been exercised on macOS 14.

The Mac test builds verified the single chooser, grid selection, independent windows, docking on both edges, color preferences, light and dark appearances and reversible expansion. Global shortcut and shake checks during a real external drag remain open.

| Platform and route | Copy or payload | Cancellation | System share UI |
| --- | --- | --- | --- |
| macOS arm64 · Finder → shelf → Finder | Real drag pending | Escape during drag pending | Finder's picker opened for notes.txt |
| macOS arm64 · Shelf → Messages | Messages opened. Attachment names, counts and direct drag remain unverified. | Picker cancellation retained all files and selection. Draft dismissal pending. | DropLater's picker opened for one and two files. No recipient was entered or content sent. |
| Windows 11 x64 · Explorer → shelf → Explorer and Outlook | Pending | Pending | Pending |

Cargo was unavailable on the Mac. The Windows lockfile was prepared manually and still needs verification on a Windows host. Strict OpenSpec validation also remains pending because the CLI was unavailable and the npm registry could not be reached.
