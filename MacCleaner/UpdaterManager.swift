import Foundation
import AppKit
import Combine

#if canImport(Sparkle)
import Sparkle
#endif

/// Manages automatic updates via Sparkle when linked, with a lightweight appcast check fallback.
@MainActor
final class UpdaterManager: ObservableObject {
    static let appcastURL = URL(string: "https://github.com/Rajkumar07793/MacCleaner/releases/latest/download/appcast.xml")!
    static let releasesURL = URL(string: "https://github.com/Rajkumar07793/MacCleaner/releases/latest")!

    @Published private(set) var statusMessage: String? = nil
    @Published private(set) var isChecking: Bool = false

    #if canImport(Sparkle)
    private let updaterController: SPUStandardUpdaterController
    #endif

    init() {
        #if canImport(Sparkle)
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        #endif
    }

    func checkForUpdates() {
        #if canImport(Sparkle)
        updaterController.checkForUpdates(nil)
        #else
        Task { await checkAppcastFallback() }
        #endif
    }

    private func checkAppcastFallback() async {
        isChecking = true
        statusMessage = "Checking for updates..."
        defer { isChecking = false }

        let currentVersion = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        do {
            let (data, _) = try await URLSession.shared.data(from: Self.appcastURL)
            if let xml = String(data: data, encoding: .utf8),
               let latest = Self.extractShortVersion(from: xml),
               latest.compare(currentVersion, options: .numeric) == .orderedDescending {
                statusMessage = "Update v\(latest) available!"
                NSWorkspace.shared.open(Self.releasesURL)
            } else {
                statusMessage = "Up to date (v\(currentVersion))."
            }
        } catch {
            statusMessage = "v\(currentVersion) — Sparkle not linked."
        }
    }

    private static func extractShortVersion(from xml: String) -> String? {
        guard let range = xml.range(of: "sparkle:shortVersionString=\"") else { return nil }
        let after = xml[range.upperBound...]
        guard let end = after.firstIndex(of: "\"") else { return nil }
        return String(after[..<end])
    }
}
