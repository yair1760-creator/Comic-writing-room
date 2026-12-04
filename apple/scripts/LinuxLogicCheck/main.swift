import Foundation
#if os(Linux)
import Glibc
#else
import Darwin
#endif

@main
enum LinuxLogicCheck {
    static func main() async {
        var failed = 0
        func check(_ condition: Bool, _ message: String) {
            if !condition {
                failed += 1
                fputs("FAIL \(message)\n", stderr)
            }
        }

        check(WebOrigin.origin == "cwr://localhost", "origin")
        check(WebOrigin.startURL.absoluteString == "cwr://localhost/index.html", "start url")
        check(WebOrigin.storageKey == "comic-writing-room-v1", "storage key")
        check(WebOrigin.dataStoreIdentifier.uuidString == "C0FFEE00-17A0-4C0A-8B17-C0C1C0000001", "store id")
        check(WebOrigin.persistence.problems.isEmpty, "production policy")

        var policy = WebOrigin.persistence
        policy.usesPersistentStore = false
        check(policy.problems.contains("data store must persist localStorage"), "non-persistent store")
        policy = WebOrigin.persistence
        policy.scheme = "file"
        check(policy.problems.contains("scheme cannot be file"), "file scheme")
        policy.scheme = "https"
        check(policy.problems.contains("scheme cannot be https"), "https scheme")

        check(NavigationGuard.allow(WebOrigin.startURL), "allow start")
        check(NavigationGuard.allow(URL(string: "about:blank")), "allow about")
        check(!NavigationGuard.allow(nil), "deny nil")
        check(!NavigationGuard.allow(URL(string: "https://example.com/")), "deny https")
        check(!NavigationGuard.allow(URL(string: "cwr://localhost:9/index.html")), "deny port")

        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("cwr-linux-\(UUID().uuidString)", isDirectory: true)
        let index = root.appendingPathComponent("index.html")
        let icon = root.appendingPathComponent("icons").appendingPathComponent("icon-192.png")
        do {
            try FileManager.default.createDirectory(at: icon.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data("<title>Comic Writing Room</title>".utf8).write(to: index)
            try Data("png".utf8).write(to: icon)
        } catch {
            fputs("FAIL setup \(error)\n", stderr)
            exit(1)
        }
        let router = BundledWebRouter(webRoot: root)
        let page = router.resource(for: URL(string: "cwr://localhost/")!)
        check(page.status == 200, "index status")
        check(page.mime == "text/html; charset=utf-8", "index mime")
        check(String(data: page.data, encoding: .utf8) == "<title>Comic Writing Room</title>", "index bytes")
        check(router.resource(for: URL(string: "cwr://localhost/missing.html")!).status == 404, "missing")
        check(router.fileURL(for: URL(string: "https://example.com/index.html")!) == nil, "other scheme")
        check(router.fileURL(for: URL(string: "cwr://other/index.html")!) == nil, "other host")
        if let escaped = router.fileURL(for: URL(string: "cwr://localhost/%2e%2e/index.html")!) {
            let rootPath = root.resolvingSymlinksInPath().standardizedFileURL.path
            let filePath = escaped.resolvingSymlinksInPath().standardizedFileURL.path
            check(filePath.hasPrefix(rootPath + "/"), "traversal stayed inside")
        }
        check(BundledWebRouter.mimeType(forPath: "manifest.webmanifest") == "application/manifest+json", "manifest mime")

        check(NativeBridge.parse(["action": "importJson"]) == .importJSON, "import command")
        check(
            NativeBridge.parse([
                "action": "exportFile",
                "filename": "notes.json",
                "text": "{}",
                "mime": "application/json"
            ]) == .exportFile(filename: "notes.json", text: "{}", mime: "application/json"),
            "export command"
        )
        check(NativeBridge.parse(["action": "exportFile"]) == nil, "export needs text")
        check(NativeBridge.jsStringLiteral("say \"hi\"\n") == "\"say \\\"hi\\\"\\n\"", "js literal")
        check(
            NativeBridge.importJavaScript(filename: "backup.json", base64: "e30=")
                == "window.__cwrNative && window.__cwrNative.deliverImport(\"backup.json\", \"e30=\")",
            "import script"
        )
        check(FilenameSanitizer.sanitize(nil, mime: "application/json") == "comic-writing-room.json", "default json name")
        check(FilenameSanitizer.sanitize("  ", mime: "text/markdown") == "comic-writing-room.md", "default md name")
        check(FilenameSanitizer.sanitize("../secret.json", mime: "application/json") == "secret.json", "drop directories")
        check(FilenameSanitizer.sanitize(".hidden.json", mime: "application/json") == "backup.hidden.json", "hidden name")
        check(FilenameSanitizer.sanitize("bad:name.json", mime: "application/json") == "bad name.json", "colon")
        let longName = FilenameSanitizer.sanitize(String(repeating: "a", count: 200) + ".json", mime: "application/json")
        check(longName.count <= 80 && longName.hasSuffix(".json"), "long name")

        do {
            let exported = try ExportedFileWriter.writeTemporary(filename: "backup.json", text: "{}")
            let body = try String(contentsOf: exported, encoding: .utf8)
            check(exported.lastPathComponent == "backup.json" && body == "{}", "temp export")
        } catch {
            check(false, "temp export threw")
        }

        let registry = WritingSyncRegistry()
        registry.useLocalOnly()
        do {
            let pulled = try await registry.store.pull()
            check(pulled == nil, "sync pull")
            try await registry.store.push(Data([0x7B, 0x7D]))
            check(try await registry.store.pull() == nil, "sync stays empty")
        } catch {
            check(false, "sync threw")
        }

        if failed > 0 {
            fputs("\(failed) failed\n", stderr)
            exit(1)
        }
        fputs("linux logic checks passed\n", stdout)
    }
}
