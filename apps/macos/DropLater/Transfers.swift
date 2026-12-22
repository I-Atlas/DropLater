import SwiftUI
import AppKit

@MainActor
final class DropHost: NSView {
    private let shelf: Shelf

    init(shelf: Shelf, preferences: Preferences, perform: @escaping (ShelfAction) -> Void) {
        self.shelf = shelf
        super.init(frame: .zero)
        let backdrop = NSVisualEffectView(frame: bounds)
        backdrop.material = .popover
        backdrop.blendingMode = .behindWindow
        backdrop.state = .active
        backdrop.wantsLayer = true
        backdrop.layer?.cornerRadius = 23
        backdrop.layer?.cornerCurve = .continuous
        backdrop.layer?.masksToBounds = true
        backdrop.autoresizingMask = [.width, .height]
        addSubview(backdrop)

        let view = ShelfView(shelf: shelf, preferences: preferences, perform: perform)
        let host = NSHostingView(rootView: view)
        host.sizingOptions = []
        host.frame = bounds
        host.autoresizingMask = [.width, .height]
        addSubview(host)
        registerForDraggedTypes([.fileURL])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        guard (sender.draggingSource as? DragHandle)?.shelf !== shelf,
              sender.draggingSourceOperationMask.contains(.copy),
              sender.draggingPasteboard.availableType(from: [.fileURL]) != nil else { return [] }
        shelf.hovering = true
        return .copy
    }

    override func draggingUpdated(_ sender: NSDraggingInfo) -> NSDragOperation {
        shelf.hovering && sender.draggingSourceOperationMask.contains(.copy) ? .copy : []
    }

    override func draggingExited(_ sender: NSDraggingInfo?) { shelf.hovering = false }

    override func prepareForDragOperation(_ sender: NSDraggingInfo) -> Bool {
        draggingUpdated(sender) == .copy
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        defer { shelf.hovering = false }
        guard draggingUpdated(sender) == .copy,
              let urls = sender.draggingPasteboard.readObjects(
                  forClasses: [NSURL.self], options: [.urlReadingFileURLsOnly: true]
              ) as? [URL], !urls.isEmpty else { return false }
        let files = urls.filter { (try? $0.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true }
        guard files.count == urls.count else {
            shelf.notice = "Drop readable files only."
            return false
        }
        shelf.append(files)
        return true
    }
}

final class DragHandle: NSView, NSDraggingSource {
    var shelf: Shelf?
    var file: URL?
    private var down: NSPoint?
    private var activeItems: [NSDraggingItem] = []

    override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    override func mouseDown(with event: NSEvent) {
        window?.makeKey()
        down = event.locationInWindow
    }

    override func mouseUp(with event: NSEvent) {
        guard down != nil else { return }
        down = nil
        guard bounds.contains(convert(event.locationInWindow, from: nil)) else { return }
        if let file {
            shelf?.select(file, extending: event.modifierFlags.contains(.command),
                          range: event.modifierFlags.contains(.shift))
        } else {
            (window as? ShelfPanel)?.perform(.toggle)
        }
    }

    override func mouseDragged(with event: NSEvent) {
        guard let down, activeItems.isEmpty,
              hypot(event.locationInWindow.x - down.x, event.locationInWindow.y - down.y) >= 4 else { return }
        self.down = nil
        guard let files = shelf?.snapshot(dragging: file) else { return }
        let origin = convert(event.locationInWindow, from: nil)
        activeItems = Self.dragItems(files, at: origin)
        let session = beginDraggingSession(with: activeItems, event: event, source: self)
        session.draggingFormation = .pile
    }

    static func dragItems(_ files: [URL], at origin: CGPoint) -> [NSDraggingItem] {
        files.enumerated().map { index, url in
            let item = NSDraggingItem(pasteboardWriter: url as NSURL)
            let offset = CGFloat(min(index, 4) * 3)
            let frame = NSRect(x: origin.x - 20 + offset, y: origin.y - 20 - offset, width: 40, height: 40)
            item.setDraggingFrame(frame, contents: NSWorkspace.shared.icon(forFile: url.path))
            return item
        }
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .copy
    }

