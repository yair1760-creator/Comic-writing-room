import Foundation

enum NativeBridgeCommand: Equatable {
    case exportFile(filename: String, text: String, mime: String)
    case importJSON
    case setLook(genre: String, mode: String)
}

/// Messages exchanged with the page. The page still builds the JSON.
enum NativeBridge {
    static let messageName = "comicWritingRoom"

    static func parse(_ body: Any) -> NativeBridgeCommand? {
        guard let dict = dictionary(from: body) else { return nil }
        guard let action = dict["action"] as? String else { return nil }
        switch action {
        case "importJson":
            return .importJSON
        case "setLook":
            let genre = nonEmpty(dict["genre"] as? String) ?? "midnight"
            let mode = dict["mode"] as? String == "light" ? "light" : "dark"
            return .setLook(genre: genre, mode: mode)
        case "exportFile":
            guard let text = dict["text"] as? String else { return nil }
            let mime = nonEmpty(dict["mime"] as? String) ?? "application/octet-stream"
            let filename = FilenameSanitizer.sanitize(dict["filename"] as? String, mime: mime)
            return .exportFile(filename: filename, text: text, mime: mime)
        default:
            return nil
        }
    }

    /// Calls the page's existing import path. The text is base64 so quotes cannot break the script.
    static func importJavaScript(filename: String, base64: String) -> String {
        "window.__cwrNative && window.__cwrNative.deliverImport(\(jsStringLiteral(filename)), \(jsStringLiteral(base64)))"
    }

    static func jsStringLiteral(_ value: String) -> String {
        var out = "\""
        for scalar in value.unicodeScalars {
            switch scalar.value {
            case 0x5C:
                out += "\\\\"
            case 0x22:
                out += "\\\""
            case 0x0A:
                out += "\\n"
            case 0x0D:
                out += "\\r"
            case 0x2028:
                out += "\\u2028"
            case 0x2029:
                out += "\\u2029"
            case 0x00..<0x20:
                out += String(format: "\\u%04x", Int(scalar.value))
            default:
                out.unicodeScalars.append(scalar)
            }
        }
        out += "\""
        return out
    }

    private static func nonEmpty(_ value: String?) -> String? {
        guard let value, !value.isEmpty else { return nil }
        return value
    }

    /// WKWebView hands over an NSDictionary. Tests often pass a Swift string dictionary.
    /// Those two types do not cast to each other.
    private static func dictionary(from body: Any) -> [String: Any]? {
        if let dict = body as? [String: Any] {
            return dict
        }
        if let dict = body as? [String: String] {
            var converted: [String: Any] = [:]
            for (key, value) in dict {
                converted[key] = value
            }
            return converted
        }
        guard let object = body as? NSDictionary else { return nil }
        var converted: [String: Any] = [:]
        for key in object.allKeys {
            guard let key = key as? String else { continue }
            if let value = object[key] {
                converted[key] = value
            }
        }
        return converted
    }
}

enum FilenameSanitizer {
    static func sanitize(_ raw: String?, mime: String) -> String {
        let ext = preferredExtension(mime: mime)
        let fallback = "comic-writing-room.\(ext)"
        guard let raw else { return fallback }
        var name = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return fallback }
        name = PathParts.lastComponent(name)
        name = stripIllegal(name)
        if name.hasPrefix(".") {
            name = "backup" + name
        }
        if name.isEmpty || name == "." || name == ".." { return fallback }
        if PathParts.extensionOf(name).isEmpty {
            name += ".\(ext)"
        }
        if name.count > 80 {
            let extensionText = PathParts.extensionOf(name)
            let base = PathParts.droppingExtension(name)
            let room = max(1, 80 - (extensionText.isEmpty ? 0 : extensionText.count + 1))
            let trimmed = String(base.prefix(room))
            name = extensionText.isEmpty ? trimmed : trimmed + "." + extensionText
        }
        if name.isEmpty || name == "." || name == ".." { return fallback }
        return name
    }

    static func preferredExtension(mime: String) -> String {
        let mime = mime.lowercased()
        if mime == "text/markdown" || mime == "text/x-markdown" { return "md" }
        return "json"
    }

    private static func stripIllegal(_ name: String) -> String {
        let illegal = CharacterSet(charactersIn: "\\/:*?\"<>|")
        var cleaned = ""
        for scalar in name.unicodeScalars {
            if scalar.value == 0 || illegal.contains(scalar) || CharacterSet.controlCharacters.contains(scalar) {
                cleaned.append(" ")
            } else {
                cleaned.append(Character(scalar))
            }
        }
        while cleaned.contains("  ") {
            cleaned = cleaned.replacingOccurrences(of: "  ", with: " ")
        }
        return cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

enum ExportedFileWriter {
    /// Writes an export beside other temp files. The share sheet reads this URL.
    static func writeTemporary(filename: String, text: String, fileManager: FileManager = .default) throws -> URL {
        let folder = fileManager.temporaryDirectory
            .appendingPathComponent("ComicWritingRoom-\(UUID().uuidString)", isDirectory: true)
        try fileManager.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(filename)
        try Data(text.utf8).write(to: url, options: .atomic)
        return url
    }
}
