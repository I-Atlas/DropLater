# DropLater

Drag now. Drop later. Collect files from several folders, then drag or share them together.

| Compact shelf | Expanded shelf |
| --- | --- |
| [![DropLater showing a stack of three files and the Share button](images/1.webp)](images/1.webp) | [![DropLater showing three previews with filenames, folders and the Drag all 3 control](images/2.webp)](images/2.webp) |

This is a file-only macOS prototype. The Windows target currently contains a Rust shelf model and command-line probe. See the [foundation tasks](openspec/changes/validate-native-foundation/tasks.md) for verified behavior and remaining checks.

## macOS

Use an Apple Silicon Mac with macOS 14 or newer and full Xcode with Swift 6. Run from the repository root in a native arm64 shell.

```sh
./apps/macos/check.sh
open .build/mac/Build/Products/Debug/DropLater.app
```

The check builds Debug, executes the XCTest bundle, builds Release and checks both signatures and executable architectures. For interactive development open `apps/macos/DropLater.xcodeproj` and run the shared **DropLater** scheme. Local builds use ad hoc signing. No account or third-party packages are needed.

1. Use the menu bar stack icon or **Control–Option–S** to bring the most recent shelf to the pointer. Choose **New Shelf** or press **Command-N** with a shelf focused to open an independent window.
2. Drop files from Finder, click **Drop for later** on an empty shelf or choose **… → Add Files…**. Repeated clicks bring the same chooser forward. Its message names the shelf that will receive the files. To try shake-to-reveal, hold a file and move the pointer horizontally back and forth twice in under a second.
3. Drag the stack to copy the files together. Click the stack, its caption or the down chevron to open the grid. The folder name beneath each filename distinguishes duplicates. The up chevron collapses the grid and preserves the selection.
4. Click a file to select it. Command-click toggles individual files, Shift-click selects a range and Command-A selects all. Drag a selected file to copy the selection or an unselected file to copy just that file. The bottom stack handle and Share button use the current selection, defaulting to all files.
5. Click blank space to deselect. In the grid, Delete or **−** removes selected references and leaves the original files untouched. Escape clears a selection, then collapses the grid, then hides the shelf.
6. Move the shelf by its top grip. Release near the left or right edge to dock it. You can also choose **Dock Left** or **Dock Right** from **…**. Click the small tab to restore the shelf.
7. Open **…** and choose a swatch to color that shelf. The gray swatch restores the neutral appearance. **Settings → New shelf color** sets the default for future shelves and keeps existing colors intact.
8. Use **…** to rename or pin a shelf. **×** or **Command-W** closes the window. Reopen populated or pinned shelves from **Pinned Shelves** and **Recent Shelves** in the menu bar. Empty unpinned shelves are discarded on close. **Quit DropLater** forgets all shelves, including pins.

**Settings** (Command-comma) saves the launch, docking and animation preferences, shake sensitivity and shortcut (Control–Option–S, D or L). macOS Reduce Motion overrides animation. File previews use macOS Quick Look with system icons as a fallback.

With shake enabled, the app observes left-button drag motion and release in other apps. It does not record a pointer history or request Accessibility privileges. Setting sensitivity to Off removes the monitor. If gesture events are unavailable, try the shortcut or menu. The shelf has no network service or background upload.

## Windows development

Use stable Rust with Cargo 1.83 or newer and the Visual Studio C++ build tools on Windows 11 x64. These commands exercise the dependency-free probe and shared behavior tests. Native Explorer, tray and Share integration remain pending.

```powershell
cd apps/windows
cargo test --locked
cargo build --release --locked
cargo run --locked -- ../../specs/fixtures/notes.txt ../../specs/fixtures/north/sample.txt
```

## Specifications and roadmap

Start with the [OpenSpec guide](openspec/README.md). Milestones 0–1 remain open until the native workflow passes on both platforms.

- [File shelf](openspec/specs/shelf/spec.md), [sharing](openspec/specs/sharing/spec.md) and [macOS interactions](openspec/specs/macos-shelf/spec.md)
- [Native foundation proposal](openspec/changes/validate-native-foundation/proposal.md) and [implementation tasks](openspec/changes/validate-native-foundation/tasks.md)
- [Shared test cases](specs/fixtures/cases.tsv) and [native test checklist](openspec/changes/validate-native-foundation/design.md#native-test-checklist)
- [Milestones and acceptance criteria](openspec/roadmap.md)

The repository includes [GPLv3](LICENSE). The proposed MIT license and copyright notice still need an owner decision.
