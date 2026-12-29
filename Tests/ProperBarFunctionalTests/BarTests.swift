import ApplicationServices
import Testing

@Suite(.serialized, .enabled(if: appBinary != nil, "run scripts/functional-test.sh"))
struct BarTests {
    @Test func launcherOpensAndClosesFromTheStartButton() async throws {
        let app = try await DemoApp()
        let start = try #require(app.element("start-button"))

        start.perform(kAXPressAction)
        #expect(await eventually { app.hasSearchField })

        start.perform(kAXPressAction)
        #expect(await eventually { !app.hasSearchField })
    }

    @Test func settingsStayInFrontWhenClickedWithTheLauncherOpen() async throws {
        let app = try await DemoApp()
        let start = try #require(app.element("start-button"))
        start.perform(kAXPressAction)
        try #require(await waitFor { app.labeled("ProperBar 设置") }).perform(kAXPressAction)
        let settings = try #require(await waitFor { app.window(titled: "ProperBar 设置") })

        let other = try await DemoApp(idle: true)
        try #require(await eventually { !app.isFrontmost })
        start.perform(kAXPressAction)
        try #require(await eventually { app.hasSearchField && app.isFrontmost })
        let titleBar = try #require(await app.reachableTitleBar(of: settings), "other windows cover Settings wherever it goes")

        await click(at: titleBar)

        #expect(await eventually { !app.hasSearchField })
        try await Task.sleep(for: .milliseconds(500))
        #expect(app.isFrontmost, "the launcher handed focus back to the other app, burying Settings")
        #expect(app.window(titled: "ProperBar 设置") != nil)
        withExtendedLifetime(other) {}
    }

    @Test func tileMarginWidensDockTilesPastTheBarHeight() async throws {
        let app = try await DemoApp(["--demo-mode", "dock"])
        let before = try #require(app.element("tile")).frame.width

        app.element("start-button")?.perform(kAXPressAction)
        try #require(await waitFor { app.labeled("ProperBar 设置") }).perform(kAXPressAction)
        let slider = try #require(await waitFor { app.labeled("图标边距") })
        let margin = try #require(slider.number)
        for _ in 0..<20 where (slider.number ?? .infinity) < 20 { slider.perform(kAXIncrementAction) }

        let added = (slider.number ?? margin) - margin
        #expect(await eventually { (app.element("tile")?.frame.width ?? 0) == before + added },
                "tile width \(app.element("tile")?.frame.width ?? 0), expected \(before + added)")
        #expect(before + added > mainBar(app).height - 8, "the margin must push the tile past the old square cap")
    }

    @Test(arguments: ["taskbar", "dock"], [12, 40])
    func crowdedTilesShrinkTogetherInsteadOfBeingCutOff(mode: String, extra: Int) async throws {
        let app = try await DemoApp(["--demo-mode", mode, "--demo-extra-apps", "\(extra)"])
        try #require(await eventually { app.elements("tile").count >= extra })
        try await Task.sleep(for: .milliseconds(500))
        let tiles = app.elements("tile").map(\.frame).sorted { $0.minX < $1.minX }
        let strip = try #require(app.elements("tiles").first).frame

        #expect(tiles.count >= extra + 7, "tiles past the end of the bar are missing")
        #expect(tiles.allSatisfy { abs($0.width - tiles[0].width) <= 1 }, "uneven widths \(tiles.map(\.width))")
        #expect((tiles.last?.maxX ?? .infinity) <= strip.maxX + 1, "the last tile ends past \(strip)")
    }

    @Test func showDesktopCornerSitsAtTheBottomRightCorner() async throws {
        let app = try await DemoApp()
        let corner = try #require(app.element("show-desktop")).frame
        // The bar sits above a visible system Dock, so its own bottom-right corner is the target, not the screen's.
        let bar = mainBar(app)
        #expect(bar.maxX == mainScreen.maxX, "the bar \(bar) does not span \(mainScreen)")
        #expect(corner.contains(CGPoint(x: bar.maxX - 1, y: bar.maxY - 1)), "\(corner) misses the corner of \(bar)")
    }

    private func mainBar(_ app: DemoApp) -> CGRect {
        let start = app.element("start-button")?.frame.center ?? .zero
        return app.windows.map(\.frame).first { $0.contains(start) } ?? .zero
    }
}
