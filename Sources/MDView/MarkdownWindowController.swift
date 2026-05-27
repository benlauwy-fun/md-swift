import AppKit
import WebKit

final class MarkdownWindowController: NSWindowController, WKNavigationDelegate {
    private(set) var webView: WKWebView!
    private(set) var filePath: String?
    private(set) var bookmarkData: Data?
    private var fileWatcher: FileWatcher?
    private var isWebViewReady = false
    private var pendingHTML: String?
    private var pendingTheme: String?
    private var tempHTMLURL: URL?

    var zoomLevel: CGFloat = 1.0 {
        didSet { webView?.pageZoom = zoomLevel }
    }

    convenience init(filePath: String? = nil, bounds: WindowBounds? = nil) {
        let defaultWidth: CGFloat = 900
        let defaultHeight: CGFloat = 700
        var rect: NSRect

        if let b = bounds, boundsAreOnScreen(b) {
            rect = NSRect(x: b.x, y: b.y, width: b.width, height: b.height)
        } else {
            let state = AppState.shared.load()
            if let lb = state.lastWindowBounds, boundsAreOnScreen(lb) {
                let screen = NSScreen.screens.first {
                    $0.frame.contains(NSPoint(x: lb.x, y: lb.y))
                } ?? NSScreen.main ?? NSScreen.screens.first!
                let wa = screen.visibleFrame
                rect = NSRect(
                    x: wa.midX - defaultWidth / 2,
                    y: wa.midY - defaultHeight / 2,
                    width: defaultWidth,
                    height: defaultHeight
                )
            } else if let screen = NSScreen.main {
                let wa = screen.visibleFrame
                rect = NSRect(
                    x: wa.midX - defaultWidth / 2,
                    y: wa.midY - defaultHeight / 2,
                    width: defaultWidth,
                    height: defaultHeight
                )
            } else {
                rect = NSRect(x: 100, y: 100, width: defaultWidth, height: defaultHeight)
            }
        }

        let styleMask: NSWindow.StyleMask = [.titled, .closable, .miniaturizable, .resizable]
        let window = NSWindow(contentRect: rect, styleMask: styleMask, backing: .buffered, defer: false)
        window.minSize = NSSize(width: 400, height: 300)
        window.title = "MD View"
        window.isReleasedWhenClosed = false
        window.tabbingMode = .disallowed

        self.init(window: window)
        self.filePath = filePath

        setupWebView()

        if let filePath {
            loadMarkdownFile(filePath)
        }
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.preferences.setValue(true, forKey: "allowFileAccessFromFileURLs")
        let webView = WKWebView(frame: window!.contentView!.bounds, configuration: config)
        webView.autoresizingMask = [.width, .height]
        webView.navigationDelegate = self
        webView.setValue(false, forKey: "drawsBackground")
        window?.contentView?.addSubview(webView)
        self.webView = webView

        let tempDir = FileManager.default.temporaryDirectory.appendingPathComponent("MDView")
        try? FileManager.default.createDirectory(at: tempDir, withIntermediateDirectories: true)
        let tempFile = tempDir.appendingPathComponent(UUID().uuidString + ".html")
        try? HTMLTemplate.fullHTML.write(to: tempFile, atomically: true, encoding: .utf8)
        tempHTMLURL = tempFile
        webView.loadFileURL(tempFile, allowingReadAccessTo: URL(fileURLWithPath: "/"))
    }

    // MARK: - WKNavigationDelegate

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard navigationAction.navigationType == .linkActivated,
              let url = navigationAction.request.url else {
            decisionHandler(.allow)
            return
        }
        if url.fragment != nil && url.path == webView.url?.path {
            decisionHandler(.allow)
        } else {
            NSWorkspace.shared.open(url)
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isWebViewReady = true
        applyTheme()
        if let html = pendingHTML {
            sendContentToWebView(html, isUpdate: false)
            pendingHTML = nil
        }
    }

    // MARK: - File loading

    func loadMarkdownFile(_ path: String) {
        filePath = path
        bookmarkData = AppState.createBookmark(for: path)
        guard let content = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        let dir = (path as NSString).deletingLastPathComponent
        let html = HTMLGenerator.generateHTML(from: content, fileDirectory: dir)
        window?.title = (path as NSString).lastPathComponent
        window?.representedURL = URL(fileURLWithPath: path)

        if isWebViewReady {
            sendContentToWebView(html, isUpdate: false)
        } else {
            pendingHTML = html
        }

        AppState.shared.addRecentFile(path, bookmark: bookmarkData)
        startWatching()
    }

    func refreshMarkdownFile() {
        guard let path = filePath,
              FileManager.default.fileExists(atPath: path),
              let content = try? String(contentsOfFile: path, encoding: .utf8) else { return }
        let dir = (path as NSString).deletingLastPathComponent
        let html = HTMLGenerator.generateHTML(from: content, fileDirectory: dir)

        if isWebViewReady {
            sendContentToWebView(html, isUpdate: true)
        }
    }

