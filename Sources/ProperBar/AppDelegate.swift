import AppKit
import Combine

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var bars: [BarController] = []
    private var barsKey = ""
    private var prefsObserver: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        if Demo.isIdle {
            Demo.startIdle()
            return
        }
        if Demo.isOn {
            UserDefaults.standard.removePersistentDomain(forName: Demo.suite)
            Demo.configure(Prefs.shared)
        }
        NSApp.appearance = Prefs.shared.theme.appearance
        MenuTracking.install()
        WindowFitter.shared.areas = { [weak self] in self?.bars.map(\.reservedArea) ?? [] }
        AppState.shared.start()
        reconcileBars()
        _ = SystemControls.shared
        prefsObserver = Prefs.shared.objectWillChange
            .debounce(for: .milliseconds(30), scheduler: RunLoop.main)
            .sink { [weak self] in self?.reconcileBars() }
        guard !Demo.isOn else {
            Demo.start()
            return
        }
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main) { [weak self] _ in
            self?.reconcileBars(force: true)
        }
        if !Permissions.accessibility {
            Permissions.requestAccessibility()
            SettingsWindow.show()
        }
    }

    // The app has no Dock icon or window of its own: opening it again (Spotlight, Finder, Launchpad) would show nothing.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !Demo.isOn { SettingsWindow.show() }
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        // Quitting with the Dock hidden would leave the user with no way to switch apps.
        DockHider.apply(false)
    }

    private func reconcileBars(force: Bool = false) {
        let prefs = Prefs.shared
        let screens: [NSScreen]
        // With a single display there is no bar at all, and the macOS Dock stays. The demo keeps its bar for screenshots.
        if NSScreen.screens.count < 2, !Demo.isOn {
            screens = []
        } else {
            switch prefs.screenMode {
            case .perScreen, .mirror:
                // NSScreen.screens starts with the primary screen (the one with the menu bar).
                let chosen = NSScreen.screens.enumerated()
                    .filter { $0.offset == 0 ? prefs.showOnPrimaryScreen : prefs.showOnOtherScreens }
                    .map(\.element)
                screens = chosen.isEmpty ? [NSScreen.screens[0]] : chosen
            case .single:
                screens = [NSScreen.screens.first { $0.localizedName == prefs.singleScreenName } ?? NSScreen.screens[0]]
            }
        }
        // Without a bar, a hidden Dock would leave no way to switch apps.
        if !Demo.isOn { DockHider.apply(prefs.hideSystemDock && !screens.isEmpty) }
        let key = prefs.screenMode.rawValue + screens.map { "\($0.displayID)" }.joined(separator: ",")
        guard force || key != barsKey else {
            bars.forEach { $0.layout() }
            return
        }
        bars.forEach { $0.close() }
        let barScreens = Set(screens.map(\.displayID))
        bars = screens.map {
            BarController(screen: $0, isPrimary: $0 == screens[0], barScreens: barScreens, showsAllWindows: prefs.screenMode != .perScreen)
        }
        barsKey = key
    }
}
