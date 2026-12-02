import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowControllers: [MarkdownWindowController] = []
    private var isQuitting = false
    private var appearanceObservation: NSKeyValueObservation?

    // MARK: - App lifecycle

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        observeThemeChanges()

        let state = AppState.shared.load()
        if state.reopenLastFiles && !state.openFiles.isEmpty {
            let valid = state.openFiles.compactMap { entry -> OpenFileEntry? in
                if FileManager.default.fileExists(atPath: entry.filePath) {
                    return entry
                }
                // Try resolving the bookmark to find the file at its new location
                guard let bookmark = entry.bookmark,
                      let resolved = AppState.resolveBookmark(bookmark),
                      FileManager.default.fileExists(atPath: resolved.path) else {
                    return nil
                }
                let newBookmark = resolved.isStale
                    ? AppState.createBookmark(for: resolved.path)
                    : bookmark
                return OpenFileEntry(filePath: resolved.path, bookmark: newBookmark, bounds: entry.bounds)
            }
            if !valid.isEmpty {
                for entry in valid {
                    createWindow(filePath: entry.filePath, bounds: entry.bounds)
                }
                return
            }
        }
        createWindow()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        false
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        if !flag {
            createWindow()
        }
        return true
    }

    func applicationWillTerminate(_ notification: Notification) {
        isQuitting = true
        persistOpenFiles()
    }

    // MARK: - Window management

    @discardableResult
    func createWindow(filePath: String? = nil, bounds: WindowBounds? = nil) -> MarkdownWindowController {
        let wc = MarkdownWindowController(filePath: filePath, bounds: bounds)
        wc.window?.delegate = self
        windowControllers.append(wc)
        wc.showWindow(nil)

        if filePath == nil {
            promptOpenFile(for: wc)
        }

        buildMenu()
        return wc
    }

    func findBlankWindow() -> MarkdownWindowController? {
        windowControllers.first { $0.filePath == nil }
    }

    func openFileInWindow(_ path: String) {
        if let existing = windowControllers.first(where: { $0.filePath == path }) {
            existing.window?.makeKeyAndOrderFront(nil)
            return
        }
        if let blank = findBlankWindow() {
            blank.loadMarkdownFile(path)
            blank.window?.makeKeyAndOrderFront(nil)
        } else {
            createWindow(filePath: path)
        }
    }

    private func focusedWindowController() -> MarkdownWindowController? {
        guard let keyWindow = NSApp.keyWindow else { return nil }
        return windowControllers.first { $0.window === keyWindow }
    }

    func persistOpenFiles() {
        let entries: [OpenFileEntry] = windowControllers.compactMap { wc in
            guard let path = wc.filePath else { return nil }
            return OpenFileEntry(filePath: path, bookmark: wc.bookmarkData, bounds: wc.currentBounds())
        }
        AppState.shared.update { $0.openFiles = entries }
    }

    // MARK: - File operations

    @objc func handleOpenFile() {
        promptOpenFile(for: focusedWindowController())
    }

    func promptOpenFile(for wc: MarkdownWindowController?) {
        let panel = NSOpenPanel()
        panel.title = "Open Markdown File"
        panel.allowedContentTypes = [
            .init(filenameExtension: "md")!,
            .init(filenameExtension: "markdown")!,
            .init(filenameExtension: "mdown")!,
            .init(filenameExtension: "mkd")!,
            .init(filenameExtension: "mkdn")!,
        ]
        panel.allowsMultipleSelection = true

        let handler: (NSApplication.ModalResponse) -> Void = { [weak self] response in
            guard response == .OK, !panel.urls.isEmpty else { return }
            let paths = panel.urls.map(\.path)

            var startIdx = 0
            if let blank = self?.findBlankWindow() {
                blank.loadMarkdownFile(paths[0])
                blank.window?.makeKeyAndOrderFront(nil)
                startIdx = 1
            }
            for i in startIdx..<paths.count {
                self?.createWindow(filePath: paths[i])
            }
            self?.buildMenu()
        }

        if let window = wc?.window {
            panel.beginSheetModal(for: window) { handler($0) }
        } else {
            panel.begin { handler($0) }
        }
    }

    @objc func exportToPDF() {
        focusedWindowController()?.exportToPDF()
    }

    // MARK: - Theme

    private func observeThemeChanges() {
        appearanceObservation = NSApp.observe(\.effectiveAppearance) { [weak self] _, _ in
            self?.windowControllers.forEach { $0.applyTheme() }
        }
    }

    // MARK: - Menu actions

    @objc func toggleFindBar() {
        focusedWindowController()?.toggleFindBar()
    }

    @objc func zoomIn() {
        focusedWindowController()?.zoomIn()
    }

    @objc func zoomOut() {
        focusedWindowController()?.zoomOut()
    }

    @objc func resetZoom() {
        focusedWindowController()?.resetZoom()
    }

    @objc func toggleReopenLastFiles(_ sender: NSMenuItem) {
        let newValue = sender.state != .on
        AppState.shared.update { $0.reopenLastFiles = newValue }
        buildMenu()
    }

    @objc func toggleAutoRefresh(_ sender: NSMenuItem) {
        let newValue = sender.state != .on
        AppState.shared.update { $0.autoRefresh = newValue }
        for wc in windowControllers {
            if newValue {
                wc.startWatching()
            } else {
                wc.stopWatching()
            }
        }
        buildMenu()
    }

    @objc func clearRecentFiles() {
        AppState.shared.update { $0.recentFiles = [] }
        buildMenu()
    }

    // MARK: - Menu building

    func buildMenu() {
        let state = AppState.shared.load()
        let mainMenu = NSMenu()

        // App menu
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About MD View", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        let servicesItem = NSMenuItem(title: "Services", action: nil, keyEquivalent: "")
        let servicesMenu = NSMenu(title: "Services")
        NSApp.servicesMenu = servicesMenu
        servicesItem.submenu = servicesMenu
        appMenu.addItem(servicesItem)
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide MD View", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        let hideOthers = appMenu.addItem(withTitle: "Hide Others", action: #selector(NSApplication.hideOtherApplications(_:)), keyEquivalent: "h")
        hideOthers.keyEquivalentModifierMask = [.command, .option]
        appMenu.addItem(withTitle: "Show All", action: #selector(NSApplication.unhideAllApplications(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Quit MD View", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let appMenuItem = NSMenuItem()
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        // File menu
        let fileMenu = NSMenu(title: "File")
        let openItem = fileMenu.addItem(withTitle: "Open...", action: #selector(handleOpenFile), keyEquivalent: "o")
        openItem.target = self

        let recentMenu = NSMenu(title: "Recent Files")
        if state.recentFiles.isEmpty {
            let noRecent = recentMenu.addItem(withTitle: "No Recent Files", action: nil, keyEquivalent: "")
            noRecent.isEnabled = false
        } else {
            for entry in state.recentFiles {
                let name = (entry.filePath as NSString).lastPathComponent
                let item = recentMenu.addItem(withTitle: name, action: #selector(openRecentFile(_:)), keyEquivalent: "")
                item.toolTip = entry.filePath
                item.representedObject = entry
                item.target = self
            }
            recentMenu.addItem(.separator())
            let clearItem = recentMenu.addItem(withTitle: "Clear Recent", action: #selector(clearRecentFiles), keyEquivalent: "")
            clearItem.target = self
        }
        let recentItem = NSMenuItem(title: "Recent Files", action: nil, keyEquivalent: "")
        recentItem.submenu = recentMenu
        fileMenu.addItem(recentItem)

        fileMenu.addItem(.separator())
        let exportItem = fileMenu.addItem(withTitle: "Export to PDF...", action: #selector(exportToPDF), keyEquivalent: "e")
        exportItem.keyEquivalentModifierMask = [.command, .shift]
        exportItem.target = self

        fileMenu.addItem(.separator())

        let reopenItem = fileMenu.addItem(withTitle: "Reopen Last Files on Start", action: #selector(toggleReopenLastFiles(_:)), keyEquivalent: "")
        reopenItem.state = state.reopenLastFiles ? .on : .off
        reopenItem.target = self

        let autoRefreshItem = fileMenu.addItem(withTitle: "Auto-Refresh on File Change", action: #selector(toggleAutoRefresh(_:)), keyEquivalent: "")
        autoRefreshItem.state = state.autoRefresh ? .on : .off
        autoRefreshItem.target = self

        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")

        let fileMenuItem = NSMenuItem()
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        // Edit menu
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        let redoItem = editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "z")
        redoItem.keyEquivalentModifierMask = [.command, .shift]
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editMenu.addItem(.separator())
        let findItem = editMenu.addItem(withTitle: "Find", action: #selector(toggleFindBar), keyEquivalent: "f")
        findItem.target = self
        let editMenuItem = NSMenuItem()
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        // View menu
        let viewMenu = NSMenu(title: "View")
        let zoomInItem = viewMenu.addItem(withTitle: "Zoom In", action: #selector(zoomIn), keyEquivalent: "+")
        zoomInItem.target = self
        let zoomOutItem = viewMenu.addItem(withTitle: "Zoom Out", action: #selector(zoomOut), keyEquivalent: "-")
        zoomOutItem.target = self
        let resetZoomItem = viewMenu.addItem(withTitle: "Reset Zoom", action: #selector(resetZoom), keyEquivalent: "0")
        resetZoomItem.target = self
        viewMenu.addItem(.separator())
        let fullscreenItem = viewMenu.addItem(withTitle: "Toggle Full Screen", action: #selector(NSWindow.toggleFullScreen(_:)), keyEquivalent: "f")
        fullscreenItem.keyEquivalentModifierMask = [.command, .control]
        let viewMenuItem = NSMenuItem()
        viewMenuItem.submenu = viewMenu
        mainMenu.addItem(viewMenuItem)

        // Window menu
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Minimize", action: #selector(NSWindow.performMiniaturize(_:)), keyEquivalent: "m")
        windowMenu.addItem(withTitle: "Zoom", action: #selector(NSWindow.performZoom(_:)), keyEquivalent: "")
        windowMenu.addItem(.separator())
        windowMenu.addItem(withTitle: "Bring All to Front", action: #selector(NSApplication.arrangeInFront(_:)), keyEquivalent: "")

        NSApp.windowsMenu = windowMenu
        let windowMenuItem = NSMenuItem()
        windowMenuItem.submenu = windowMenu
        mainMenu.addItem(windowMenuItem)

        NSApp.mainMenu = mainMenu
    }

    @objc private func openRecentFile(_ sender: NSMenuItem) {
        guard let entry = sender.representedObject as? RecentFileEntry else { return }
        var path = entry.filePath
        if !FileManager.default.fileExists(atPath: path) {
            // Try resolving the bookmark to find the file at its new location
            guard let bookmark = entry.bookmark,
                  let resolved = AppState.resolveBookmark(bookmark),
                  FileManager.default.fileExists(atPath: resolved.path) else { return }
            path = resolved.path
            // Refresh the recent file entry with the updated path
            AppState.shared.addRecentFile(path, bookmark: resolved.isStale
                ? AppState.createBookmark(for: path) : bookmark)
            buildMenu()
        }
        openFileInWindow(path)
    }

}

// MARK: - NSWindowDelegate

extension AppDelegate: NSWindowDelegate {
    func windowDidBecomeKey(_ notification: Notification) {
        buildMenu()
    }

    func windowWillClose(_ notification: Notification) {
        guard let closedWindow = notification.object as? NSWindow else { return }
        if let wc = windowControllers.first(where: { $0.window === closedWindow }) {
            if let bounds = wc.currentBounds() {
                AppState.shared.update { $0.lastWindowBounds = bounds }
            }
            wc.cleanup()
            windowControllers.removeAll { $0 === wc }
        }
        if !isQuitting {
            persistOpenFiles()
            buildMenu()
        }
    }
}