    private func sendContentToWebView(_ html: String, isUpdate: Bool) {
        guard let jsonData = try? JSONSerialization.data(withJSONObject: [html]),
              let jsonString = String(data: jsonData, encoding: .utf8) else { return }
        // jsonString is a JSON array like ["<html>..."], extract the inner string
        let escapedHTML = String(jsonString.dropFirst().dropLast())
        let fn = isUpdate ? "updateContent" : "loadContent"
        webView.evaluateJavaScript("\(fn)(\(escapedHTML))", completionHandler: nil)
    }

    // MARK: - Theme

    func applyTheme() {
        let isDark = NSApp.effectiveAppearance.bestMatch(from: [.darkAqua, .aqua]) == .darkAqua
        let theme = isDark ? "dark" : "light"
        if isWebViewReady {
            webView.evaluateJavaScript("setTheme('\(theme)')", completionHandler: nil)
        } else {
            pendingTheme = theme
        }
    }

    // MARK: - Find

    func toggleFindBar() {
        guard isWebViewReady else { return }
        webView.evaluateJavaScript("toggleFindBar()", completionHandler: nil)
    }

    // MARK: - Zoom

    func zoomIn() {
        zoomLevel = min(zoomLevel + 0.1, 3.0)
    }

    func zoomOut() {
        zoomLevel = max(zoomLevel - 0.1, 0.3)
    }

    func resetZoom() {
        zoomLevel = 1.0
    }

    // MARK: - PDF Export

    func exportToPDF() {
        guard let window else { return }

        let defaultName: String
        let defaultDir: String
        if let path = filePath {
            defaultName = ((path as NSString).lastPathComponent as NSString)
                .deletingPathExtension + ".pdf"
            defaultDir = (path as NSString).deletingLastPathComponent
        } else {
            defaultName = "export.pdf"
            defaultDir = NSHomeDirectory()
        }

        let panel = NSSavePanel()
        panel.title = "Export to PDF"
        panel.nameFieldStringValue = defaultName
        panel.directoryURL = URL(fileURLWithPath: defaultDir)
        panel.allowedContentTypes = [.pdf]

        panel.beginSheetModal(for: window) { [weak self] response in
            guard response == .OK, let url = panel.url else { return }
            self?.savePDF(to: url)
        }
    }

    private func savePDF(to url: URL) {
        let printInfo = NSPrintInfo()
        printInfo.paperSize = NSSize(width: 612, height: 792) // US Letter
        printInfo.topMargin = 36
        printInfo.bottomMargin = 36
        printInfo.leftMargin = 43
        printInfo.rightMargin = 43
        printInfo.horizontalPagination = .fit
        printInfo.verticalPagination = .automatic
        printInfo.isHorizontallyCentered = false
        printInfo.isVerticallyCentered = false
        printInfo.jobDisposition = .save
        printInfo.dictionary().setValue(url, forKey: NSPrintInfo.AttributeKey.jobSavingURL.rawValue)

        let op = webView.printOperation(with: printInfo)
        op.showsPrintPanel = false
        op.showsProgressPanel = false
        op.runModal(for: window!, delegate: nil, didRun: nil, contextInfo: nil)
    }

    // MARK: - File watching

    func startWatching() {
        stopWatching()
        guard let path = filePath else { return }
        let state = AppState.shared.load()
        guard state.autoRefresh else { return }
        let watcher = FileWatcher(path: path) { [weak self] in
            self?.refreshMarkdownFile()
        }
        watcher.onPathChanged = { [weak self] newPath in
            self?.handleFilePathChanged(newPath)
        }
        fileWatcher = watcher
    }

    private func handleFilePathChanged(_ newPath: String) {
        filePath = newPath
        bookmarkData = AppState.createBookmark(for: newPath)
        window?.title = (newPath as NSString).lastPathComponent
        window?.representedURL = URL(fileURLWithPath: newPath)
        AppState.shared.addRecentFile(newPath, bookmark: bookmarkData)
        (NSApp.delegate as? AppDelegate)?.persistOpenFiles()
    }

    func stopWatching() {
        fileWatcher?.stop()
        fileWatcher = nil
    }

    // MARK: - Bounds

    func currentBounds() -> WindowBounds? {
        guard let frame = window?.frame else { return nil }
        return WindowBounds(x: frame.origin.x, y: frame.origin.y,
                            width: frame.size.width, height: frame.size.height)
    }

    // MARK: - Cleanup

    func cleanup() {
        stopWatching()
        if let url = tempHTMLURL {
            try? FileManager.default.removeItem(at: url)
        }
    }
}

// MARK: - Helpers

private func boundsAreOnScreen(_ bounds: WindowBounds) -> Bool {
    let rect = NSRect(x: bounds.x, y: bounds.y, width: bounds.width, height: bounds.height)
    return NSScreen.screens.contains { screen in
        screen.frame.intersects(rect)
    }
}
