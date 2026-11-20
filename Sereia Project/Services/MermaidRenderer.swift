import WebKit

/// The outcome of rendering a diagram.
enum MermaidRenderResult: Equatable {
    /// `size` is the diagram's natural size in points. `graph` is empty unless the graph was asked for.
    case success(size: CGSize, graph: DiagramGraph)
    case failure(message: String, line: Int?)
}

enum MermaidRendererError: LocalizedError {
    case pageNotFound
    case loadFailed(String)

    var errorDescription: String? {
        switch self {
        case .pageNotFound: "The bundled render page (render.html) is missing."
        case .loadFailed(let reason): "The render page failed to load: \(reason)"
        }
    }
}

/// Renders Mermaid code in a web view that loads only the bundled Mermaid build.
///
/// The page never touches the network: a content rule list blocks http(s), ws(s) and ftp requests,
/// and navigation is limited to local files.
@MainActor
final class MermaidRenderer: NSObject {
    let webView: WKWebView

    private var preparation: Task<Void, Error>?
    private var loadContinuation: CheckedContinuation<Void, Error>?

    private var isLoaded = false
    // The latest palette and view, so they can be applied as soon as the page has loaded.
    private var palette = CanvasBackground.light
    private var paletteIsSolid = false
    private var paletteShowsGrid = false
    private var view = CanvasTransform()

    private struct RenderResponse: Decodable {
        let ok: Bool
        let message: String?
        let line: Int?
        let width: Double?
        let height: Double?
        let graph: DiagramGraph?
    }

    /// - Parameter transparent: `true` for the canvas, where SwiftUI draws the background and grid behind the page.
    init(transparent: Bool = true) {
        webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        super.init()
        webView.navigationDelegate = self
        if transparent {
            // A web view paints a white background by default. This key is the long-standing way to turn that off.
            webView.setValue(false, forKey: "drawsBackground")
        }
    }

    // MARK: Loading

    /// Loads the render page. Safe to call more than once.
    func prepare() async throws {
        if let preparation {
            return try await preparation.value
        }
        let task = Task { try await self.loadPage() }
        preparation = task
        do {
            try await task.value
        } catch {
            preparation = nil // allow a retry
            throw error
        }
    }

