import SwiftUI

extension ShelfColor {
    var swatch: Color {
        switch self {
        case .neutral: .gray
        case .blue: .blue
        case .purple: .purple
        case .pink: .pink
        case .orange: .orange
        case .green: .green
        case .teal: .teal
        }
    }

    var accent: Color { self == .neutral ? .accentColor : swatch }
}

enum ShakeSensitivity: String, CaseIterable {
    case off = "Off", low = "Low", normal = "Normal", high = "High"

    var travel: CGFloat? {
        switch self {
        case .off: nil
        case .low: 52
        case .normal: 32
        case .high: 20
        }
    }
}

@MainActor
final class Preferences: ObservableObject {
    private let defaults: UserDefaults
    @Published var docking: Bool { didSet { defaults.set(docking, forKey: "docking") } }
    @Published var animations: Bool { didSet { defaults.set(animations, forKey: "animations") } }
    @Published var openOnLaunch: Bool { didSet { defaults.set(openOnLaunch, forKey: "openOnLaunch") } }
    @Published var newShelfColor: ShelfColor { didSet { defaults.set(newShelfColor.rawValue, forKey: "newShelfColor") } }
    @Published var shake: ShakeSensitivity { didSet { defaults.set(shake.rawValue, forKey: "shake") } }
    @Published var shortcut: Shortcut?
    @Published var shortcutError = false

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: ["docking": true, "animations": true, "openOnLaunch": true])
        docking = defaults.bool(forKey: "docking")
        animations = defaults.bool(forKey: "animations")
        openOnLaunch = defaults.bool(forKey: "openOnLaunch")
        newShelfColor = ShelfColor(rawValue: defaults.string(forKey: "newShelfColor") ?? "") ?? .neutral
        shake = ShakeSensitivity(rawValue: defaults.string(forKey: "shake") ?? "") ?? .normal
    }

    var shouldAnimate: Bool {
        animations && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
    }
}

struct PreferencesView: View {
    @ObservedObject var preferences: Preferences
    let chooseShortcut: (Shortcut) -> Void

    var body: some View {
        Form {
            Section("Shelves") {
                LabeledContent("New shelf color") {
                    HStack(spacing: 4) {
                        ForEach(ShelfColor.allCases, id: \.self) { color in
                            let selected = preferences.newShelfColor == color
                            Button { preferences.newShelfColor = color } label: {
                                Circle().fill(color.swatch).frame(width: 19, height: 19)
                                    .overlay {
                                        if selected {
                                            Image(systemName: "checkmark").font(.system(size: 10, weight: .bold))
                                                .foregroundStyle(.white).shadow(radius: 1)
                                        }
                                    }
                                    .frame(width: 25, height: 25).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(color.rawValue.capitalized)
                            .accessibilityAddTraits(selected ? .isSelected : [])
                            .help(color.rawValue.capitalized)
                        }
                    }
                }
                Toggle("Show a shelf on launch", isOn: $preferences.openOnLaunch)
                Toggle("Dock at the left and right edges", isOn: $preferences.docking)
                Toggle("Animate expanding and collapsing", isOn: $preferences.animations)
                Text("Reduce Motion in macOS always takes priority.")
                    .font(.caption).foregroundStyle(.secondary)
            }
            Section("Reveal a shelf") {
                Picker("Shortcut", selection: Binding(get: { preferences.shortcut }, set: {
                    if let shortcut = $0 { chooseShortcut(shortcut) }
                })) {
                    if preferences.shortcut == nil { Text("Unavailable").tag(nil as Shortcut?) }
                    ForEach(Shortcut.allCases, id: \.self) { shortcut in
                        Text("⌃⌥" + shortcut.rawValue).tag(Optional(shortcut))
                    }
                }
                if preferences.shortcutError {
                    Text("That shortcut is in use. Choose another.").foregroundStyle(.red)
                }
                Picker("Shake sensitivity", selection: $preferences.shake) {
                    ForEach(ShakeSensitivity.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
            }
        }
        .formStyle(.grouped)
        .frame(width: 420, height: 406)
    }
}
