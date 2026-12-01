import Foundation
import AppKit
import Combine

/// Checks and requests macOS Full Disk Access for deep non-sandboxed scanning.
@MainActor
final class PermissionsManager: ObservableObject {
    @Published private(set) var hasFullDiskAccess: Bool = false

    init() {
        refreshStatus()
    }

    func refreshStatus() {
        let protectedPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/com.apple.TCC/TCC.db")
        if FileManager.default.isReadableFile(atPath: protectedPath.path) {
            hasFullDiskAccess = true
            return
        }
        // Fallback probe for ~/Library/Safari (also TCC-protected on modern macOS)
        let safariPath = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Safari")
        hasFullDiskAccess = (try? FileManager.default.contentsOfDirectory(atPath: safariPath.path)) != nil
    }

    func openFullDiskAccessSettings() {
        if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles") {
            NSWorkspace.shared.open(url)
        }
    }
}
