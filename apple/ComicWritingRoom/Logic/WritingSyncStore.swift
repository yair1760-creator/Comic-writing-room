import Foundation

/// Future iCloud sync. Nothing in the writing room calls this yet.
///
/// The page keeps its own copy in WKWebView localStorage under `WebOrigin`.
/// That stays the only store until a paid Apple Developer account is active.
///
/// TODO: When that enrollment is approved, add a CloudKit implementation of
/// `WritingSyncStore` and turn on the iCloud capability in Xcode.
/// Do not add iCloud, CloudKit, or ubiquity entitlements before that.
/// A free personal team cannot sign those entitlements, and this project
/// must keep building without them.
protocol WritingSyncStore {
    /// Latest remote snapshot, or nil when sync is not configured.
    func pull() async throws -> Data?
    /// Send a local snapshot. The stub records nothing.
    func push(_ data: Data) async throws
}

struct UnavailableWritingSyncStore: WritingSyncStore {
    func pull() async throws -> Data? { nil }

    func push(_ data: Data) async throws {
        // Local only. The bytes are ignored on purpose.
    }
}

/// The app holds this so the sync seam stays in the target.
/// `useLocalOnly()` is the whole behavior today.
final class WritingSyncRegistry {
    static let shared = WritingSyncRegistry()
    private(set) var store: WritingSyncStore = UnavailableWritingSyncStore()

    func useLocalOnly() {
        store = UnavailableWritingSyncStore()
    }
}