    func ignoreModifierKeys(for session: NSDraggingSession) -> Bool { true }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        activeItems = []
    }
}

struct DragArea: NSViewRepresentable {
    let shelf: Shelf
    var file: URL?
    func makeNSView(context: Context) -> DragHandle {
        let handle = DragHandle()
        handle.file = file
        handle.toolTip = file?.path ?? "Drag to copy files or click to switch views"
        handle.shelf = shelf
        return handle
    }
    func updateNSView(_ nsView: DragHandle, context: Context) {}
}

struct ShareButton: NSViewRepresentable {
    let shelf: Shelf
    let count: Int

    func makeNSView(context: Context) -> PickerButton {
        let button = PickerButton()
        button.isBordered = false
        button.imageScaling = .scaleNone
        button.contentTintColor = .labelColor
        button.image = NSImage(systemSymbolName: "square.and.arrow.up", accessibilityDescription: nil)
        button.imagePosition = .imageOnly
        button.shelf = shelf
        button.target = button
        button.sendAction(on: .leftMouseDown)
        button.action = #selector(PickerButton.presentPicker)
        return button
    }

    func updateNSView(_ button: PickerButton, context: Context) {
        let label = "Share \(count) \(count == 1 ? "item" : "items")"
        button.setAccessibilityLabel(label)
        button.toolTip = label
        button.isEnabled = count > 0
    }

    static func providers(for files: [URL]) -> [NSItemProvider]? {
        // Raw NSURLs produced an empty service list on macOS 27. File providers
        // advertise the content type as well as the original file URL.
        var providers: [NSItemProvider] = []
        for url in files {
            guard let provider = NSItemProvider(contentsOf: url) else { return nil }
            providers.append(provider)
        }
        return providers
    }

    final class PickerButton: NSButton, @preconcurrency NSSharingServicePickerDelegate {
        var shelf: Shelf?
        private var picker: NSSharingServicePicker?

        @objc func presentPicker() {
            guard let urls = shelf?.snapshot() else { return }
            guard let providers = ShareButton.providers(for: urls) else {
                shelf?.notice = "Could not prepare all files for sharing."
                return
            }
            NSApp.activate()
            window?.makeKey()
            let picker = NSSharingServicePicker(items: providers)
            self.picker = picker
            picker.delegate = self
            picker.show(relativeTo: bounds, of: self, preferredEdge: .minY)
        }

        func sharingServicePicker(_ sharingServicePicker: NSSharingServicePicker,
                                  didChoose service: NSSharingService?) {
            // Choosing a target does not confirm delivery. Keep all references.
            if sharingServicePicker === picker { picker = nil }
        }
    }
}

struct MoveGrip: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Grip() }
    func updateNSView(_ view: NSView, context: Context) {}

    private final class Grip: NSView {
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
        private var start: CGPoint?
        private var origin: CGPoint = .zero
        private var moved = false

        override func mouseDown(with event: NSEvent) {
            guard let panel = window as? ShelfPanel else { return }
            if panel.shelf.progress != nil { panel.fitContents() }
            start = panel.convertPoint(toScreen: event.locationInWindow)
            origin = panel.frame.origin
            moved = false
        }

        override func mouseDragged(with event: NSEvent) {
            guard let panel = window as? ShelfPanel, let start else { return }
            let point = panel.convertPoint(toScreen: event.locationInWindow)
            guard moved || hypot(point.x - start.x, point.y - start.y) > 3 else { return }
            moved = true
            panel.setFrameOrigin(CGPoint(x: origin.x + point.x - start.x, y: origin.y + point.y - start.y))
        }

        override func mouseUp(with event: NSEvent) {
            start = nil
            guard let panel = window as? ShelfPanel else { return }
            if moved { panel.finishMoving() }
            else { panel.shelf.clearSelection() }
        }
        override func resetCursorRects() { addCursorRect(bounds, cursor: .openHand) }
    }
}
