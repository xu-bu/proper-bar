import AppKit
import ProperBarCore
import SwiftUI

enum BarMode: String, Codable, CaseIterable {
    case taskbar, dock
    var label: String { self == .taskbar ? "任务栏" : "程序坞" }
}

extension BarPosition {
    func stack(spacing: CGFloat) -> AnyLayout {
        isHorizontal ? AnyLayout(HStackLayout(spacing: spacing)) : AnyLayout(VStackLayout(spacing: spacing))
    }

    var label: String {
        switch self {
        case .bottom: "底部"
        case .top: "顶部"
        case .left: "左侧"
        case .right: "右侧"
        }
    }
}

enum ScreenMode: String, Codable, CaseIterable {
    case perScreen, mirror, single
    var label: String {
        switch self {
        case .perScreen: "每条任务栏只显示所在显示器的窗口"
        case .mirror: "每条任务栏都显示所有窗口"
        case .single: "仅一个显示器"
        }
    }
}

enum Theme: String, Codable, CaseIterable {
    case system, light, dark
    var appearance: NSAppearance? {
        switch self {
        case .system: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
    var label: String {
        switch self {
        case .system: "跟随系统"
        case .light: "浅色"
        case .dark: "深色"
        }
    }
}

enum IndicatorStyle: String, Codable, CaseIterable {
    case pill, line, dot, none
    var label: String {
        switch self {
        case .pill: "胶囊"
        case .line: "线条（KDE Plasma）"
        case .dot: "圆点"
        case .none: "无"
        }
    }
}

struct TileLook: Equatable {
    var indicator: IndicatorStyle
    var thickness: Double
    var length: Double
    var atEdge: Bool
    var radius: Double
    var hoverZoom: Bool
    var hoverHighlight: Bool
}

enum TileStyle: String, CaseIterable {
    case macOS, plasma, dots, custom

    var label: String {
        switch self {
        case .macOS: "macOS"
        case .plasma: "KDE Plasma"
        case .dots: "圆点（程序坞）"
        case .custom: "自定义"
        }
    }

    var look: TileLook? {
        switch self {
        case .macOS: TileLook(indicator: .pill, thickness: 3, length: 0.4, atEdge: true, radius: 7, hoverZoom: true, hoverHighlight: true)
        case .plasma: TileLook(indicator: .line, thickness: 3, length: 1, atEdge: true, radius: 3, hoverZoom: false, hoverHighlight: true)
        case .dots: TileLook(indicator: .dot, thickness: 4, length: 0.4, atEdge: true, radius: 7, hoverZoom: true, hoverHighlight: false)
        case .custom: nil
        }
    }
}

extension Grouping {
    var label: String {
        switch self {
        case .automatic: "自动"
        case .always: "始终"
        case .never: "从不"
        }
    }
}

enum GroupClick: String, Codable, CaseIterable {
    case windows, macOS, plasma
    var label: String {
        switch self {
        case .windows: "Windows：显示预览，再次点击可最小化当前窗口"
        case .macOS: "macOS：将应用切换到前台"
        case .plasma: "KDE Plasma：逐个切换窗口"
        }
    }
}

extension AppOrder {
    var label: String {
        switch self {
        case .manual: "手动（拖放）"
        case .launch: "启动顺序"
        case .alphabetical: "按名称排序"
        }
    }
}

final class Prefs: ObservableObject {
    static let shared = Prefs()

    @Published var mode = load("mode", BarMode.taskbar) { didSet { store("mode", mode) } }
    @Published var position = load("position", BarPosition.bottom) { didSet { store("position", position) } }
    @Published var barHeight = load("barHeight", legacyBarHeight()) { didSet { store("barHeight", barHeight) } }
    @Published var grouping = load("grouping", Grouping.automatic) { didSet { store("grouping", grouping) } }
    @Published var order = load("order", AppOrder.manual) { didSet { store("order", order) } }
    @Published var groupClick = load("groupClick", GroupClick.plasma) { didSet { store("groupClick", groupClick) } }
    @Published var iconSize = load("iconSize", 22.0) { didSet { store("iconSize", iconSize) } }
    @Published var tilePadding = load("tilePadding", 8.0) { didSet { store("tilePadding", tilePadding) } }
    @Published var tileSpacing = load("tileSpacing", 2.0) { didSet { store("tileSpacing", tileSpacing) } }
    @Published var launcherSymbol = load("launcherSymbol", "apple.logo") { didSet { store("launcherSymbol", launcherSymbol) } }
    @Published var launcherImagePath = load("launcherImagePath", "") { didSet { store("launcherImagePath", launcherImagePath) } }
    @Published var launcherFollowsIconSize = load("launcherFollowsIconSize", true) {
        didSet { store("launcherFollowsIconSize", launcherFollowsIconSize) }
    }
    @Published var maxTileWidth = load("maxTileWidth", 232.0) { didSet { store("maxTileWidth", maxTileWidth) } }
    @Published var indicatorStyle = load("indicatorStyle", IndicatorStyle.pill) { didSet { store("indicatorStyle", indicatorStyle) } }
    @Published var indicatorThickness = load("indicatorThickness", 3.0) { didSet { store("indicatorThickness", indicatorThickness) } }
    @Published var indicatorLength = load("indicatorLength", 0.4) { didSet { store("indicatorLength", indicatorLength) } }
    @Published var indicatorAtEdge = load("indicatorAtEdge", true) { didSet { store("indicatorAtEdge", indicatorAtEdge) } }
    @Published var tileRadius = load("tileRadius", 7.0) { didSet { store("tileRadius", tileRadius) } }
    @Published var hoverZoom = load("hoverZoom", true) { didSet { store("hoverZoom", hoverZoom) } }
    @Published var hoverHighlight = load("hoverHighlight", true) { didSet { store("hoverHighlight", hoverHighlight) } }
    @Published var autoHide = load("autoHide", false) { didSet { store("autoHide", autoHide) } }
    @Published var keepWindowsClear = load("keepWindowsClear", true) { didSet { store("keepWindowsClear", keepWindowsClear) } }
    @Published var screenMode = load("screenMode", ScreenMode.perScreen) { didSet { store("screenMode", screenMode) } }
    @Published var singleScreenName = load("singleScreenName", "") { didSet { store("singleScreenName", singleScreenName) } }
    // Which screens get a bar in the per-screen and mirror modes; the single mode names its screen instead.
    @Published var showOnPrimaryScreen = load("showOnPrimaryScreen", true) { didSet { store("showOnPrimaryScreen", showOnPrimaryScreen) } }
    @Published var showOnOtherScreens = load("showOnOtherScreens", false) { didSet { store("showOnOtherScreens", showOnOtherScreens) } }
    @Published var theme = load("theme", Theme.system) {
        didSet {
            store("theme", theme)
            NSApp.appearance = theme.appearance
        }
    }
    @Published var showPreviews = load("showPreviews", true) { didSet { store("showPreviews", showPreviews) } }
    @Published var showBadges = load("showBadges", true) { didSet { store("showBadges", showBadges) } }
    @Published var showFavorites = load("showFavorites", true) { didSet { store("showFavorites", showFavorites) } }
    @Published var showTray = load("showTray", true) { didSet { store("showTray", showTray) } }
    @Published var showClock = load("showClock", true) { didSet { store("showClock", showClock) } }
    @Published var showDesktopEdge = load("showDesktopEdge", true) { didSet { store("showDesktopEdge", showDesktopEdge) } }
    // Applied by AppDelegate.reconcileBars, which keeps the Dock while there is no bar.
    @Published var hideSystemDock = load("hideSystemDock", false) { didSet { store("hideSystemDock", hideSystemDock) } }
    @Published var pinned = load("pinned", [PinnedApp]()) { didSet { store("pinned", pinned) } }
    @Published var manualOrder = load("manualOrder", [String]()) { didSet { store("manualOrder", manualOrder) } }
    @Published var favorites = load("favorites", [String]()) { didSet { store("favorites", favorites) } }
    @Published var startFolders = load("startFolders", [String]()) { didSet { store("startFolders", startFolders) } }

    var tileStyle: TileStyle {
        get { TileStyle.allCases.first { $0.look == tileLook } ?? .custom }
        set {
            guard let look = newValue.look else { return }
            indicatorStyle = look.indicator
            indicatorThickness = look.thickness
            indicatorLength = look.length
            indicatorAtEdge = look.atEdge
            tileRadius = look.radius
            hoverZoom = look.hoverZoom
            hoverHighlight = look.hoverHighlight
        }
    }

    private var tileLook: TileLook {
        TileLook(indicator: indicatorStyle, thickness: indicatorThickness, length: indicatorLength, atEdge: indicatorAtEdge,
                 radius: tileRadius, hoverZoom: hoverZoom, hoverHighlight: hoverHighlight)
    }

    static let crossInset: CGFloat = 4
    static let minTaskbarTileWidth: CGFloat = 132
    static let minTileLength: CGFloat = 14

    var thickness: CGFloat { CGFloat(barHeight) }
    var isCompact: Bool { barHeight < 38 }
    var tileCross: CGFloat { thickness - 2 * Self.crossInset }
    var iconSide: CGFloat { min(CGFloat(iconSize), tileCross) }
    func squareSide(icon: CGFloat) -> CGFloat { min(tileCross, icon + CGFloat(tilePadding)) }
    var launcherIconSide: CGFloat { launcherFollowsIconSize ? iconSide : (tileCross * 0.65).rounded() }

    static let launcherSymbols: [(name: String, symbol: String)] = [
        ("苹果", "apple.logo"),
        ("网格", "square.grid.2x2.fill"),
        ("圆点", "circle.grid.3x3.fill"),
        ("Command 键", "command"),
        ("闪光", "sparkles"),
        ("主页", "house.fill"),
        ("堆叠", "square.stack.3d.up.fill"),
        ("纸飞机", "paperplane.fill"),
    ]

    var barThickness: CGFloat {
        if position.isHorizontal { return thickness }
        return mode == .taskbar ? 150 + thickness * 1.5 : thickness + 8
    }

    func togglePin(id: String, url: URL) {
        if let i = pinned.firstIndex(where: { $0.id == id }) {
            pinned.remove(at: i)
            return
        }
        pinned.append(PinnedApp(id: id, path: url.path))
        if !manualOrder.contains(id) { manualOrder.append(id) }
    }

    func pin(appAt url: URL) {
        guard let id = Bundle(url: url)?.bundleIdentifier, !pinned.contains(where: { $0.id == id }) else { return }
        togglePin(id: id, url: url)
    }
}

private func load<T: Codable>(_ key: String, _ fallback: T) -> T {
    guard let data = defaults.data(forKey: key),
          let value = try? JSONDecoder().decode(T.self, from: data) else { return fallback }
    return value
}

// The height used to be one of four presets saved under "size".
private func legacyBarHeight() -> Double {
    switch load("size", "medium") {
    case "small": 34
    case "large": 52
    case "xlarge": 64
    default: 42
    }
}

private func store<T: Codable>(_ key: String, _ value: T) {
    defaults.set(try? JSONEncoder().encode(value), forKey: key)
}

private let defaults = Demo.isOn ? UserDefaults(suiteName: Demo.suite)! : UserDefaults.standard
