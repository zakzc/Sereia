import SwiftUI
import WebKit

/// Shows the web view owned by a `MermaidRenderer`.
struct MermaidWebView: NSViewRepresentable {
    let renderer: MermaidRenderer

    func makeNSView(context: Context) -> WKWebView {
        renderer.webView
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}
}
