import SwiftUI
import UniformTypeIdentifiers
import WebKit
#if os(iOS)
import UIKit
#else
import AppKit
#endif

/// Chrome follows the writing room's genre. Missing or unknown genre stays Midnight Ink.
final class ShellChrome: ObservableObject {
    static let shared = ShellChrome()
    @Published var genre: CWRGenre = .midnight
    @Published var scheme: ColorScheme = .dark

    var palette: CWRPalette { genre.palette(scheme) }

    func apply(genre raw: String, mode: String, webView: WKWebView?) {
        let next = CWRGenre(rawValue: raw) ?? .midnight
        let nextScheme: ColorScheme = mode == "light" ? .light : .dark
        genre = next
        scheme = nextScheme
        let color = next.palette(nextScheme).canvas
        #if os(iOS)
        let platform = UIColor(color)
        webView?.backgroundColor = platform
        webView?.scrollView.backgroundColor = platform
        #else
        let platform = NSColor(color)
        #endif
        webView?.underPageBackgroundColor = platform
    }
}

/// Dark room color from the website (`#0E0A0B`). No words are drawn here.
enum AppChrome {
    static let red: CGFloat = 14.0 / 255.0
    static let green: CGFloat = 10.0 / 255.0
    static let blue: CGFloat = 11.0 / 255.0

    #if os(iOS)
    static var backgroundColor: UIColor {
        UIColor(red: red, green: green, blue: blue, alpha: 1)
    }
    #else
    static var backgroundColor: NSColor {
        NSColor(srgbRed: red, green: green, blue: blue, alpha: 1)
    }
    #endif
}

struct WebAppView: View {
    @State private var loadError: String?
    @ObservedObject private var chrome = ShellChrome.shared

    var body: some View {
        ZStack {
            chrome.palette.canvas
            WebViewRepresentable(loadError: $loadError)
            if let loadError {
                Text(loadError)
                    .font(.body)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(Color(red: 240.0 / 255.0, green: 230.0 / 255.0, blue: 216.0 / 255.0))
                    .padding(28)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .cwrGenre(chrome.genre)
        .preferredColorScheme(chrome.scheme)
        .ignoresSafeArea()
    }
}

#if os(iOS)
struct WebViewRepresentable: UIViewRepresentable {
    @Binding var loadError: String?

    func makeCoordinator() -> WebSession {
        WebSession(loadError: $loadError)
    }

    func makeUIView(context: Context) -> WKWebView {
        context.coordinator.makeWebView()
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    static func dismantleUIView(_ uiView: WKWebView, coordinator: WebSession) {
        coordinator.detach(uiView)
    }
}
#else
struct WebViewRepresentable: NSViewRepresentable {
    @Binding var loadError: String?

    func makeCoordinator() -> WebSession {
        WebSession(loadError: $loadError)
    }

    func makeNSView(context: Context) -> WKWebView {
        context.coordinator.makeWebView()
    }

    func updateNSView(_ nsView: WKWebView, context: Context) {}

    static func dismantleNSView(_ nsView: WKWebView, coordinator: WebSession) {
        coordinator.detach(nsView)
    }
}
#endif

enum WebViewFactory {
    /// Builds a web view that loads only the bundled page.
    /// `window.desktopAPI` is intentionally not installed. That hook replaces
    /// localStorage and changes how mood-board images are stored. This app
    /// keeps the same JSON shape as the website.
    static func make(session: WebSession) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = PersistentWebStore.make()
        if let root = BundledWebLocator.webRoot() {
            session.webRoot = root
            configuration.setURLSchemeHandler(WebSchemeHandler(webRoot: root), forURLScheme: WebOrigin.scheme)
        }
        let page = WKWebpagePreferences()
        page.allowsContentJavaScript = true
        configuration.defaultWebpagePreferences = page
        configuration.preferences.javaScriptCanOpenWindowsAutomatically = false
        configuration.userContentController.add(session, name: NativeBridge.messageName)

        let webView = WKWebView(frame: .zero, configuration: configuration)
        webView.navigationDelegate = session
        webView.uiDelegate = session
        webView.allowsBackForwardNavigationGestures = false
        #if os(iOS)
        webView.isOpaque = false
        #endif
        webView.underPageBackgroundColor = AppChrome.backgroundColor
        #if DEBUG
        webView.isInspectable = true
        #endif
        #if os(iOS)
        webView.backgroundColor = AppChrome.backgroundColor
        webView.scrollView.backgroundColor = AppChrome.backgroundColor
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        #endif
        return webView
    }
}

final class WebSession: NSObject, WKScriptMessageHandler, WKNavigationDelegate, WKUIDelegate {
    var loadError: Binding<String?>
    weak var webView: WKWebView?
    var webRoot: URL?

    init(loadError: Binding<String?>) {
        self.loadError = loadError
    }

    func makeWebView() -> WKWebView {
        let webView = WebViewFactory.make(session: self)
        self.webView = webView
        if webRoot == nil {
            report("The writing room files are not in the app bundle. Build again so they can be copied in.")
        } else {
            webView.load(URLRequest(url: WebOrigin.startURL))
        }
        return webView
    }

    func detach(_ webView: WKWebView) {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: NativeBridge.messageName)
        webView.navigationDelegate = nil
        webView.uiDelegate = nil
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.name == NativeBridge.messageName else { return }
        guard let command = NativeBridge.parse(message.body) else { return }
        DispatchQueue.main.async {
            switch command {
            case .exportFile(let filename, let text, _):
                self.exportFile(filename: filename, text: text)
            case .importJSON:
                self.importJSON()
            case .setLook(let genre, let mode):
                ShellChrome.shared.apply(genre: genre, mode: mode, webView: self.webView)
            }
        }
    }

    func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if NavigationGuard.allow(navigationAction.request.url) {
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        clearError()
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        report("The writing room could not be opened.")
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        guard (error as NSError).code != NSURLErrorCancelled else { return }
        report("The writing room could not be opened.")
    }

    #if os(macOS)
    func webView(
        _ webView: WKWebView,
        runOpenPanelWith parameters: WKOpenPanelParameters,
        initiatedByFrame frame: WKFrameInfo,
        completionHandler: @escaping ([URL]?) -> Void
    ) {
        let panel = NSOpenPanel()
        panel.canChooseFiles = true
        panel.canChooseDirectories = parameters.allowsDirectories
        panel.allowsMultipleSelection = parameters.allowsMultipleSelection
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            completionHandler(response == .OK ? panel.urls : nil)
        }
        if let window = webView.window {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(panel.runModal())
        }
    }
    #endif

