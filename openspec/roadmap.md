# DropLater roadmap

**Drag now. Drop later.** DropLater is a free, open-source desktop utility for collecting items from several windows, then dragging or sharing them together.

The [OpenSpec guide](README.md) lists the current contracts. The [foundation tasks](changes/validate-native-foundation/tasks.md) track what each platform has demonstrated.

| Milestone | Outcome | Exit condition |
| --- | --- | --- |
| 0 | Reproducible native builds | Both projects build and run their tests from a clean checkout on the target architecture. |
| 1 | Native file transfer | Finder and Explorer each pass real drag, draft, cancellation, shake and share checks. |
| 2 | Mixed-content shelf | Collect, select, cancel and retry with files, links and text. Measure large workloads. |
| 3 | Native sharing | Each platform passes the payload and failure matrix, including selection changes during a transfer. |
| 4 | First public build | Clean machines pass native checks with the packaged builds. |
| 5 | Extensions | Deliver one independently tested addition at a time after the MVP. |

Only Milestones 0–1 are active. A native interaction without evidence stays pending. Prepare later changes one at a time when their prerequisites pass.

## Product contract

A designer drags two photos from one folder, shakes the pointer, and drops them onto a small shelf beside the cursor. They add a PDF from another folder, switch to a message, and drag all three attachments into the draft. Alternatively, they select only the photos and choose **Share 2 items**. Cancelling leaves all three items available. The original files stay in place.

