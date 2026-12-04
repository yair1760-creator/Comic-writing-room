import XCTest
@testable import ComicWritingRoom

final class LogicTests: XCTestCase {
    func testOriginStaysStable() {
        XCTAssertEqual(WebOrigin.scheme, "cwr")
        XCTAssertEqual(WebOrigin.host, "localhost")
        XCTAssertEqual(WebOrigin.origin, "cwr://localhost")
        XCTAssertEqual(WebOrigin.startURL.absoluteString, "cwr://localhost/index.html")
        XCTAssertEqual(WebOrigin.storageKey, "comic-writing-room-v1")
        XCTAssertEqual(WebOrigin.dataStoreIdentifier.uuidString, "C0FFEE00-17A0-4C0A-8B17-C0C1C0000001")
        XCTAssertEqual(WebOrigin.persistence.problems, [])
    }

    func testPersistencePolicyRejectsUnsafeStores() {
        var policy = WebOrigin.persistence
        policy.usesPersistentStore = false
        XCTAssertTrue(policy.problems.contains("data store must persist localStorage"))

        policy = WebOrigin.persistence
        policy.scheme = "file"
        XCTAssertTrue(policy.problems.contains("scheme cannot be file"))

        policy = WebOrigin.persistence
        policy.scheme = "https"
        XCTAssertTrue(policy.problems.contains("scheme cannot be https"))

        policy = WebOrigin.persistence
        policy.dataStoreIdentifier = "not-a-uuid"
        XCTAssertTrue(policy.problems.contains("data store identifier must be a UUID"))
    }

    func testNavigationStaysOnTheBundledOrigin() {
        XCTAssertTrue(NavigationGuard.allow(WebOrigin.startURL))
        XCTAssertTrue(NavigationGuard.allow(URL(string: "about:blank")))
        XCTAssertFalse(NavigationGuard.allow(nil))
        XCTAssertFalse(NavigationGuard.allow(URL(string: "https://example.com/index.html")))
        XCTAssertFalse(NavigationGuard.allow(URL(string: "file:///index.html")))
        XCTAssertFalse(NavigationGuard.allow(URL(string: "cwr://localhost:8443/index.html")))
    }

    func testRouterServesFilesInsideTheWebRoot() throws {
        let root = try makeWebRoot([
            "index.html": "<title>Comic Writing Room</title>",
            "icons/icon-192.png": "png"
        ])
        let router = BundledWebRouter(webRoot: root)
        let index = try XCTUnwrap(router.fileURL(for: URL(string: "cwr://localhost/index.html")!))
        XCTAssertEqual(index.lastPathComponent, "index.html")
        let home = try XCTUnwrap(router.fileURL(for: URL(string: "cwr://localhost/")!))
        XCTAssertEqual(home.lastPathComponent, "index.html")
        let icon = try XCTUnwrap(router.fileURL(for: URL(string: "cwr://localhost/icons/icon-192.png")!))
        XCTAssertEqual(icon.lastPathComponent, "icon-192.png")

        let page = router.resource(for: URL(string: "cwr://localhost/index.html")!)
        XCTAssertEqual(page.status, 200)
        XCTAssertEqual(page.mime, "text/html; charset=utf-8")
        XCTAssertEqual(String(data: page.data, encoding: .utf8), "<title>Comic Writing Room</title>")

        let missing = router.resource(for: URL(string: "cwr://localhost/missing.html")!)
        XCTAssertEqual(missing.status, 404)
    }

    func testRouterRejectsOtherOriginsAndEscapes() throws {
        let root = try makeWebRoot(["index.html": "ok"])
        let router = BundledWebRouter(webRoot: root)
        let blocked = [
            "https://example.com/index.html",
            "file:///index.html",
            "cwr://other/index.html",
            "cwr://localhost:9/index.html"
        ]
        for sample in blocked {
            XCTAssertNil(router.fileURL(for: URL(string: sample)!), sample)
        }

        let traversals = [
            "cwr://localhost/../index.html",
            "cwr://localhost/icons/../../index.html",
            "cwr://localhost/%2e%2e/index.html",
            "cwr://localhost/foo/%2e%2e/%2e%2e/secret"
        ]
        let rootPath = root.resolvingSymlinksInPath().standardizedFileURL.path
        for sample in traversals {
            guard let url = URL(string: sample) else {
                XCTFail(sample)
                continue
            }
            if let file = router.fileURL(for: url) {
                let filePath = file.resolvingSymlinksInPath().standardizedFileURL.path
                XCTAssertTrue(filePath.hasPrefix(rootPath + "/") || filePath == rootPath, sample)
                XCTAssertFalse(filePath.contains(".."), sample)
            }
        }
    }

