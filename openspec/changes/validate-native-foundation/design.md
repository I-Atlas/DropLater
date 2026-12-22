# Native foundation design

## Context

The [current contracts](../../README.md#current-contracts) describe the file-only prototype. The Mac project has a working panel, model, chooser, drag adapters and picker. The Windows project has a Rust model, tests and a CLI probe. See the [native results](tasks.md#native-results) for verified behavior.

## Goals / Non-Goals

Prove [reproducible builds](specs/platform-builds/spec.md) and [OS interoperability](specs/native-transfers/spec.md) on the initial architectures. Keep the existing Mac controls usable throughout. Leave directories, generated content, persistent history, installers and direct service actions for their roadmap stages.

## Decisions

### Share examples across native models

Maintain the [same test cases](../../../specs/fixtures/cases.tsv) in Swift and Rust. Keep shelf state separate from desktop callbacks. Retain the ordered list and selection in the model. At transfer start, validate access and take an ordered snapshot so a later drop or selection change cannot mutate the request. The receiving adapter holds that snapshot for the operation.

Use native application logic on each platform. An abstraction earns its place when a test needs a substitute or two implementations share behavior. Revisit a shared Rust core only after substantial duplication appears.

### Keep the Mac panel nonactivating during reveal

Use the Swift 6 shared scheme in [apps/macos](../../../apps/macos/) and Swift Package Manager if dependencies become necessary. Host SwiftUI in an AppKit NSPanel. Use a nonactivating reveal for the global shortcut and shake. A deliberate click can take keyboard focus. Clamp placement to the pointer display's visible frame.

Observe only the minimum horizontal drag motion and timing. Reset detection on release and stop monitoring when disabled. Test actual permission requirements before requesting access. Keep the shortcut usable even without gesture monitoring.

Bridge file URL drops and outgoing NSDraggingSession operations through NSView. Advertise copy, reject self-drops and retain the drag items through completion. Anchor NSSharingServicePicker to Share. Keep one NSItemProvider per validated file and reject an incomplete set. Raw URL arrays previously produced an empty service list on the test Mac.

### Test the Windows library path before replacing it

Use stable Rust in [apps/windows](../../../apps/windows/), egui/eframe for rendering and windows-rs for Win32, OLE and WinRT. Start with eframe file input and the drag crate for outbound files. Check real Explorer interoperability and copy-only behavior before accepting this path.

If the libraries cannot provide the required formats or operation mask, isolate the native OLE implementation. Keep the apartment and message loop on the UI thread. Disable any existing handler before registering a replacement IDropTarget. Maintain one target per HWND and revoke it on destruction. Use IDataObject, IDropSource and DoDragDrop as needed. Document thread affinity and lifetime assumptions at each unsafe boundary.

Use IDataTransferManagerInterop from the desktop UI thread with the shelf HWND. Use GetForWindow and ShowShareUIForWindow. Supply storage items and a meaningful title in DataRequested. Complete deferrals on every exit and release subscriptions so repeated shares cannot reuse an old payload.

## Risks / Trade-offs

| Risk | Check and response |
| --- | --- |
| The panel steals the source drag | Try the same held drag through reveal, including Spaces, full-screen apps, virtual desktops and multiple displays. Keep passive reveal separate from deliberate activation. |
| Motion monitoring is unavailable or fires on unrelated gestures | Record prompts, misses and false triggers during window movement and text selection. Retain the menu and shortcut fallback. |
| A picker opens with the wrong files | Inspect the unsent draft's attachment names and count. Test one item, all items and same-named inputs. Keep the shelf intact on unknown outcomes. |
| An internal drag succeeds while an OS drop fails | Check an empty destination directory, compare bytes and cancel a retry with Escape. Never count reordering or a mock service as OS evidence. |

## Native test checklist

Use the [build commands](../../../README.md) and [synthetic files](../../../specs/fixtures/). Test Finder and an unsent Messages draft on macOS, then Explorer and an unsent Outlook draft on Windows 11 x64 when its desktop adapters are ready. Never add recipients, select an AirDrop device or send content.

1. Reveal the shelf from the menu and shortcut near each display edge. On Mac, try Control–Option–S and remap it to D or L. Check a second display, full-screen Finder and Spaces or Windows virtual desktops. Confirm a deliberate click gives the shelf keyboard focus.
2. Drag `notes.txt` from the file manager and reveal the shelf with the shortcut while holding the file. Repeat with `north/sample.txt` using shake. At normal Mac sensitivity, move horizontally at least 32 points per leg with two reversals within 750 ms. Verify the source retains focus and the same drag lands. Check shortcut fallback with monitoring off and record false triggers while moving windows or selecting text.
3. Inspect both filenames, then drag the stack into an empty folder in one operation. Compare both copies with the originals using `cmp` or `fc.exe /b`. Retry in a second empty folder and cancel with Escape. Expect zero copies there and both shelf entries intact.
4. Drag both files into a blank draft and check attachment names and count. Discard the test draft. Select `notes.txt`, open Share and cancel. Confirm both files remain and the selection is intact. Open separate drafts through Share with that selection and then without it. Expect one and two attachments respectively. Repeat with `north/sample.txt` and `south/sample.txt` and discard the test drafts.
5. Update [native results](tasks.md#native-results) with the OS build, CPU, receiving app, copy and cancellation outcomes, observed share UI and gesture findings. Leave unavailable checks pending.

If a replacement desktop adapter regresses behavior, restore the previous handler and verify that no duplicate registration remains. The change requires no migration of user files.