    private func loadPage() async throws {
        // Content rule lists do not support alternation (`a|b`), so each scheme gets its own rule.
        let blockRemoteContent = """
        [
          {"trigger":{"url-filter":"^https?://"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^wss?://"},"action":{"type":"block"}},
          {"trigger":{"url-filter":"^ftp://"},"action":{"type":"block"}}
        ]
        """
        if let rules = try await WKContentRuleListStore.default().compileContentRuleList(
            forIdentifier: "SereiaBlockRemoteContent",
            encodedContentRuleList: blockRemoteContent
        ) {
            webView.configuration.userContentController.add(rules)
        }

        guard let pageURL = Bundle.main.url(forResource: "render", withExtension: "html") else {
            throw MermaidRendererError.pageNotFound
        }
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            loadContinuation = continuation
            webView.loadFileURL(pageURL, allowingReadAccessTo: pageURL.deletingLastPathComponent())
        }
        isLoaded = true
        applyPalette()
        applyView(animated: false)
    }

    // MARK: Palette and view

    /// Sets the arrow color. With `solidBackground`, the page also paints the background (and grid), for thumbnails.
    func setPalette(_ palette: CanvasBackground, solidBackground: Bool = false, showsGrid: Bool = false) {
        self.palette = palette
        paletteIsSolid = solidBackground
        paletteShowsGrid = showsGrid
        applyPalette()
    }

    /// Moves and zooms the diagram.
    func setView(_ transform: CanvasTransform, animated: Bool = false) {
        view = transform
        applyView(animated: animated)
    }

    private func applyPalette() {
        guard isLoaded else { return }
        let background = paletteIsSolid ? "\"\(palette.backgroundCSS)\"" : "null"
        let gridDot = paletteIsSolid && paletteShowsGrid ? "\"\(palette.gridDotCSS)\"" : "null"
        webView.evaluateJavaScript("""
            window.sereia.setPalette({
                arrow: "\(palette.arrowCSS)",
                highlightOut: "\(palette.highlightOutCSS)",
                highlightIn: "\(palette.highlightInCSS)",
                background: \(background),
                gridDot: \(gridDot)
            })
            """, completionHandler: nil)
    }

    // MARK: Highlighting

    /// Draws a highlight, or clears it with `nil`. `focus` is the node that has keyboard focus.
    func setHighlight(_ result: HighlightResult?, focus: String? = nil, animated: Bool = false) {
        guard isLoaded else { return }
        guard let result else {
            webView.evaluateJavaScript("window.sereia.setHighlight(null, \(animated))", completionHandler: nil)
            return
        }
        let state: [String: Any] = [
            "connected": Array(result.connected),
            "outgoing": Array(result.outgoing),
            "incoming": Array(result.incoming),
            "focus": focus.map { $0 as Any } ?? NSNull(),
        ]
        guard let data = try? JSONSerialization.data(withJSONObject: state),
              let json = String(data: data, encoding: .utf8)
        else { return }
        webView.evaluateJavaScript("window.sereia.setHighlight(\(json), \(animated))", completionHandler: nil)
    }

    /// Where each node is in the web view right now (top-left origin), for VoiceOver.
    func nodeFrames() async -> [String: CGRect] {
        struct Entry: Decodable { let id: String; let x, y, width, height: Double }
        guard isLoaded,
              let json = try? await callJSON("return window.sereia.nodeRects()"),
              let entries = try? JSONDecoder().decode([Entry].self, from: Data(json.utf8))
        else { return [:] }
        return Dictionary(uniqueKeysWithValues: entries.map { ($0.id, CGRect(x: $0.x, y: $0.y, width: $0.width, height: $0.height)) })
    }

    /// The node under a point in the web view, or `nil`. The point uses the top-left origin of the page.
    func node(at point: CGPoint) async -> String? {
        guard isLoaded else { return nil }
        let result = try? await webView.callAsyncJavaScript("return window.sereia.nodeAt(x, y)",
                                                            arguments: ["x": point.x, "y": point.y],
                                                            contentWorld: .page)
        return result as? String
    }

    private func applyView(animated: Bool) {
        guard isLoaded else { return }
        webView.evaluateJavaScript(
            "window.sereia.setView(\(view.offset.x), \(view.offset.y), \(view.scale), \(animated))",
            completionHandler: nil)
    }

    // MARK: Rendering

    /// Renders `code` into the web view. Syntax errors come back as `.failure`, not as thrown errors.
    /// - Parameter includeGraph: ask the page for the diagram's nodes and edges, for highlighting.
    func render(_ code: String, theme: String = "default", includeGraph: Bool = false) async -> MermaidRenderResult {
        do {
            try await prepare()
            let json = try await callJSON("return await window.sereia.render(code, { theme: theme, graph: includeGraph })",
                                          arguments: ["code": code, "theme": theme, "includeGraph": includeGraph])
            let response = try JSONDecoder().decode(RenderResponse.self, from: Data(json.utf8))
            guard response.ok else { return .failure(message: response.message ?? "Unknown error", line: response.line) }
            return .success(size: CGSize(width: response.width ?? 0, height: response.height ?? 0),
                            graph: response.graph ?? .empty)
        } catch {
            return .failure(message: error.localizedDescription, line: nil)
        }
    }

    /// The version of the bundled Mermaid build.
    func mermaidVersion() async throws -> String {
        try await prepare()
        return try await callJSON("return await window.sereia.version()")
    }

    /// The diagram types the bundled Mermaid build can parse.
    func supportedDiagramTypes() async throws -> [String] {
        try await prepare()
        let json = try await callJSON("return await window.sereia.supportedDiagramTypes()")
        return try JSONDecoder().decode([String].self, from: Data(json.utf8))
    }

    /// A PNG of everything the web view is showing, `width` pixels wide.
    func snapshotPNG(width: CGFloat) async -> Data? {
        let configuration = WKSnapshotConfiguration()
        configuration.snapshotWidth = NSNumber(value: Double(width))
        guard let image = try? await webView.takeSnapshot(configuration: configuration),
              let tiff = image.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff)
        else { return nil }
        return bitmap.representation(using: .png, properties: [:])
    }

    /// Self-check: `true` if the page cannot reach the network.
    func isNetworkBlocked() async throws -> Bool {
        try await prepare()
        let result = try await webView.callAsyncJavaScript("return await window.sereia.isNetworkBlocked()",
                                                           contentWorld: .page)
        return (result as? Bool) ?? false
    }

    private func callJSON(_ body: String, arguments: [String: Any] = [:]) async throws -> String {
        let result = try await webView.callAsyncJavaScript(body, arguments: arguments, contentWorld: .page)
        return (result as? String) ?? ""
    }
}

// MARK: - WKNavigationDelegate

extension MermaidRenderer: WKNavigationDelegate {
    /// Only local files may load. Anything else, such as a clicked link, is cancelled.
    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction) async -> WKNavigationActionPolicy {
        navigationAction.request.url?.isFileURL == true ? .allow : .cancel
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadContinuation?.resume()
        loadContinuation = nil
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        loadContinuation?.resume(throwing: MermaidRendererError.loadFailed(error.localizedDescription))
        loadContinuation = nil
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        loadContinuation?.resume(throwing: MermaidRendererError.loadFailed(error.localizedDescription))
        loadContinuation = nil
    }
}
