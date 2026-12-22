import AppKit
import Combine

/// One chooser across all shelves. Its destination is fixed until Add or Cancel.
@MainActor
final class FileChooser {
    private var panel: NSOpenPanel?
    private(set) var destination: Shelf?

    func begin(for shelf: Shelf) -> Bool {
        guard destination == nil else { return false }
        destination = shelf
        return true
    }

    func finish(with files: [URL]?) {
        let shelf = destination
        destination = nil
        panel = nil
        if let files { shelf?.append(files) }
    }

    func choose(for shelf: Shelf) {
        NSApp.activate()
        guard begin(for: shelf) else {
            panel?.makeKeyAndOrderFront(nil)
            return
        }
        let picker = NSOpenPanel()
        panel = picker
        picker.canChooseDirectories = false
        picker.allowsMultipleSelection = true
        picker.prompt = "Add"
        picker.message = "Add files to " + shelf.name
        picker.level = .floating
        picker.begin { [weak self, weak picker] result in
            self?.finish(with: result == .OK ? picker?.urls : nil)
        }
    }

    func cancel(for shelf: Shelf) {
        if destination === shelf { panel?.cancel(nil) }
    }
}

enum ShelfAction {
    case hide, toggle, choose, rename, newShelf, settings, restore, activate
    case dock(DockEdge)
}

@MainActor
final class ShelfPanel: NSPanel {
    let shelf: Shelf
    let preferences: Preferences
    private var sizeObserver: AnyCancellable?
    private var motion: ShelfMotion?
    private var link: CADisplayLink?
    var onAction: ((ShelfAction) -> Void)?
    private var previousFrame: CGRect?
    private var stackFrame: CGRect?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    init(shelf: Shelf, preferences: Preferences) {
        self.shelf = shelf
        self.preferences = preferences
        super.init(contentRect: NSRect(origin: .zero, size: ShelfLayout.compact),
                   styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        title = shelf.name
        isOpaque = false
        backgroundColor = .clear
        hasShadow = true
        level = .floating
        hidesOnDeactivate = false
        isReleasedWhenClosed = false
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        contentView = DropHost(shelf: shelf, preferences: preferences) { [weak self] action in
            self?.perform(action)
        }
        sizeObserver = shelf.$files.map(\.count).removeDuplicates().dropFirst()
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in self?.fitContents() }
    }

    var contentSize: CGSize { ShelfLayout.size(expanded: shelf.expanded, count: shelf.files.count) }

    func perform(_ action: ShelfAction) {
        switch action {
        case .toggle: toggleGrid()
        case .restore: restore()
        default: onAction?(action)
        }
    }

    func show(near point: CGPoint, on screen: NSScreen, avoiding frames: [CGRect] = []) {
        stopMotion()
        shelf.dock = nil
        previousFrame = nil
        stackFrame = nil
        let work = screen.visibleFrame
        var target = shelfFrame(near: point, size: contentSize, in: work)
        for step in 1...max(1, frames.count) {
            guard frames.contains(where: { abs($0.minX - target.minX) < 20 && abs($0.maxY - target.maxY) < 20 }) else { break }
            let delta = CGFloat(step) * 32
            let offset = CGPoint(x: point.x + (point.x > work.midX ? -delta : delta),
                                 y: point.y + (point.y > work.midY ? -delta : delta))
            target = shelfFrame(near: offset, size: contentSize, in: work)
        }
        setFrame(target, display: true)
        orderFrontRegardless()
    }

    func fitContents() {
        guard shelf.dock == nil, let work = (screen ?? NSScreen.main)?.visibleFrame else { return }
        stopMotion()
        setFrame(targetFrame(in: work), display: true)
        invalidateShadow()
    }

    private func targetFrame(in work: CGRect) -> CGRect {
        // Expanding at a screen edge shifts the center. Return to the original stack.
        let anchor = shelf.expanded ? frame : stackFrame ?? frame
        return ShelfLayout.resized(anchor, to: contentSize, in: work)
    }

    private func toggleGrid() {
        guard !shelf.files.isEmpty, shelf.dock == nil,
              let work = (screen ?? NSScreen.main)?.visibleFrame else { return }
        let initial = shelf.progress ?? (shelf.expanded ? 1 : 0)
        if !shelf.expanded && motion == nil { stackFrame = frame }
        shelf.expanded.toggle()
        guard preferences.shouldAnimate, let view = contentView else { fitContents(); return }
        let target = targetFrame(in: work)
        motion = ShelfMotion(from: frame, to: target, start: CACurrentMediaTime(),
                             initialProgress: initial, expanding: shelf.expanded)
        shelf.progress = initial
        if link == nil {
            let displayLink = view.displayLink(target: self, selector: #selector(step(_:)))
            displayLink.add(to: .main, forMode: .common)
            link = displayLink
        }
    }

    @objc private func step(_ sender: CADisplayLink) {
        guard let motion else { return }
        let sample = motion.sample(at: sender.targetTimestamp)
        shelf.progress = sample.progress
        setFrame(sample.frame, display: true)
        if sample.finished { stopMotion() }
    }

    func stopMotion() {
        link?.invalidate()
        link = nil
        motion = nil
        if shelf.progress != nil { shelf.progress = nil }
        invalidateShadow()
    }

    func dock(_ edge: DockEdge, at tab: CGRect) {
        stopMotion()
        stackFrame = nil
        if shelf.dock == nil { previousFrame = frame }
        shelf.dock = edge
        setFrame(tab, display: true)
        invalidateShadow()
    }

    func restore() {
        guard let edge = shelf.dock, let work = (screen ?? NSScreen.main)?.visibleFrame else { return }
        var target = previousFrame ?? frame
        target.origin.y = frame.midY - target.height / 2
        target.origin.x = edge == .left ? work.minX + 16 : work.maxX - target.width - 16
        shelf.dock = nil
        previousFrame = nil
        setFrame(ShelfLayout.resized(target, to: contentSize, in: work), display: true)
        invalidateShadow()
        orderFrontRegardless()
    }

    func finishMoving() {
        stackFrame = nil
        guard let work = (screen ?? NSScreen.main)?.visibleFrame else { return }
        if preferences.docking, let edge = DockEdge.near(frame, in: work) {
            perform(.dock(edge))
        } else {
            fitContents()
        }
    }

    override func sendEvent(_ event: NSEvent) {
        if event.type == .leftMouseDown {
            perform(.activate)
            makeKey()
        }
        if event.type == .keyDown, !shelf.hovering {
            switch event.keyCode {
            case 53:
                if shelf.dock != nil { restore() }
                else if !shelf.selection.isEmpty { shelf.clearSelection() }
                else if shelf.expanded { toggleGrid() }
                else { perform(.hide) }
                return
            case 51, 117:
                if shelf.dock == nil, shelf.expanded, !shelf.selection.isEmpty { shelf.remove(shelf.selection) }
                return
            case 0 where event.modifierFlags.contains(.command) && shelf.expanded && shelf.dock == nil:
                shelf.selectAll()
                return
            case 13 where event.modifierFlags.contains(.command):
                perform(.hide)
                return
            case 45 where event.modifierFlags.contains(.command):
                perform(.newShelf)
                return
            case 43 where event.modifierFlags.contains(.command):
                perform(.settings)
                return
            default: break
            }
        }
        super.sendEvent(event)
    }

    override func cancelOperation(_ sender: Any?) { perform(.hide) }
}
