import WebKit

/// The outcome of rendering a diagram.
enum MermaidRenderResult: Equatable {
    case success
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

    private struct RenderResponse: Decodable {
        let ok: Bool
        let message: String?
        let line: Int?
    }

    override init() {
        webView = WKWebView(frame: .zero, configuration: WKWebViewConfiguration())
        super.init()
        webView.navigationDelegate = self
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
    }

    // MARK: Rendering

    /// Renders `code` into the web view. Syntax errors come back as `.failure`, not as thrown errors.
    func render(_ code: String, theme: String = "default") async -> MermaidRenderResult {
        do {
            try await prepare()
            let json = try await callJSON("return await window.sereia.render(code, { theme: theme })",
                                          arguments: ["code": code, "theme": theme])
            let response = try JSONDecoder().decode(RenderResponse.self, from: Data(json.utf8))
            return response.ok ? .success : .failure(message: response.message ?? "Unknown error", line: response.line)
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

    /// A small PNG of the current diagram, for the gallery card. `nil` if nothing is drawn yet.
    func thumbnailPNG(width: CGFloat = 480) async -> Data? {
        struct Bounds: Decodable { let x, y, width, height: CGFloat }

        guard let json = try? await callJSON("return window.sereia.diagramBounds()"),
              let bounds = try? JSONDecoder().decode(Bounds.self, from: Data(json.utf8))
        else { return nil }

        // Only the part of the diagram that is inside the visible web view can be captured.
        let rect = CGRect(x: bounds.x, y: bounds.y, width: bounds.width, height: bounds.height)
            .intersection(webView.bounds)
        guard !rect.isNull, rect.width > 1, rect.height > 1 else { return nil }

        let configuration = WKSnapshotConfiguration()
        configuration.rect = rect
        configuration.snapshotWidth = NSNumber(value: Double(min(width, rect.width)))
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