Use [Dropover](https://dropoverapp.com/) and the [DropShelf feature list](https://github.com/Horn2208/DropShelf#features) as behavioral references. Give DropLater its own interface, branding, copy, and implementation. DropShelf uses PolyForm Noncommercial 1.0.0. Do not import its source, assets, bundled libraries, signing configuration, or update feed. Verify dependency licenses. The repository currently carries [GPLv3](../LICENSE). MIT remains a proposal for original work. Resolve the license, copyright holder and year with the owner before publication.

### Platform decisions

| Area | macOS | Windows |
| --- | --- | --- |
| Initial target | macOS 14+, Apple Silicon **arm64 only** | Windows 11 x64, then native ARM64 after validation |
| Implementation | Swift 6, SwiftUI for presentation, AppKit for windows and drag sessions | Stable Rust, egui/eframe for rendering, windows-rs for Win32, OLE and WinRT |
| Entry point | Menu bar utility with a floating NSPanel | Tray utility with a borderless topmost window |
| External drag | NSDraggingDestination and NSDraggingSource | Start with egui file input and the drag crate for output. Use native OLE where needed |
| Sharing | NSSharingServicePicker plus direct AirDrop, Messages and Mail actions | Windows Share UI owned by the shelf HWND |
| Packaging | arm64 DMG | Portable x64 ZIP containing the EXE, installer later |

Treat macOS 14 and Windows 11 x64 as initial support baselines. Apple Silicon exclusivity is a hard requirement for the Mac app.

Keep both apps in one repository. Share behavior specs, fixtures, branding and release conventions. Keep application logic native to each target for the first release. Revisit a shared Rust core only after identifying substantial duplication. Avoid a WebView, server, accounts, analytics, and cloud storage.

## 0. Establish the repository and a testable contract

The [platform build requirements](changes/validate-native-foundation/specs/platform-builds/spec.md) cover reproducible builds and the shared test entry points. Keep native code and tests under `apps/macos/` and `apps/windows/`. Use the [shared fixtures](README.md#shared-fixtures) in both suites.

## 1. Prove the native drag and share workflow

Follow the [proposal](changes/validate-native-foundation/proposal.md) and [implementation tasks](changes/validate-native-foundation/tasks.md). Validate the [native transfer requirements](changes/validate-native-foundation/specs/native-transfers/spec.md) using the [desktop checklist](changes/validate-native-foundation/design.md#native-test-checklist). Prioritize the Mac. Continue independent Windows work when a Windows host is available.

The Mac prototype already includes selected interface features from later milestones by request. Keep those behaviors in the [macOS shelf contract](specs/macos-shelf/spec.md). Their presence does not satisfy either foundation exit check.

## 2. Implement the usable shelf

Deferred until the foundation passes. Extend the [file shelf](specs/shelf/spec.md) and reuse the existing macOS controls.

### State and data

- Model stable shelf and item IDs, ordered items, selection, original display names, type, availability, and ownership. Distinguish references to user files from temporary content created by DropLater.
- Support local files, directories, images without backing files, plain text and web URLs. Prefer the original file representation when a single drag offers several formats. Preserve names and extensions. Treat text as data. Never fetch a URL just to show a preview.
- Deduplicate identical file references within a shelf without merging different files that share a name. Handle inaccessible, renamed, offline, or deleted files with a visible status and a remove or locate action.
- Keep large files lazy. Generate thumbnails off the UI thread with bounded concurrency, cancellation and a memory limit. Use a private cache for generated data. Keep temporary exports alive until their consumers are finished. Clean up only files owned by DropLater.
- Clearing an item, clearing a shelf, closing a window, cancelling a transfer or quitting must never delete, rename or move the user's original files.

### Interface and interaction

- Start compact with stacked previews, an item count, a clear drop target, and a visible Share button. Expand into a selectable list or grid for inspection. Keep utility controls small but accessible and give icon buttons tooltips and accessible names.
- Distinguish empty, drag-hover, populated, selected, preparing, unavailable and error states. Use native typography, system light and dark themes, visible focus, sufficient contrast, and reduced motion. Avoid continuous rendering while idle.
- Support click, platform modifier-click, Shift range selection, Select All, Escape, Delete from shelf, drag one, drag selection, and drag stack. Pressing Escape must first cancel the active interaction. Closing a populated shelf hides it without silently discarding items. Provide an explicit Quit command.
- Make shake detection deterministic. Use timestamped samples, alternating direction changes, minimum travel, a time window and a cooldown. Test recorded synthetic trajectories with different display scales. Suppress repeated openings for a single drag. Offer adjustable sensitivity and an off switch.
- Provide Show in Finder or Explorer, Copy Paths, Copy to Clipboard and a preview. Use Quick Look on macOS and a lightweight local preview or shell fallback on Windows.

**Exit check** — Collect files from two folders, append a link and pasted text, select a subset, drag out, cancel and retry. Verify original contents and paths remain unchanged. Test a large file and 500 small items. Record observed latency, memory and idle CPU on the test machine.

## 3. Complete native sharing for the MVP

Deferred until mixed content is available. The [current sharing contract](specs/sharing/spec.md) blocks a handoff if any requested file is missing. This milestone adds an explicit choice to continue with available items.

**Share is a primary action on the shelf.** Put it in the toolbar, the context menu and the keyboard command list. Give the user a clear count and a chance to change the selection before invoking the OS.

| User action | Content to prepare |
| --- | --- |
| Toolbar Share with an active selection | Only the selected items, in shelf order |
| Toolbar Share without a selection | Every item on the active shelf |
| Context menu on a selected item | The existing selection |
| Context menu on an unselected item | Only the clicked item |
| Share All | Every item, regardless of selection |
| Empty shelf | Disable sharing |

Freeze the intended item IDs and content references when the action begins. Revalidate access before handoff. If some items are unavailable, identify them and ask whether to continue with the remaining items. Never silently omit content, include other shelves, or replace a missing file with its local path.

### macOS

- Use NSSharingServicePicker anchored to the Share button. Offer direct AirDrop, Messages and Mail actions through NSSharingService when the service exists and can handle the exact payload.
- Pass file URLs, text, URL objects and images in appropriate native forms. Keep services, delegates, security-scoped access and generated files alive through the operation.
- Add a configurable AirDrop shortcut. After a confirmed successful AirDrop handoff, optionally ask whether to remove the shared items. Default to keeping them. Never clear items on picker dismissal, ambiguous completion or failure.

### Windows

- From the desktop UI thread, use IDataTransferManagerInterop with the real shelf HWND, GetForWindow and ShowShareUIForWindow. Handle DataRequested and set a meaningful DataPackage title.
- Use storage items for files, text for plain text and web links for HTTP(S) URLs. Use a request deferral for asynchronous preparation and complete it on all paths. Dispose event subscriptions correctly and test repeated invocations.
- Let Windows offer compatible targets, including Nearby Sharing when available. Do not advertise direct AirDrop or automatic Mac-to-Windows transfers. If the picker is unavailable, preserve the selection and offer an explicit fallback such as Copy or Reveal.

### Mixed payloads and failure handling

Some targets accept only one representation. For an incompatible mix, offer an explicit **Share as ZIP** option. Put files and generated UTF-8 text or link files in a temporary archive, preserve extensions, resolve name collisions, and avoid exposing absolute local paths. Never silently upload, send, or convert the user's data.

Model preparation, handoff, confirmed completion, cancellation, failure and unknown outcome separately. Opening a picker or preparing a draft is not proof of delivery. Preserve items on unknown outcome. If another item arrives while a share is pending, it must never be shared or cleared by that operation.

**Exit check** — Test one file, multiple files, a URL, text, an image, a mixed selection, a missing file, no eligible service, cancellation, repeated sharing, and a changed selection mid-operation. Use synthetic content and unsent drafts. Keep live transfers to another device pending unless explicitly authorized.

### Required acceptance case

Use three synthetic files, A, B and C. Select A and C, start sharing, then simulate adding D and changing the selection to B. The share adapter must receive only A and C. Cancelling leaves A, B, C and D on the shelf. If a confirmed AirDrop handoff is followed by explicit removal, only the original shared IDs may be removed. Repeat with A and C named identically in different folders and verify their distinct contents.

## 4. Package and verify the first public build

Deferred until the native shelf and sharing checks pass.

- Create independent GitHub Actions build and test jobs for a native Apple Silicon runner and a Windows x64 runner. Use path filters for platform-only changes. Run both jobs for shared specs and release tags. Run Rust formatting, Clippy, tests and a release build. Run Xcode tests and a Release archive for arm64.
- Make packaging reproducible locally and in CI. On macOS verify the runner architecture and assert that `lipo -archs` for the shipped main executable returns exactly `arm64`. Check that every bundled helper and framework supports arm64. Verify the app signature and inspect the app inside the final DMG.
- Support a no-paid-account macOS build with ad hoc signing. Explain the first-launch Gatekeeper warning in the installation guide. Keep Developer ID signing, notarization and stapling as a separate optional release profile. Never disable system security checks. Never silently downgrade a requested signed build to ad hoc.
- On Windows test the portable build from a clean user account without a development toolchain. Document possible SmartScreen warnings for an unsigned build. Keep publisher signing optional and separate from CI for pull requests.
- Prepare one versioned GitHub release with `DropLater-<version>-macos-arm64.dmg`, `DropLater-<version>-windows-x64.zip` and `SHA256SUMS`. Add Windows ARM64 only after native build and interaction tests pass. Provide a dry run that produces artifacts without publishing.
- Write an English README with authentic screenshots when available, a short usage guide, platform requirements, permissions, build instructions, known limitations and privacy behavior. Clearly distinguish passing CI from verified desktop behavior.

**MVP completion** — Both target platforms pass the native interaction checklist. The release artifacts work on clean machines. The app can collect, preview, drag out and share a selection without modifying originals. Document all remaining gaps. Never label an unverified feature as shipped.

## 5. Extend after the MVP

Implement one independently testable feature at a time, in this order. Reuse the Mac prototype’s session-only shelves, pins, colors and edge tabs. Persistent history is still a separate decision.

1. **Multiple shelves and history.** Named and pinned shelves, colors, edge docking, restore and clear controls, optional local history with retention. Resolve stale references safely. Use security-scoped bookmarks where the macOS sandbox requires them.
2. **Power selection and actions.** Rectangle selection with edge auto-scroll, configurable shortcuts, rename an exported copy, compress to ZIP, safe archive extraction into a private directory. Limit expanded size and entry count, reject traversal and escaping links.
3. **Desktop integration.** Launch at login, Finder and Explorer context actions, menu bar drop where supported, optional MacBook notch target. Check signing, packaging and extension requirements before promising support in free builds.
4. **Updates.** Integrate Sparkle 2 on macOS with a project-owned EdDSA key and HTTPS feed. Keep private keys outside the repository. Test a real version upgrade and rejection of an invalid signature. Use a manual GitHub Releases link until the feed is ready. Start Windows with an explicit release-page link. Do not execute unverified downloads.
5. **Optional tools.** Local image conversion, PDF composition and media trimming. Keep outputs separate from originals. Review third-party license and distribution requirements before adding codecs. Treat clipboard history as a separate opt-in feature with local expiry, pause and clear controls.

Cloud links, a custom transfer server, background clipboard recording by default and a direct cross-platform device protocol are outside the initial scope.

## Implementation references

- [Apple AppKit drag and drop](https://developer.apple.com/documentation/appkit/drag-and-drop) and [NSSharingService](https://developer.apple.com/documentation/appkit/nssharingservice)
- [Windows desktop Share UI](https://learn.microsoft.com/en-us/windows/apps/develop/ui/display-ui-objects) and [DataRequest](https://learn.microsoft.com/en-us/uwp/api/windows.applicationmodel.datatransfer.datarequest)
- [Windows Shell data transfer](https://learn.microsoft.com/en-us/windows/win32/shell/datascenarios), [egui input](https://docs.rs/egui/latest/egui/struct.RawInput.html) and [Rust drag](https://docs.rs/drag/latest/drag/)
- [GitHub-hosted runner architectures](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [Apple notarization](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution) and [Sparkle setup](https://sparkle-project.org/documentation/)
