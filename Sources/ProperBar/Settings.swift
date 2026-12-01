import AppKit
import ProperBarCore
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

enum Permissions {
    static var accessibility: Bool { AXIsProcessTrusted() }
    static var screenRecording: Bool { CGPreflightScreenCaptureAccess() }

    static func requestAccessibility() {
        let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    static func requestScreenRecording() { CGRequestScreenCaptureAccess() }

    static func openPane(_ anchor: String) {
        NSWorkspace.shared.open(URL(string: "x-apple.systempreferences:com.apple.preference.security?\(anchor)")!)
    }
}

enum DockHider {
    private static let dock = "com.apple.dock" as CFString
    private static let backupKey = "dockBackup"

    // The backup doubles as the "ProperBar has hidden the Dock" flag, so repeated calls are no-ops.
    static func apply(_ hide: Bool) {
        let backup = UserDefaults.standard.dictionary(forKey: backupKey)
        if hide, backup == nil {
            var saved: [String: Any] = ["autohide": value("autohide") as? Bool ?? false]
            if let delay = value("autohide-delay") { saved["delay"] = delay }
            UserDefaults.standard.set(saved, forKey: backupKey)
            set("autohide", true)
            set("autohide-delay", 1000.0)
            restartDock()
        } else if !hide, let backup {
            set("autohide", backup["autohide"] ?? false)
            set("autohide-delay", backup["delay"])
            UserDefaults.standard.removeObject(forKey: backupKey)
            restartDock()
        }
    }

    private static func value(_ key: String) -> Any? {
        CFPreferencesCopyAppValue(key as CFString, dock)
    }

    private static func set(_ key: String, _ value: Any?) {
        CFPreferencesSetAppValue(key as CFString, value.map { $0 as AnyObject }, dock)
        CFPreferencesAppSynchronize(dock)
    }

    private static func restartDock() {
        // launchd respawns the Dock, which then reloads its preferences.
        for app in NSRunningApplication.runningApplications(withBundleIdentifier: "com.apple.dock") {
            if !app.terminate() { app.forceTerminate() }
        }
    }
}

enum SettingsWindow {
    private static var window: NSWindow?

    static func show() {
        PanelPresenter.shared.dismiss(restoreFocus: false)
        if window == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView()))
            window.title = "ProperBar 设置"
            window.styleMask = [.titled, .closable]
            window.isReleasedWhenClosed = false
            window.center()
            self.window = window
        }
        NSApp.activate()
        window?.makeKeyAndOrderFront(nil)
    }
}

