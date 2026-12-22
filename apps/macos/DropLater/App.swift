import AppKit
import Combine
import SwiftUI

@main
@MainActor
final class App: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private let preferences = Preferences()
    private let chooser = FileChooser()
    private var panels: [ShelfPanel] = []
    private var nextNumber = 1
    private var settingsWindow: NSWindow?
    private var observers: Set<AnyCancellable> = []
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private lazy var reveal = Reveal { [weak self] in self?.showShelf() }

    static func main() {
        let application = NSApplication.shared
        let delegate = App()
        application.setActivationPolicy(.accessory)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        status.button?.image = NSImage(systemSymbolName: "square.stack.3d.up", accessibilityDescription: "DropLater")
        status.button?.toolTip = "DropLater"
        let menu = NSMenu()
        menu.delegate = self
        status.menu = menu
        let main = NSMenu()
        let appMenu = NSMenu()
        appMenu.delegate = self
        main.addItem(withTitle: "DropLater", action: nil, keyEquivalent: "").submenu = appMenu
        NSApp.mainMenu = main

        reveal.start()
        preferences.shortcut = reveal.shortcut
        preferences.$shake.removeDuplicates().sink { [weak self] in self?.reveal.monitorShake($0) }
            .store(in: &observers)
        preferences.$docking.removeDuplicates().sink { [weak self] enabled in
            if !enabled { self?.panels.forEach { $0.restore() } }
        }.store(in: &observers)
        if preferences.openOnLaunch { createShelf(focus: false) }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showShelf()
        return false
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        func command(_ title: String, _ selector: Selector, _ key: String = "") {
            menu.addItem(withTitle: title, action: selector, keyEquivalent: key).target = self
        }
        command("New Shelf", #selector(newShelf), "n")
        command("Show Shelf", #selector(showShelf))
        for pinned in [true, false] {
            let group = panels.filter { $0.shelf.pinned == pinned }
            guard !group.isEmpty else { continue }
            menu.addItem(.separator())
            menu.addItem(.sectionHeader(title: pinned ? "Pinned Shelves" : "Recent Shelves"))
            for panel in group {
                let item = menu.addItem(withTitle: panel.shelf.menuTitle, action: #selector(reopen(_:)), keyEquivalent: "")
                item.target = self
                item.representedObject = panel
                let symbol = panel.shelf.dock.map { "sidebar." + $0.rawValue } ?? (pinned ? "pin.fill" : "square.stack.3d.up")
                item.image = NSImage(systemSymbolName: symbol, accessibilityDescription: nil)
            }
        }
        menu.addItem(.separator())
        command("Settings…", #selector(settings), ",")
        menu.addItem(withTitle: "Quit DropLater", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
    }

    @objc private func newShelf() { createShelf(focus: true) }

    private func createShelf(focus: Bool) {
        let shelf = Shelf(name: "Shelf \(nextNumber)", color: preferences.newShelfColor)
        nextNumber += 1
        let panel = ShelfPanel(shelf: shelf, preferences: preferences)
        panel.onAction = { [weak self, weak panel] action in
            guard let self, let panel else { return }
            switch action {
            case .activate: activate(panel)
            case .newShelf: newShelf()
            case .settings: settings()
            case .choose: chooser.choose(for: panel.shelf)
            case .rename: rename(panel)
            case .dock(let edge): dock(panel, edge: edge)
            case .hide:
                chooser.cancel(for: panel.shelf)
                panel.stopMotion()
                panel.orderOut(nil)
                if panel.shelf.files.isEmpty && !panel.shelf.pinned {
                    panels.removeAll { $0 === panel }
                }
            case .toggle, .restore: break // Handled by the panel.
            }
        }
        present(panel)
        if focus { panel.makeKey() }
    }

    private func activate(_ panel: ShelfPanel) {
        panels.removeAll { $0 === panel }
        panels.insert(panel, at: 0)
    }

    private func present(_ panel: ShelfPanel) {
        let point = NSEvent.mouseLocation
        guard let screen = NSScreen.screens.first(where: { $0.frame.contains(point) }) ?? NSScreen.main else { return }
        activate(panel)
        let frames = panels.filter { $0 !== panel && $0.isVisible }.map(\.frame)
        panel.show(near: point, on: screen, avoiding: frames)
    }

    @objc private func showShelf() {
        if let latest = panels.first { present(latest) }
        else { createShelf(focus: false) }
    }

    @objc private func reopen(_ sender: NSMenuItem) {
        guard let panel = sender.representedObject as? ShelfPanel else { return }
        activate(panel)
        if panel.shelf.dock != nil { panel.restore() }
        else if panel.isVisible { panel.orderFrontRegardless() }
        else { present(panel) }
        panel.makeKey()
    }

    private func dock(_ panel: ShelfPanel, edge: DockEdge) {
        guard preferences.docking, let screen = panel.screen ?? NSScreen.main else { panel.fitContents(); return }
        let occupied = panels.filter { $0 !== panel && $0.isVisible && $0.shelf.dock != nil }.map(\.frame)
        if let tab = edge.tab(near: panel.frame.midY, in: screen.visibleFrame, avoiding: occupied) {
            panel.dock(edge, at: tab)
        } else {
            panel.fitContents()
            panel.shelf.notice = "No room on this edge."
        }
    }

    func applicationDidChangeScreenParameters(_ notification: Notification) {
        for panel in panels where panel.isVisible {
            if let edge = panel.shelf.dock { dock(panel, edge: edge) }
            else { panel.fitContents() }
        }
    }

    private func rename(_ panel: ShelfPanel) {
        let alert = NSAlert()
        alert.messageText = "Rename shelf"
        alert.addButton(withTitle: "Rename")
        alert.addButton(withTitle: "Cancel")
        let name = NSTextField(string: panel.shelf.name)
        name.frame.size = CGSize(width: 240, height: 24)
        alert.accessoryView = name
        alert.window.initialFirstResponder = name
        alert.window.level = .floating
        NSApp.activate()
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let title = name.stringValue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !title.isEmpty {
            panel.shelf.name = String(title.prefix(48))
            panel.title = panel.shelf.name
        }
    }

    @objc private func settings() {
        if settingsWindow == nil {
            let view = PreferencesView(preferences: preferences) { [weak self] choice in
                guard let self else { return }
                preferences.shortcutError = !reveal.choose(choice)
                preferences.shortcut = reveal.shortcut
            }
            let window = NSWindow(contentViewController: NSHostingController(rootView: view))
            window.styleMask = [.titled, .closable]
            window.title = "DropLater Settings"
            window.level = .floating
            window.isReleasedWhenClosed = false
            window.center()
            settingsWindow = window
        }
        NSApp.activate()
        settingsWindow?.makeKeyAndOrderFront(nil)
    }

    func applicationWillTerminate(_ notification: Notification) {
        panels.forEach { $0.stopMotion() }
        reveal.stop()
    }
}
