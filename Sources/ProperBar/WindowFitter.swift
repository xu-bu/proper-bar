import AppKit
import ProperBarCore

// macOS has no public API to reserve screen space: zoom, Fill and edge tiling size windows to the screen's
// visibleFrame, which only knows about the menu bar and the Dock. We shrink those windows back off the bar.
final class WindowFitter {
    struct Area {
        let visible: CGRect
        let bar: CGRect
    }

    static let shared = WindowFitter()

    var areas: () -> [Area] = { [] }
    private struct Attempt {
        let target: CGRect
        var count: Int
        var at: Date
    }

    private var attempts: [CGWindowID: Attempt] = [:]

    func fit(_ apps: [AppItem]) {
        let prefs = Prefs.shared
        guard prefs.keepWindowsClear, !prefs.autoHide else { return }
        let areas = areas()
        let edge = prefs.position
        var live = Set<CGWindowID>()
        for window in apps.flatMap(\.windows) where !window.isMinimized {
            live.insert(window.id)
            let target = areas.lazy
                .compactMap { fittedFrame(window.frame, visible: $0.visible, bar: $0.bar, edge: edge) }
                .first
            guard let target else {
                attempts[window.id] = nil
                continue
            }
            // A resize sent while Zoom or Fill still animates is overridden by the animation's end, which leaves the same
            // target: retry a few times, a second apart. An app that refuses the size is then left alone.
            let now = Date()
            if var attempt = attempts[window.id], attempt.target == target {
                guard attempt.count < 3, now.timeIntervalSince(attempt.at) > 1 else { continue }
                attempt.count += 1
                attempt.at = now
                attempts[window.id] = attempt
            } else {
                attempts[window.id] = Attempt(target: target, count: 1, at: now)
            }
            AppState.shared.tracker.setFrame(window.id, target)
        }
        attempts = attempts.filter { live.contains($0.key) }
    }
}