    private func exportFile(filename: String, text: String) {
        #if os(iOS)
        do {
            let url = try ExportedFileWriter.writeTemporary(filename: filename, text: text)
            let activity = UIActivityViewController(activityItems: [url], applicationActivities: nil)
            guard let presenter = topPresenter() else {
                presentNotice("The file could not be saved.")
                return
            }
            if let popover = activity.popoverPresentationController {
                popover.sourceView = presenter.view
                popover.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
                popover.permittedArrowDirections = []
            }
            presenter.present(activity, animated: true)
        } catch {
            presentNotice("The file could not be saved.")
        }
        #else
        let panel = NSSavePanel()
        panel.canCreateDirectories = true
        panel.nameFieldStringValue = filename
        panel.allowedContentTypes = [exportContentType(filename: filename)]
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            do {
                try Data(text.utf8).write(to: url, options: .atomic)
            } catch {
                self.presentNotice("The file could not be saved.")
            }
        }
        if let window = webView?.window {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(panel.runModal())
        }
        #endif
    }

    private func importJSON() {
        #if os(iOS)
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.json], asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        guard let presenter = topPresenter() else {
            presentNotice("The file could not be opened.")
            return
        }
        presenter.present(picker, animated: true)
        #else
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.json]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        let finish: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            self.readImport(url: url)
        }
        if let window = webView?.window {
            panel.beginSheetModal(for: window, completionHandler: finish)
        } else {
            finish(panel.runModal())
        }
        #endif
    }

    fileprivate func readImport(url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        do {
            let data = try Data(contentsOf: url)
            guard let text = String(data: data, encoding: .utf8) else {
                presentNotice("This file could not be read.")
                return
            }
            let name = url.lastPathComponent.isEmpty ? "comic-writing-room.json" : url.lastPathComponent
            let script = NativeBridge.importJavaScript(
                filename: name,
                base64: Data(text.utf8).base64EncodedString()
            )
            webView?.evaluateJavaScript(script) { _, error in
                if error != nil {
                    self.presentNotice("This file could not be read.")
                }
            }
        } catch {
            presentNotice("This file could not be read.")
        }
    }

    private func exportContentType(filename: String) -> UTType {
        let ext = PathParts.extensionOf(filename).lowercased()
        if ext == "json" { return .json }
        if ext == "md" { return UTType(filenameExtension: "md") ?? .plainText }
        if ext.isEmpty { return .json }
        return UTType(filenameExtension: ext) ?? .data
    }

    private func report(_ message: String) {
        DispatchQueue.main.async {
            self.loadError.wrappedValue = message
        }
    }

    private func clearError() {
        DispatchQueue.main.async {
            self.loadError.wrappedValue = nil
        }
    }

    private func presentNotice(_ message: String) {
        #if os(iOS)
        let alert = UIAlertController(title: "Comic Writing Room", message: message, preferredStyle: .alert)
        alert.addAction(UIAlertAction(title: "OK", style: .default))
        topPresenter()?.present(alert, animated: true)
        #else
        let alert = NSAlert()
        alert.messageText = "Comic Writing Room"
        alert.informativeText = message
        alert.addButton(withTitle: "OK")
        if let window = webView?.window {
            alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
        #endif
    }

    #if os(iOS)
    private func topPresenter() -> UIViewController? {
        let root = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
            .flatMap(\.windows)
            .first { $0.isKeyWindow }?
            .rootViewController
        return deepest(root)
    }

    private func deepest(_ controller: UIViewController?) -> UIViewController? {
        if let navigation = controller as? UINavigationController {
            return deepest(navigation.visibleViewController)
        }
        if let presented = controller?.presentedViewController {
            return deepest(presented)
        }
        return controller
    }
    #endif
}

#if os(iOS)
extension WebSession: UIDocumentPickerDelegate {
    func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        readImport(url: url)
    }
}
#endif
