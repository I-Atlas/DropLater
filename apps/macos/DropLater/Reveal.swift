import AppKit
import Carbon.HIToolbox

struct Shake {
    private var start: TimeInterval?
    private var extreme: CGFloat = 0
    private var direction = 0
    private var reversals = 0
    private var fired = false

    mutating func sample(x: CGFloat, time: TimeInterval, distance: CGFloat = 32) -> Bool {
        guard !fired else { return false }
        guard let start, time - start <= 0.75 else {
            self.start = time
            extreme = x
            direction = 0
            reversals = 0
            return false
        }
        let delta = x - extreme
        if delta * CGFloat(direction) > 0 {
            extreme = x
        } else if abs(delta) >= distance {
            if direction != 0 { reversals += 1 }
            direction = delta > 0 ? 1 : -1
            extreme = x
        }
        fired = reversals >= 2
        return fired
    }
}

func shelfFrame(near point: CGPoint, size: CGSize, in work: CGRect) -> CGRect {
    let width = min(size.width, work.width)
    let height = min(size.height, work.height)
    let x = point.x + 14 + width <= work.maxX ? point.x + 14 : point.x - 14 - width
    return CGRect(x: max(work.minX, min(x, work.maxX - width)),
                  y: max(work.minY, min(point.y - height / 2, work.maxY - height)),
                  width: width, height: height)
}

enum ShelfLayout {
    static let compact = CGSize(width: 202, height: 190)
    static let tile = CGSize(width: 110, height: 105)
    static let gap: CGFloat = 5

    static func columns(for count: Int) -> Int { max(1, min(3, count)) }

    static func visibleTiles(count: Int, offset: CGFloat) -> Range<Int> {
        let columns = columns(for: count)
        let stride = tile.height + gap
        let top = max(0, offset)
        let viewport = size(expanded: true, count: count).height - 37 - 38 - 20
        let first = Int(top / stride) * columns
        let end = Int(ceil((top + viewport) / stride)) * columns
        return min(first, count)..<min(end, count)
    }

    static func size(expanded: Bool, count: Int) -> CGSize {
        guard expanded, count > 0 else { return compact }
        // One or two full rows. Let a third row peek through when scrolling is available.
        return CGSize(width: 360, height: count <= 3 ? 218 : count <= 6 ? 328 : 354)
    }

    // Grow around the stack and clamp to the current display's work area.
    static func resized(_ frame: CGRect, to size: CGSize, in work: CGRect) -> CGRect {
        let width = min(size.width, work.width)
        let height = min(size.height, work.height)
        return CGRect(x: max(work.minX, min(frame.midX - width / 2, work.maxX - width)),
                      y: max(work.minY, min(frame.midY - height / 2, work.maxY - height)),
                      width: width, height: height)
    }
}

enum Shortcut: String, CaseIterable {
    case s = "S", d = "D", l = "L"
    var key: Int {
        switch self {
        case .s: kVK_ANSI_S
        case .d: kVK_ANSI_D
        case .l: kVK_ANSI_L
        }
    }
}

@MainActor
final class Reveal {
    private var monitor: Any?
    private var handler: EventHandlerRef?
    private var hotKey: EventHotKeyRef?
    private var shake = Shake()
    private let show: () -> Void
    private(set) var shortcut: Shortcut?

    init(show: @escaping () -> Void) {
        self.show = show
    }

    func monitorShake(_ sensitivity: ShakeSensitivity) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        shake = Shake()
        guard let distance = sensitivity.travel else { return }
        // Only observe horizontal position and time during another app's left drag.
        monitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDragged, .leftMouseUp]) {
            [weak self] event in
            guard let self else { return }
            if event.type == .leftMouseUp {
                shake = Shake()
            } else if shake.sample(x: NSEvent.mouseLocation.x, time: event.timestamp, distance: distance) {
                show()
            }
        }
    }

    func start() {
        // Carbon delivers the registered hot key on the application's main event loop.
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                                 eventKind: UInt32(kEventHotKeyPressed))
        let status = InstallEventHandler(GetApplicationEventTarget(), { _, _, context in
            guard let context else { return OSStatus(eventNotHandledErr) }
            MainActor.assumeIsolated {
                Unmanaged<Reveal>.fromOpaque(context).takeUnretainedValue().show()
            }
            return noErr
        }, 1, &spec, Unmanaged.passUnretained(self).toOpaque(), &handler)
        guard status == noErr else { return }
        choose(Shortcut(rawValue: UserDefaults.standard.string(forKey: "shortcut") ?? "") ?? .s)
    }

    @discardableResult
    func choose(_ choice: Shortcut) -> Bool {
        if choice == shortcut { return true }
        guard handler != nil else { return false }
        let id = EventHotKeyID(signature: 0x444C5452, id: UInt32(choice.key))
        var next: EventHotKeyRef?
        guard RegisterEventHotKey(UInt32(choice.key), UInt32(controlKey | optionKey),
                                  id, GetApplicationEventTarget(), 0, &next) == noErr else { return false }
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = next
        shortcut = choice
        UserDefaults.standard.set(choice.rawValue, forKey: "shortcut")
        return true
    }

    func stop() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        if let hotKey { UnregisterEventHotKey(hotKey) }
        if let handler { RemoveEventHandler(handler) }
    }
}
