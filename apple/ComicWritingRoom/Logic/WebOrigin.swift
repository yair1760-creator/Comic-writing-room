import Foundation

/// Stable address of the bundled writing room.
///
/// localStorage is partitioned by origin. The scheme, host, and data-store
/// identifier below must not change between launches, or the room opens empty.
enum WebOrigin {
    static let scheme = "cwr"
    static let host = "localhost"
    /// Same key the website uses. The page reads and writes it; Swift does not.
    static let storageKey = "comic-writing-room-v1"
    /// Passed to `WKWebsiteDataStore(forIdentifier:)`. A new value is a new disk store.
    static let dataStoreIdentifier = UUID(uuidString: "C0FFEE00-17A0-4C0A-8B17-C0C1C0000001")!

    static var origin: String { "\(scheme)://\(host)" }
    static var startURL: URL { URL(string: "\(origin)/index.html")! }

    static var persistence: WebPersistencePolicy {
        WebPersistencePolicy(
            scheme: scheme,
            host: host,
            dataStoreIdentifier: dataStoreIdentifier.uuidString,
            usesPersistentStore: true
        )
    }
}

/// Rules that keep WKWebView localStorage on disk under one origin.
struct WebPersistencePolicy: Equatable {
    var scheme: String
    var host: String
    var dataStoreIdentifier: String
    var usesPersistentStore: Bool

    var problems: [String] {
        var found: [String] = []
        let normalized = scheme.lowercased()
        if normalized.isEmpty || host.isEmpty {
            found.append("origin must stay stable")
        }
        // file, blob, and about are the protocols the page itself treats as unsafe.
        // http and https cannot be claimed with WKURLSchemeHandler.
        let blocked = ["file", "blob", "about", "http", "https"]
        if blocked.contains(normalized) {
            found.append("scheme cannot be \(normalized)")
        }
        if !usesPersistentStore {
            found.append("data store must persist localStorage")
        }
        if UUID(uuidString: dataStoreIdentifier) == nil {
            found.append("data store identifier must be a UUID")
        }
        return found
    }
}

enum NavigationGuard {
    /// Top-level navigations stay inside the bundled origin.
    static func allow(_ url: URL?) -> Bool {
        guard let url, let scheme = url.scheme?.lowercased() else { return false }
        if scheme == "about" { return true }
        guard scheme == WebOrigin.scheme, url.host?.lowercased() == WebOrigin.host else { return false }
        return url.port == nil && url.user == nil
    }
}
