import Foundation

struct WebResource {
    var data: Data
    var mime: String
    var status: Int
}

/// Maps a `cwr://localhost/...` request onto a file inside the copied web root.
struct BundledWebRouter {
    var webRoot: URL

    func fileURL(for requestURL: URL) -> URL? {
        guard let scheme = requestURL.scheme?.lowercased(), scheme == WebOrigin.scheme else { return nil }
        guard let host = requestURL.host?.lowercased(), host == WebOrigin.host else { return nil }
        if requestURL.port != nil || requestURL.user != nil { return nil }

        var path = requestURL.path
        if let decoded = path.removingPercentEncoding {
            path = decoded
        }
        if path.contains("\0") || path.contains("\\") { return nil }
        if path.isEmpty || path == "/" {
            path = "/index.html"
        }
        if path.hasSuffix("/") {
            path += "index.html"
        }

        let relative = path.hasPrefix("/") ? String(path.dropFirst()) : path
        if relative.isEmpty { return nil }
        let parts = relative.split(separator: "/", omittingEmptySubsequences: false).map(String.init)
        if parts.contains(where: { $0.isEmpty || $0 == "." || $0 == ".." || $0 == "~" }) {
            return nil
        }

        var url = webRoot
        for part in parts {
            url.appendPathComponent(part)
        }

        let rootPath = slashTerminated(webRoot.resolvingSymlinksInPath().standardizedFileURL.path)
        let filePath = url.resolvingSymlinksInPath().standardizedFileURL.path
        guard filePath.hasPrefix(rootPath) else { return nil }
        return url
    }

    func resource(for requestURL: URL, fileManager: FileManager = .default) -> WebResource {
        guard let fileURL = fileURL(for: requestURL) else {
            return missing()
        }
        var isDirectory: ObjCBool = false
        guard fileManager.fileExists(atPath: fileURL.path, isDirectory: &isDirectory),
              !isDirectory.boolValue,
              let data = try? Data(contentsOf: fileURL) else {
            return missing()
        }
        return WebResource(data: data, mime: Self.mimeType(forPath: fileURL.path), status: 200)
    }

    static func mimeType(forPath path: String) -> String {
        let ext = PathParts.extensionOf(path).lowercased()
        switch ext {
        case "html", "htm":
            return "text/html; charset=utf-8"
        case "js":
            return "text/javascript; charset=utf-8"
        case "css":
            return "text/css; charset=utf-8"
        case "json":
            return "application/json"
        case "webmanifest":
            return "application/manifest+json"
        case "png":
            return "image/png"
        case "jpg", "jpeg":
            return "image/jpeg"
        case "gif":
            return "image/gif"
        case "webp":
            return "image/webp"
        case "svg":
            return "image/svg+xml"
        case "md":
            return "text/markdown; charset=utf-8"
        default:
            return "application/octet-stream"
        }
    }

    private func missing() -> WebResource {
        WebResource(data: Data("Not found\n".utf8), mime: "text/plain; charset=utf-8", status: 404)
    }

    private func slashTerminated(_ path: String) -> String {
        path.hasSuffix("/") ? path : path + "/"
    }
}

enum BundledWebLocator {
    /// The build script copies the website into `Web/` inside the app bundle.
    static func webRoot(bundle: Bundle = .main, fileManager: FileManager = .default) -> URL? {
        guard let resources = bundle.resourceURL else { return nil }
        let root = resources.appendingPathComponent("Web", isDirectory: true)
        let index = root.appendingPathComponent("index.html")
        guard fileManager.fileExists(atPath: index.path) else { return nil }
        return root
    }
}

enum PathParts {
    static func lastComponent(_ path: String) -> String {
        let parts = path.split(whereSeparator: { $0 == "/" || $0 == "\\" }).map(String.init)
        return parts.last ?? ""
    }

    static func extensionOf(_ name: String) -> String {
        guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return "" }
        let ext = name[name.index(after: dot)...]
        if ext.contains("/") || ext.contains("\\") { return "" }
        return String(ext)
    }

    static func droppingExtension(_ name: String) -> String {
        guard let dot = name.lastIndex(of: "."), dot != name.startIndex else { return name }
        return String(name[..<dot])
    }
}
