import AppKit

enum DockEdge: String, CaseIterable {
    case left, right

    static func near(_ frame: CGRect, in work: CGRect) -> DockEdge? {
        if frame.minX <= work.minX + 12 { return .left }
        if frame.maxX >= work.maxX - 12 { return .right }
        return nil
    }

    func tab(near y: CGFloat, in work: CGRect, avoiding others: [CGRect]) -> CGRect? {
        let size = CGSize(width: 44, height: 80)
        guard work.width >= size.width, work.height >= size.height else { return nil }
        let x = self == .left ? work.minX : work.maxX - size.width
        let preferred = min(max(work.minY, y - size.height / 2), work.maxY - size.height)
        let candidates = [preferred, work.minY, work.maxY - size.height] + others.flatMap {
            [$0.maxY + 6, $0.minY - size.height - 6]
        }
        return candidates.sorted { abs($0 - preferred) < abs($1 - preferred) }
            .map { CGRect(origin: CGPoint(x: x, y: $0), size: size) }
            .first { tab in work.contains(tab) && !others.contains { $0.intersects(tab.insetBy(dx: 0, dy: -5)) } }
    }
}

struct ShelfMotion {
    let from: CGRect
    let to: CGRect
    let start: TimeInterval
    let initialProgress: CGFloat
    let expanding: Bool

    var duration: TimeInterval { expanding ? 0.32 : 0.25 }

    func sample(at time: TimeInterval) -> (frame: CGRect, progress: CGFloat, finished: Bool) {
        let u = CGFloat(min(1, max(0, (time - start) / duration)))
        // A fast lift, then a soft landing with zero velocity at the endpoint.
        let t = 1 - (1 - u) * (1 - u) * (1 - u) * (1 + 2 * u)
        func mix(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * t }
        let frame = CGRect(x: mix(from.minX, to.minX), y: mix(from.minY, to.minY),
                           width: mix(from.width, to.width), height: mix(from.height, to.height))
        return (frame, mix(initialProgress, expanding ? 1 : 0), u >= 1)
    }
}
