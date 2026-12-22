import QuickLookThumbnailing
import SwiftUI

// Use the property wrapper on SDKs that also expose a State compiler macro.
private typealias ViewState<Value> = SwiftUI.State<Value>

struct ShelfView: View {
    @ObservedObject var shelf: Shelf
    @ObservedObject var preferences: Preferences
    let perform: (ShelfAction) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @Environment(\.colorScheme) private var scheme
    @ViewState private var shareHovered = false
    @ViewState private var previews = PreviewCache()
    @ViewState private var gridOffset: CGFloat = 0

    private let outline = RoundedRectangle(cornerRadius: 23, style: .continuous)
    private var empty: Bool { shelf.files.isEmpty }
    private var accent: Color { shelf.color.accent }
    private var summary: String {
        if !shelf.selection.isEmpty { return "\(shelf.count) selected" }
        return shelf.files.count == 1 ? "1 file" : "\(shelf.count) files"
    }

    var body: some View {
        Group {
            if let edge = shelf.dock {
                dockTab(edge)
            } else {
                VStack(spacing: 0) {
                    header
                    if empty {
                        emptyTarget
                    } else {
                        if shelf.expanded && shelf.progress == nil {
                            grid
                        } else {
                            stack
                        }
                        footer
                    }
                    if let notice = shelf.notice {
                        Text(notice)
                            .font(.caption.weight(.medium)).lineLimit(2).truncationMode(.middle)
                            .multilineTextAlignment(.center).foregroundStyle(.primary)
                            .padding(.horizontal, 12).padding(.bottom, 8)
                    }
                }
                .background(blankArea)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Color(nsColor: .windowBackgroundColor).opacity(reduceTransparency ? 1 : scheme == .dark ? 0.38 : 0.22)
            if shelf.color != .neutral {
                LinearGradient(colors: [accent.opacity(0.32), accent.opacity(0.14), accent.opacity(0.24)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            } else if !reduceTransparency {
                LinearGradient(colors: [.white.opacity(0.055), .clear, accent.opacity(0.075)],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        }
        .overlay {
            if shelf.hovering {
                ZStack {
                    Color(nsColor: .windowBackgroundColor).opacity(0.94)
                    accent.opacity(0.12)
                    VStack(spacing: 10) {
                        Image(systemName: "arrow.down.to.line.circle.fill").font(.system(size: 38)).foregroundStyle(.tint)
                        if shelf.dock == nil { Text("Release to add").font(.headline) }
                    }
                }
                .allowsHitTesting(false)
            }
        }
        .clipShape(outline)
        .overlay {
            outline.strokeBorder(shelf.hovering ? accent : .white.opacity(scheme == .dark ? 0.18 : 0.48),
                                 lineWidth: shelf.hovering ? 2.5 : 1)
                .allowsHitTesting(false)
        }
        .tint(accent)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: shelf.hovering)
        .animation(reduceMotion || !preferences.animations ? nil : .easeInOut(duration: 0.18), value: shelf.color)
        .onChange(of: shelf.files) { old, new in
            for file in Set(old).subtracting(new) { previews.images.removeObject(forKey: file as NSURL) }
        }
        .onChange(of: !shelf.expanded && shelf.progress == nil) { _, compact in
            if compact { gridOffset = 0 }
        }
    }

    private var blankArea: some View {
        Color.clear.contentShape(Rectangle()).onTapGesture { shelf.clearSelection() }
    }

    private var progress: CGFloat { shelf.progress ?? (shelf.expanded ? 1 : 0) }

    private var header: some View {
        HStack(spacing: 7) {
            circleButton("xmark", "Close shelf") { perform(.hide) }
            Capsule().fill(.primary.opacity(0.25)).frame(width: 32, height: 4)
                .frame(maxWidth: .infinity, minHeight: 28, maxHeight: 28)
                .overlay { MoveGrip().help("Move shelf") }
                .overlay(alignment: .leading) {
                    if progress > 0.6 {
                        Text(shelf.name).font(.headline).lineLimit(1).truncationMode(.tail)
                            .frame(maxWidth: 105, alignment: .leading)
                            .opacity((progress - 0.6) / 0.4)
                            .allowsHitTesting(false)
                    }
                }
            if empty {
                actions
            } else {
                Button { perform(.toggle) } label: {
                    Image(systemName: "chevron.down").font(.system(size: 12, weight: .bold))
                        .rotationEffect(.degrees(180 * progress))
                        .frame(width: 28, height: 28)
                }
                .buttonStyle(ShelfButtonStyle()).clipShape(Circle())
                .accessibilityLabel(shelf.expanded ? "Collapse shelf" : "Expand shelf")
                .help(shelf.expanded ? "Collapse shelf" : "Expand shelf")
            }
        }
        .padding(.horizontal, 10).padding(.top, 9)
    }

    private func dockTab(_ edge: DockEdge) -> some View {
        Button { perform(.restore) } label: {
            VStack(spacing: 5) {
                Image(systemName: shelf.pinned ? "pin.fill" : "square.stack.3d.up.fill")
                    .font(.system(size: 15)).foregroundStyle(.tint)
                Text("\(shelf.files.count)").font(.system(size: 12, weight: .semibold)).monospacedDigit()
                Image(systemName: edge == .left ? "chevron.right" : "chevron.left")
                    .font(.system(size: 10, weight: .bold)).foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Restore " + shelf.name)
        .help("Restore " + shelf.menuTitle)
    }

    private var actions: some View {
        Menu {
            Button("New Shelf") { perform(.newShelf) }
            Button("Add Files…") { perform(.choose) }
            Divider()
            Button(shelf.pinned ? "Unpin Shelf" : "Pin Shelf") { shelf.pinned.toggle() }
            Button("Rename Shelf…") { perform(.rename) }
            Picker("Shelf Color", selection: $shelf.color) {
                ForEach(ShelfColor.allCases, id: \.self) { color in
                    Label(color.rawValue.capitalized, systemImage: "circle.fill")
                        .foregroundStyle(color.swatch).tint(color.swatch).tag(color)
                }
            }
            .pickerStyle(.palette)
            if preferences.docking {
                Divider()
                Button("Dock Left") { perform(.dock(.left)) }
                Button("Dock Right") { perform(.dock(.right)) }
            }
            Divider()
            Button("Settings…") { perform(.settings) }
        } label: {
            Image(systemName: "ellipsis").font(.system(size: 13, weight: .bold))
                .frame(width: 28, height: 28)
        }
        .menuStyle(.button).menuIndicator(.hidden)
        .buttonStyle(ShelfButtonStyle()).clipShape(Circle())
        .accessibilityLabel("Shelf actions").help(shelf.name + " actions")
    }

    private var footer: some View {
        HStack(spacing: 6) {
            actions
            if progress > 0.6 {
                Label(shelf.selection.isEmpty ? "Drag all \(shelf.count)" : summary, systemImage: "square.stack.3d.up")
                    .font(.system(size: 12, weight: .medium)).lineLimit(1)
                    .padding(.horizontal, 10).frame(height: 27)
                    .background(.primary.opacity(0.075), in: Capsule())
                    .overlay { DragArea(shelf: shelf) }
                    .opacity((progress - 0.6) / 0.4)
                Spacer()
                if !shelf.selection.isEmpty {
                    circleButton("minus", "Remove selection from shelf") { shelf.remove(shelf.selection) }
                        .opacity((progress - 0.6) / 0.4)
                }
            } else {
                Spacer(minLength: 0)
                Button { perform(.toggle) } label: {
                    Text(shelf.count == 1 && shelf.selection.isEmpty ? shelf.files.first?.lastPathComponent ?? summary : summary)
                        .lineLimit(1).truncationMode(.middle)
                        .font(.system(size: 12, weight: .semibold))
                        .padding(.horizontal, 10).frame(height: 27)
                }
                .buttonStyle(ShelfButtonStyle()).clipShape(Capsule())
                .opacity(max(0, 1 - 2 * progress)).help("Show files")
                Spacer(minLength: 0)
            }
            ShareButton(shelf: shelf, count: shelf.count)
                .frame(width: 28, height: 28)
                .background(.primary.opacity(shareHovered ? 0.16 : 0.075), in: Circle())
                .onHover { shareHovered = $0 }
        }
        .padding(.horizontal, 10).padding(.bottom, 10).background(blankArea)
    }

    private func circleButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 12, weight: .semibold))
                .frame(width: 28, height: 28)
        }
        .buttonStyle(ShelfButtonStyle()).clipShape(Circle())
        .accessibilityLabel(label).help(label)
    }

    private var emptyTarget: some View {
        Button(action: { perform(.choose) }) {
            VStack(spacing: 11) {
                Image(systemName: "tray.and.arrow.down.fill")
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(scheme == .dark ? Color.white : accent, accent)
                    .font(.system(size: 40, weight: .medium))
                Text("Drop for later").font(.system(size: 13, weight: .semibold))
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .background {
                RoundedRectangle(cornerRadius: 15, style: .continuous)
                    .strokeBorder(.primary.opacity(0.22), style: StrokeStyle(lineWidth: 1.5, lineCap: .round, dash: [4, 5]))
            }
        }
        .buttonStyle(.plain)
        .help("Drop files or click to choose them in Finder")
        .padding(11)
    }

    private var stack: some View {
        MovingFiles(shelf: shelf, previews: previews, progress: progress, gridOffset: gridOffset)
            .allowsHitTesting(false)
            .background(blankArea)
            .overlay {
                if shelf.progress == nil {
                    DragArea(shelf: shelf).frame(width: shelf.count == 1 ? 88 : 132, height: 100)
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Show files")
            .accessibilityAddTraits(.isButton)
            .accessibilityAction { perform(.toggle) }
    }

    private var grid: some View {
        let columns = ShelfLayout.columns(for: shelf.files.count)
        let item = GridItem(.fixed(ShelfLayout.tile.width), spacing: ShelfLayout.gap)
        return ScrollView {
            LazyVGrid(columns: Array(repeating: item, count: columns), spacing: ShelfLayout.gap) {
                ForEach(shelf.files, id: \.self) { file in
                    FileTile(shelf: shelf, file: file, previews: previews)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 9).background(blankArea)
            .background {
                GeometryReader { area in
                    Color.clear.onChange(of: area.frame(in: .scrollView).minY, initial: true) { _, top in
                        gridOffset = max(0, -top)
                    }
                }
            }
        }
        .padding(.vertical, 10).background(blankArea)
    }
}

/// During a resize, interpolate only the visible rows and the three stack faces.
/// The window and the previews use the same display-link sample.
private struct MovingFiles: View {
    @ObservedObject var shelf: Shelf
    let previews: PreviewCache
    let progress: CGFloat
    let gridOffset: CGFloat

    var body: some View {
        let faces = Array(shelf.payload.suffix(3))
        let range = ShelfLayout.visibleTiles(count: shelf.files.count, offset: gridOffset)
        let visible = progress > 0 ? shelf.files[range] : shelf.files[0..<0]
        let files = visible.filter { !faces.contains($0) } + faces
        let columns = ShelfLayout.columns(for: shelf.files.count)
        let tile = ShelfLayout.tile
        return GeometryReader { area in
            ForEach(files, id: \.self) { file in
                let face = faces.firstIndex(of: file)
                let depth = faces.count - 1 - (face ?? 0)
                let index = visible.firstIndex(of: file)
                let x = CGFloat(depth == 0 ? 0 : depth == 1 ? -17 : 17) + (faces.count == 2 ? 10 : 0)
                let y = CGFloat(depth == 0 ? 3 : -3)
                let column = CGFloat((index ?? depth) % columns) - CGFloat(columns - 1) / 2
                let row = CGFloat((index ?? range.lowerBound) / columns)
                let start = 1 - progress
                let angle = CGFloat(face == nil || depth == 0 ? 0 : depth == 1 ? -13 : 13)
                FileFace(file: file, previews: previews, selected: shelf.selection.contains(file),
                         progress: progress, angle: angle * start)
                    .frame(width: tile.width)
                    .opacity(face == nil ? progress * progress : index == nil ? start * start : 1)
                    .position(x: area.size.width / 2 + x * start + column * (tile.width + ShelfLayout.gap) * progress,
                              y: (area.size.height / 2 + y + 17) * start +
                                 (tile.height / 2 + row * (tile.height + ShelfLayout.gap) - gridOffset) * progress)
            }
        }
        .clipped()
        .padding(.vertical, 10 * progress)
    }
}

private struct ShelfButtonStyle: ButtonStyle {
    @ViewState private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(.primary.opacity(configuration.isPressed ? 0.23 : hovered ? 0.15 : 0.075))
            .contentShape(Rectangle())
            .onHover { hovered = $0 }
    }
}

private struct FileTile: View {
    @ObservedObject var shelf: Shelf
    let file: URL
    let previews: PreviewCache
    @ViewState private var hovered = false
    private var selected: Bool { shelf.selection.contains(file) }

    var body: some View {
        FileFace(file: file, previews: previews, selected: selected, hovered: hovered)
            .overlay { DragArea(shelf: shelf, file: file) }
            .onHover { hovered = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(file.lastPathComponent + ", " + file.deletingLastPathComponent().lastPathComponent)
            .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            .accessibilityAction { shelf.toggle(file) }
    }
}

/// Keep typography and selection geometry identical during the handoff to the scroll view.
private struct FileFace: View {
    let file: URL
    let previews: PreviewCache
    let selected: Bool
    var hovered = false
    var progress: CGFloat = 1
    var angle: CGFloat = 0

    var body: some View {
        // Wait until adjacent rows have separated before revealing their captions.
        let detail = max(0, (progress - 0.85) / 0.15)
        VStack(spacing: 3) {
            FilePreview(file: file, previews: previews)
                .scaleEffect(1 + (1 - progress) * 20 / 58)
                .rotationEffect(.degrees(angle))
            Text(file.lastPathComponent).font(.system(size: 12, weight: .medium))
                .opacity(detail)
            Text(file.deletingLastPathComponent().lastPathComponent)
                .font(.system(size: 10)).foregroundStyle(.secondary).opacity(detail)
        }
        .lineLimit(1).truncationMode(.middle)
        .padding(.horizontal, 5)
        .frame(maxWidth: .infinity).frame(height: ShelfLayout.tile.height)
        .background {
            if selected {
                RoundedRectangle(cornerRadius: 13).fill(.tint.opacity(0.28)).opacity(detail)
            } else if hovered {
                RoundedRectangle(cornerRadius: 13).fill(.primary.opacity(0.07)).opacity(detail)
            }
        }
        .overlay(alignment: .topTrailing) {
            if selected {
                Image(systemName: "checkmark.circle.fill").symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .tint).font(.system(size: 16)).padding(5)
                    .opacity(detail)
            }
        }
    }
}

@MainActor
private final class PreviewCache {
    let images = NSCache<NSURL, NSImage>()
    init() { images.countLimit = 24 }
}

private struct FilePreview: View {
    let file: URL
    let previews: PreviewCache
    @ViewState private var thumbnail: NSImage?
    @Environment(\.displayScale) private var scale

    var body: some View {
        Image(nsImage: thumbnail ?? previews.images.object(forKey: file as NSURL) ?? NSWorkspace.shared.icon(forFile: file.path))
            .resizable().scaledToFit()
            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
            .frame(width: 58, height: 58)
            .shadow(color: .black.opacity(0.2), radius: 3, y: 2)
            .task(id: file) {
                if let cached = previews.images.object(forKey: file as NSURL) {
                    thumbnail = cached
                    return
                }
                thumbnail = NSWorkspace.shared.icon(forFile: file.path)
                let request = QLThumbnailGenerator.Request(fileAt: file, size: CGSize(width: 78, height: 78),
                                                           scale: scale, representationTypes: .thumbnail)
                let preview = try? await QLThumbnailGenerator.shared.generateBestRepresentation(for: request)
                guard !Task.isCancelled, let preview else { return }
                thumbnail = preview.nsImage
                previews.images.setObject(preview.nsImage, forKey: file as NSURL)
            }
    }
}
