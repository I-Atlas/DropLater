import AppKit
import XCTest

final class ShelfTests: XCTestCase {
    private var fixtures: URL {
        URL(fileURLWithPath: #filePath).deletingLastPathComponent()
            .appendingPathComponent("../../../specs/fixtures", isDirectory: true).standardizedFileURL
    }

    @MainActor
    func testSharedCases() throws {
        let table = try String(contentsOf: fixtures.appendingPathComponent("cases.tsv"), encoding: .utf8)
        let rows = table.split(whereSeparator: \.isNewline).dropFirst()
        XCTAssertGreaterThanOrEqual(rows.count, 6)
        for row in rows {
            let fields = row.components(separatedBy: "\t")
            guard fields.count == 8 else { return XCTFail(String(row)) }
            let name = fields[0]
            func urls(_ column: Int) -> [URL] {
                fields[column] == "-" ? [] : fields[column].components(separatedBy: ",").map {
                    fixtures.appendingPathComponent($0, isDirectory: false)
                }
            }
            let shelf = Shelf()
            shelf.append(urls(1))
            for file in urls(2) { shelf.toggle(file) }
            let payload = shelf.snapshot()
            if fields[3] == "block-share" {
                XCTAssertNil(payload, name)
                XCTAssertTrue(shelf.notice?.contains("missing.txt") == true, name)
            } else {
                XCTAssertTrue(["cancel-drag", "cancel-share", "fail-share"].contains(fields[3]))
                XCTAssertNotNil(payload, name)
            }
            shelf.append(urls(4))
            if fields[5] != "-" {
                shelf.clearSelection()
                for file in urls(5) { shelf.toggle(file) }
            }
            // Discard the transfer as a cancelled or failed receiver would.
            XCTAssertEqual(payload ?? [], urls(6), name)
            XCTAssertEqual(shelf.files, urls(7), name)
            XCTAssertEqual(shelf.selection, Set(urls(fields[5] == "-" ? 2 : 5)), name)
        }
    }

    @MainActor
    func testDistinctContentsAndPaths() throws {
        let shelf = Shelf()
        let north = fixtures.appendingPathComponent("north/sample.txt")
        let south = fixtures.appendingPathComponent("south/sample.txt")
        shelf.append([north, south, fixtures.appendingPathComponent("south/../north/sample.txt")])
        XCTAssertEqual(shelf.count, 2)
        XCTAssertNotEqual(try Data(contentsOf: north), try Data(contentsOf: south))
        shelf.toggle(south)
        XCTAssertEqual(shelf.snapshot(), [south])
        shelf.toggle(south)
        XCTAssertEqual(shelf.snapshot(), [north, south])
    }

    @MainActor
    func testEmptyAndNonFileInput() {
        let shelf = Shelf()
        shelf.append([URL(string: "https://example.invalid")!])
        XCTAssertNil(shelf.snapshot())
        XCTAssertEqual(shelf.count, 0)
    }

    @MainActor
    func testNativePayloads() throws {
        let shelf = Shelf()
        let files = ["notes.txt", "north/sample.txt"].map { fixtures.appendingPathComponent($0) }
        shelf.append(files)
        let snapshot = try XCTUnwrap(shelf.snapshot())
        let providers = try XCTUnwrap(ShareButton.providers(for: snapshot))
        let items = DragHandle.dragItems(snapshot, at: .zero)
        shelf.toggle(files[1])
        XCTAssertEqual(items.compactMap { $0.item as? URL }, files)
        XCTAssertEqual(providers.count, 2)
        for provider in providers {
            XCTAssertTrue(provider.hasItemConformingToTypeIdentifier("public.file-url"))
        }
        let selected = try XCTUnwrap(shelf.snapshot())
        XCTAssertEqual(ShareButton.providers(for: selected)?.count, 1)
        XCTAssertEqual(DragHandle.dragItems(selected, at: .zero).first?.item as? URL, files[1])
    }

    @MainActor
    func testGridSelectionAndDragScope() {
        let shelf = Shelf()
        let files = ["notes.txt", "north/sample.txt", "late.txt", "south/sample.txt"].map {
            fixtures.appendingPathComponent($0)
        }
        shelf.append(files)
        XCTAssertEqual(shelf.snapshot(dragging: files[1]), [files[1]])
        shelf.select(files[3], extending: false, range: false)
        shelf.select(files[1], extending: true, range: false)
        XCTAssertEqual(shelf.snapshot(dragging: files[3]), [files[1], files[3]])
        XCTAssertEqual(shelf.snapshot(dragging: files[0]), [files[0]])
        XCTAssertEqual(shelf.snapshot(), [files[1], files[3]])
        shelf.select(files[3], extending: false, range: true)
        XCTAssertEqual(shelf.snapshot(), Array(files[1...3]))
        shelf.select(files[2], extending: false, range: false)
        XCTAssertEqual(shelf.snapshot(), [files[2]])
        shelf.clearSelection()
        XCTAssertEqual(shelf.snapshot(), files)
    }

    @MainActor
    func testRemovingReferencesPreservesFilesAndCollapsesEmptyGrid() throws {
        let shelf = Shelf()
        let file = fixtures.appendingPathComponent("notes.txt")
        let contents = try Data(contentsOf: file)
        shelf.append([file, fixtures.appendingPathComponent("late.txt")])
        shelf.expanded = true
        shelf.selectAll()
        shelf.remove([file])
        XCTAssertTrue(shelf.expanded)
        XCTAssertEqual(shelf.selection, Set(shelf.files))
        XCTAssertNil(shelf.snapshot(dragging: file))
        shelf.remove(shelf.selection)
        XCTAssertFalse(shelf.expanded)
        XCTAssertTrue(shelf.files.isEmpty)
        XCTAssertTrue(shelf.selection.isEmpty)
        XCTAssertEqual(try Data(contentsOf: file), contents)
    }

    func testResizingAtDisplayEdges() {
        let grid = ShelfLayout.size(expanded: true, count: 5)
        XCTAssertEqual(ShelfLayout.size(expanded: true, count: 0), ShelfLayout.compact)
        XCTAssertEqual(ShelfLayout.size(expanded: false, count: 8), ShelfLayout.compact)
        XCTAssertLessThan(ShelfLayout.size(expanded: true, count: 3).height, grid.height)
        XCTAssertGreaterThan(ShelfLayout.size(expanded: true, count: 7).height, grid.height)
        let work = CGRect(x: -1600, y: 180, width: 1400, height: 900)
        for x in [work.minX, work.midX, work.maxX] {
            for y in [work.minY, work.midY, work.maxY] {
                let frame = shelfFrame(near: CGPoint(x: x, y: y), size: ShelfLayout.compact, in: work)
                let expanded = ShelfLayout.resized(frame, to: grid, in: work)
                XCTAssertEqual(expanded.size, grid)
                XCTAssertTrue(work.contains(expanded))
                XCTAssertTrue(expanded.contains(frame))
            }
        }
    }

    @MainActor
    func testChooserDoesNotRetargetOrReopenUntilCompletion() {
        let picker = FileChooser()
        let first = Shelf(name: "Travel")
        let second = Shelf(name: "Work")
        let file = fixtures.appendingPathComponent("notes.txt")
        XCTAssertTrue(picker.begin(for: first))
        for _ in 0..<10 { XCTAssertFalse(picker.begin(for: first)) }
        XCTAssertFalse(picker.begin(for: second))
        XCTAssertTrue(picker.destination === first)
        picker.finish(with: [file])
        XCTAssertEqual(first.files, [file])
        XCTAssertTrue(second.files.isEmpty)
        XCTAssertTrue(picker.begin(for: second))
        picker.finish(with: nil)
        XCTAssertNil(picker.destination)
        XCTAssertTrue(picker.begin(for: first))
        picker.finish(with: nil)
        XCTAssertEqual(first.files, [file])
    }

    @MainActor
    func testShelvesHaveIndependentState() throws {
        let first = Shelf(name: "Travel")
        let second = Shelf(name: "Work")
        let files = ["notes.txt", "late.txt"].map { fixtures.appendingPathComponent($0) }
        first.append(files)
        first.toggle(files[0])
        first.pinned = true
        first.dock = .right
        let transfer = try XCTUnwrap(first.snapshot())
        second.append(transfer)
        second.selectAll()
        first.remove([files[0]])
        XCTAssertEqual(second.snapshot(), [files[0]])
        XCTAssertEqual(first.snapshot(), [files[1]])
        XCTAssertTrue(first.selection.isEmpty)
        XCTAssertFalse(second.pinned)
        XCTAssertNil(second.dock)
        XCTAssertTrue(second.menuTitle.contains("Work"))
    }

    func testDockingClampsAndSeparatesTabsAcrossDisplays() throws {
        let work = CGRect(x: -1500, y: -300, width: 1200, height: 900)
        let first = try XCTUnwrap(DockEdge.left.tab(near: work.minY, in: work, avoiding: []))
        let second = try XCTUnwrap(DockEdge.left.tab(near: work.minY, in: work, avoiding: [first]))
        let right = try XCTUnwrap(DockEdge.right.tab(near: work.maxY, in: work, avoiding: [first, second]))
        XCTAssertTrue([first, second, right].allSatisfy(work.contains))
        XCTAssertFalse(first.intersects(second))
        XCTAssertEqual(first.minX, work.minX)
        XCTAssertEqual(right.maxX, work.maxX)
        XCTAssertEqual(DockEdge.near(right, in: work), .right)
        XCTAssertEqual(DockEdge.near(first, in: work), .left)
        XCTAssertNil(DockEdge.near(first.offsetBy(dx: 120, dy: 0), in: work))
        XCTAssertNil(DockEdge.left.tab(near: 0, in: first, avoiding: [first]))
    }

    func testTransitionUsesOnlyVisibleRowsOfTheScrolledGrid() {
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 0, offset: 0), 0..<0)
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 2, offset: 0), 0..<2)
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 100, offset: 0), 0..<9)
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 100, offset: 200), 3..<15)
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 14, offset: 286), 6..<14)
        XCTAssertEqual(ShelfLayout.visibleTiles(count: 2, offset: 450), 2..<2)
    }

    func testMotionInterpolatesAndReversesFromCurrentFrame() {
        let small = CGRect(origin: CGPoint(x: -300, y: 80), size: ShelfLayout.compact)
        let work = CGRect(x: -1000, y: 0, width: 1000, height: 800)
        let large = ShelfLayout.resized(small, to: ShelfLayout.size(expanded: true, count: 6), in: work)
        let open = ShelfMotion(from: small, to: large, start: 5, initialProgress: 0, expanding: true)
        XCTAssertEqual(open.sample(at: 5).frame, small)
        var last: CGFloat = 0
        for tick in 0...40 {
            let state = open.sample(at: 5 + Double(tick) / 100)
            XCTAssertTrue(work.contains(state.frame))
            XCTAssertGreaterThanOrEqual(state.progress, last)
            last = state.progress
        }
        XCTAssertEqual(open.sample(at: 6).frame, large)
        let mid = open.sample(at: 5.13)
        XCTAssertFalse(mid.finished)
        let close = ShelfMotion(from: mid.frame, to: small, start: 5.13,
                                initialProgress: mid.progress, expanding: false)
        XCTAssertEqual(close.sample(at: 5.13).frame, mid.frame)
        XCTAssertEqual(close.sample(at: 5.13).progress, mid.progress)
        XCTAssertEqual(close.sample(at: 6).frame, small)
        XCTAssertEqual(close.sample(at: 6).progress, 0)
    }

    @MainActor
    func testShelfColorIsIndependentAndSurvivesViewChanges() {
        let first = Shelf(name: "Travel", color: .teal)
        let second = Shelf(name: "Work", color: .teal)
        first.color = .purple
        let file = fixtures.appendingPathComponent("notes.txt")
        first.append([file])
        first.expanded = true
        first.selectAll()
        first.dock = .left
        first.dock = nil
        XCTAssertEqual(first.color, .purple)
        XCTAssertEqual(second.color, .teal)
        first.color = .neutral
        XCTAssertEqual(first.snapshot(), [file])
        XCTAssertEqual(first.selection, [file])
    }

    @MainActor
    func testPreferencesRoundTrip() throws {
        let name = "DropLaterTests." + UUID().uuidString
        let defaults = try XCTUnwrap(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        let settings = Preferences(defaults: defaults)
        XCTAssertEqual(settings.newShelfColor, .neutral)
        settings.newShelfColor = .green
        XCTAssertTrue(settings.docking && settings.animations && settings.openOnLaunch)
        settings.animations = false
        settings.docking = false
        settings.openOnLaunch = false
        settings.shake = .off
        let restored = Preferences(defaults: defaults)
        XCTAssertEqual(restored.newShelfColor, .green)
        defaults.set("unknown", forKey: "newShelfColor")
        XCTAssertEqual(Preferences(defaults: defaults).newShelfColor, .neutral)
        XCTAssertFalse(restored.docking || restored.animations || restored.openOnLaunch)
        XCTAssertFalse(restored.shouldAnimate)
        XCTAssertNil(restored.shake.travel)
    }

    func testShakeRequiresFastAlternationAndFiresOnce() {
        func count(_ points: [CGFloat], interval: Double) -> Int {
            var shake = Shake()
            return points.enumerated().filter {
                shake.sample(x: $0.element, time: Double($0.offset) * interval)
            }.count
        }
        XCTAssertEqual(count([0, 40, 4, 45, 0, 50, 0, 50], interval: 0.1), 1)
        XCTAssertEqual(count([0, 45, 0, 45], interval: 0.4), 0)
        XCTAssertEqual(count([0, 4, 0, 4, 0], interval: 0.1), 0)
        XCTAssertEqual(count([0, 40, 80, 120, 160], interval: 0.1), 0)
    }

    func testPlacementWithinWorkArea() {
        let work = CGRect(x: -1600, y: -300, width: 1400, height: 900)
        for x in [work.minX, work.midX, work.maxX] {
            for y in [work.minY, work.midY, work.maxY] {
                let frame = shelfFrame(near: CGPoint(x: x, y: y), size: CGSize(width: 342, height: 280), in: work)
                XCTAssertTrue(work.contains(frame))
                XCTAssertFalse(frame.contains(CGPoint(x: x, y: y)))
            }
        }
    }
}
