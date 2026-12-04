import Foundation
import WebKit

/// Serves the copied website on `cwr://localhost` and keeps localStorage on disk.
enum PersistentWebStore {
    static func make() -> WKWebsiteDataStore {
        let store = WKWebsiteDataStore(forIdentifier: WebOrigin.dataStoreIdentifier)
        if store.isPersistent {
            return store
        }
        // The default store is also written to disk. Never use an in-memory store.
        return .default()
    }
}

final class WebSchemeHandler: NSObject, WKURLSchemeHandler {
    private let router: BundledWebRouter
    private let lock = NSLock()
    private var stopped = Set<ObjectIdentifier>()

    init(webRoot: URL) {
        router = BundledWebRouter(webRoot: webRoot)
    }

    func webView(_ webView: WKWebView, start urlSchemeTask: WKURLSchemeTask) {
        let id = ObjectIdentifier(urlSchemeTask)
        guard let url = urlSchemeTask.request.url else {
            if !isStopped(id) {
                urlSchemeTask.didFailWithError(URLError(.badURL))
            }
            return
        }
        let resource = router.resource(for: url)
        guard !isStopped(id) else { return }
        guard let response = HTTPURLResponse(
            url: url,
            statusCode: resource.status,
            httpVersion: "HTTP/1.1",
            headerFields: [
                "Content-Type": resource.mime,
                "Content-Length": String(resource.data.count),
                "Cache-Control": "no-store"
            ]
        ) else {
            if !isStopped(id) {
                urlSchemeTask.didFailWithError(URLError(.badServerResponse))
            }
            return
        }
        guard !isStopped(id) else { return }
        urlSchemeTask.didReceive(response)
        guard !isStopped(id) else { return }
        urlSchemeTask.didReceive(resource.data)
        guard !isStopped(id) else { return }
        urlSchemeTask.didFinish()
    }

    func webView(_ webView: WKWebView, stop urlSchemeTask: WKURLSchemeTask) {
        lock.lock()
        stopped.insert(ObjectIdentifier(urlSchemeTask))
        lock.unlock()
    }

    private func isStopped(_ id: ObjectIdentifier) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        return stopped.contains(id)
    }
}