    func testMimeTypes() {
        XCTAssertEqual(BundledWebRouter.mimeType(forPath: "app.js"), "text/javascript; charset=utf-8")
        XCTAssertEqual(BundledWebRouter.mimeType(forPath: "manifest.webmanifest"), "application/manifest+json")
        XCTAssertEqual(BundledWebRouter.mimeType(forPath: "icons/icon-512.png"), "image/png")
        XCTAssertEqual(BundledWebRouter.mimeType(forPath: "note.bin"), "application/octet-stream")
    }

    func testBridgeParsesExportAndImport() {
        XCTAssertEqual(NativeBridge.parse(["action": "importJson"]), .importJSON)
        XCTAssertEqual(
            NativeBridge.parse([
                "action": "exportFile",
                "filename": "notes.json",
                "text": "{}",
                "mime": "application/json"
            ]),
            .exportFile(filename: "notes.json", text: "{}", mime: "application/json")
        )
        XCTAssertNil(NativeBridge.parse(["action": "exportFile"]))
        XCTAssertNil(NativeBridge.parse(["action": "unknown", "text": "{}"]))
        XCTAssertNil(NativeBridge.parse("exportFile"))
    }

    func testJavaScriptLiteralIsQuoted() {
        XCTAssertEqual(NativeBridge.jsStringLiteral("say \"hi\"\n"), "\"say \\\"hi\\\"\\n\"")
        let script = NativeBridge.importJavaScript(filename: "backup.json", base64: "e30=")
        XCTAssertEqual(
            script,
            "window.__cwrNative && window.__cwrNative.deliverImport(\"backup.json\", \"e30=\")"
        )
    }

    func testFilenamesCannotEscapeTheSaveFolder() {
        XCTAssertEqual(FilenameSanitizer.sanitize(nil, mime: "application/json"), "comic-writing-room.json")
        XCTAssertEqual(FilenameSanitizer.sanitize("  ", mime: "text/markdown"), "comic-writing-room.md")
        XCTAssertEqual(FilenameSanitizer.sanitize("../secret.json", mime: "application/json"), "secret.json")
        XCTAssertEqual(FilenameSanitizer.sanitize("folder/backup.json", mime: "application/json"), "backup.json")
        XCTAssertEqual(FilenameSanitizer.sanitize(".hidden.json", mime: "application/json"), "backup.hidden.json")
        XCTAssertEqual(FilenameSanitizer.sanitize("bad:name.json", mime: "application/json"), "bad name.json")
        XCTAssertEqual(FilenameSanitizer.sanitize("notes", mime: "text/markdown"), "notes.md")
        let long = String(repeating: "a", count: 200) + ".json"
        let sanitized = FilenameSanitizer.sanitize(long, mime: "application/json")
        XCTAssertLessThanOrEqual(sanitized.count, 80)
        XCTAssertTrue(sanitized.hasSuffix(".json"))
    }

    func testTemporaryExportWritesTheText() throws {
        let url = try ExportedFileWriter.writeTemporary(filename: "backup.json", text: "{}")
        XCTAssertEqual(url.lastPathComponent, "backup.json")
        XCTAssertEqual(try String(contentsOf: url, encoding: .utf8), "{}")
    }

    func testSyncStubIsLocalOnly() async throws {
        let registry = WritingSyncRegistry()
        registry.useLocalOnly()
        let pulled = try await registry.store.pull()
        XCTAssertNil(pulled)
        try await registry.store.push(Data([0x7B, 0x7D]))
        XCTAssertNil(try await registry.store.pull())
    }

    private func makeWebRoot(_ files: [String: String]) throws -> URL {
        let root = FileManager.default.temporaryDirectory
            .appendingPathComponent("cwr-web-\(UUID().uuidString)", isDirectory: true)
        for (relative, contents) in files {
            let url = root.appendingPathComponent(relative)
            try FileManager.default.createDirectory(
                at: url.deletingLastPathComponent(),
                withIntermediateDirectories: true
            )
            try Data(contents.utf8).write(to: url)
        }
        return root
    }
}