struct SettingsView: View {
    @ObservedObject private var prefs = Prefs.shared
    @State private var accessibility = Permissions.accessibility
    @State private var screenRecording = Permissions.screenRecording
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Form {
            Section("权限") {
                permission("辅助功能", detail: "列出并控制窗口", granted: accessibility) {
                    Permissions.requestAccessibility()
                    Permissions.openPane("Privacy_Accessibility")
                }
                permission("屏幕录制", detail: "窗口预览", granted: screenRecording) {
                    Permissions.requestScreenRecording()
                    Permissions.openPane("Privacy_ScreenCapture")
                }
            }

            Section("任务栏") {
                picker("模式", $prefs.mode, BarMode.allCases, \.label)
                picker("位置", $prefs.position, BarPosition.allCases, \.label)
                slider("任务栏高度", $prefs.barHeight, 28...80)
                Toggle("自动隐藏", isOn: $prefs.autoHide)
            }

            Section("图块") {
                picker("样式", $prefs.tileStyle, TileStyle.allCases, \.label)
                slider("图标大小", $prefs.iconSize, 14...48)
                slider("图标边距", $prefs.tilePadding, 0...20)
                slider("图块间距", $prefs.tileSpacing, 0...16)
                if prefs.mode == .taskbar {
                    slider("图块最大宽度", $prefs.maxTileWidth, Double(Prefs.minTaskbarTileWidth)...360)
                }
                Toggle("悬停时高亮", isOn: $prefs.hoverHighlight)
                Toggle("悬停时放大图标", isOn: $prefs.hoverZoom)
                    .disabled(prefs.mode != .dock)
                DisclosureGroup("指示器和形状") {
                    picker("指示器", $prefs.indicatorStyle, IndicatorStyle.allCases, \.label)
                    if prefs.indicatorStyle != .none {
                        slider("粗细", $prefs.indicatorThickness, 1...8)
                        if prefs.indicatorStyle != .dot {
                            slider("长度", $prefs.indicatorLength, 0.1...1, unit: "%", scale: 100, step: 0.05)
                        }
                        Toggle("靠近屏幕边缘", isOn: $prefs.indicatorAtEdge)
                    }
                    slider("图块圆角", $prefs.tileRadius, 0...14)
                }
            }

            Section("启动器") {
                Picker("图标", selection: $prefs.launcherSymbol) {
                    ForEach(Prefs.launcherSymbols, id: \.symbol) { item in
                        Label(item.name, systemImage: item.symbol).tag(item.symbol)
                    }
                }
                .disabled(!prefs.launcherImagePath.isEmpty)
                LabeledContent("自定义图片") {
                    HStack {
                        if !prefs.launcherImagePath.isEmpty {
                            Text(URL(fileURLWithPath: prefs.launcherImagePath).lastPathComponent)
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Button("移除") { prefs.launcherImagePath = "" }
                        }
                        Button("选择…", action: chooseLauncherImage)
                    }
                }
                Toggle("跟随图标大小", isOn: $prefs.launcherFollowsIconSize)
            }

            Section("窗口") {
                picker("分组", $prefs.grouping, Grouping.allCases, \.label).disabled(prefs.mode == .dock)
                picker("点击分组的应用时", $prefs.groupClick, GroupClick.allCases, \.label)
                picker("应用顺序", $prefs.order, AppOrder.allCases, \.label)
                Toggle("最大化的窗口不被任务栏遮挡", isOn: $prefs.keepWindowsClear)
                    .disabled(prefs.autoHide)
                Toggle("悬停时显示预览", isOn: $prefs.showPreviews)
                Toggle("通知标记", isOn: $prefs.showBadges)
            }

            Section("显示器") {
                picker("显示方式", $prefs.screenMode, ScreenMode.allCases, \.label)
                if prefs.screenMode == .single {
                    picker("选择显示器", $prefs.singleScreenName, NSScreen.screens.map(\.localizedName), \.self)
                } else {
                    // At least one of the two stays on, so there is always a bar.
                    Toggle("在主显示器上显示任务栏", isOn: $prefs.showOnPrimaryScreen)
                        .disabled(prefs.showOnPrimaryScreen && !prefs.showOnOtherScreens)
                    Toggle("在其他显示器上显示任务栏", isOn: $prefs.showOnOtherScreens)
                        .disabled(prefs.showOnOtherScreens && !prefs.showOnPrimaryScreen)
                }
            }

            Section("项目") {
                Toggle("收藏（将文件和文件夹拖到启动器上）", isOn: $prefs.showFavorites)
                Toggle("系统图标", isOn: $prefs.showTray)
                Toggle("日期和时间", isOn: $prefs.showClock)
                Toggle("在任务栏末端显示“显示桌面”角落", isOn: $prefs.showDesktopEdge)
            }

            Section("外观") {
                picker("主题", $prefs.theme, Theme.allCases, \.label)
            }

            Section("系统") {
                Toggle("隐藏 macOS 程序坞", isOn: $prefs.hideSystemDock)
                Toggle("登录时打开 ProperBar", isOn: $launchAtLogin)
                    .onChange(of: launchAtLogin) { _, on in
                        _ = try? on ? SMAppService.mainApp.register() : SMAppService.mainApp.unregister()
                        launchAtLogin = SMAppService.mainApp.status == .enabled
                    }
            }

            Section {
                Text("按住 ⌃ 可显示每个应用的 CPU 和内存占用。将图块拖到另一个图块上可调整顺序，将文件拖到图块上可用该应用打开。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button("退出 ProperBar") { NSApp.terminate(nil) }
            }
        }
        .formStyle(.grouped)
        .frame(width: 480, height: 680)
        // Permissions are granted in System Settings, so coming back to ProperBar is when they can have changed.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            accessibility = Permissions.accessibility
            screenRecording = Permissions.screenRecording
        }
    }

    private func picker<T: Hashable>(_ title: String, _ selection: Binding<T>, _ cases: [T], _ label: KeyPath<T, String>) -> some View {
        Picker(title, selection: selection) {
            ForEach(cases, id: \.self) { Text($0[keyPath: label]).tag($0) }
        }
    }

    private func chooseLauncherImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = false
        guard panel.runModal() == .OK, let url = panel.url else { return }
        prefs.launcherImagePath = url.path
    }

    private func slider(_ title: String, _ value: Binding<Double>, _ range: ClosedRange<Double>,
                        unit: String = "pt", scale: Double = 1, step: Double = 1) -> some View {
        LabeledContent(title) {
            HStack {
                Slider(value: value, in: range, step: step).frame(width: 160).accessibilityLabel(title)
                Text("\(Int((value.wrappedValue * scale).rounded())) \(unit)")
                    .monospacedDigit().foregroundStyle(.secondary).frame(width: 44, alignment: .trailing)
            }
        }
    }

    private func permission(_ title: String, detail: String, granted: Bool, request: @escaping () -> Void) -> some View {
        HStack {
            Image(systemName: granted ? "checkmark.circle.fill" : "exclamationmark.circle.fill")
                .foregroundStyle(granted ? .green : .orange)
            VStack(alignment: .leading) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if !granted { Button("授权…", action: request) }
        }
    }
}
