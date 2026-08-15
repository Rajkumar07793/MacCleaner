//
//  DashboardViewModel.swift
//  MacCleaner
//

import Foundation
import Combine

@MainActor
class DashboardViewModel: ObservableObject {
    @Published var items: [CleanerItem] = []
    @Published var selection: Set<UUID> = []
    @Published var errorMessage: String? = nil
    @Published var isScanning: Bool = false
    @Published var purgeStatusMessage: String? = nil
    @Published var logs: [String] = []
    
    func appendLog(_ message: String) {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss.SSS"
        let timestamp = formatter.string(from: Date())
        logs.append("[\(timestamp)] \(message)")
    }
    
    // Target Readout
    @Published private(set) var targetFolders: [URL] = []
    
    // HUD Stats
    @Published var totalVolumeCapacity: Int64 = 0
    @Published var availableVolumeCapacity: Int64 = 0
    
    // Filter State
    enum FilterType: String, CaseIterable {
        case all = "ALL"
        case audio = "AUDIO"
        case video = "VIDEO"
        case docs = "DOCS"
    }
    @Published var currentFilter: FilterType = .all
    
    var filteredItems: [CleanerItem] {
        switch currentFilter {
        case .all:
            return items
        case .audio:
            let exts = ["mp3", "wav", "m4a", "flac", "aac"]
            return items.filter { exts.contains($0.path.pathExtension.lowercased()) }
        case .video:
            let exts = ["mp4", "mov", "avi", "mkv", "flv"]
            return items.filter { exts.contains($0.path.pathExtension.lowercased()) }
        case .docs:
            let exts = ["pdf", "doc", "docx", "txt", "rtf", "xls", "xlsx", "csv"]
            return items.filter { exts.contains($0.path.pathExtension.lowercased()) }
        }
    }
    
    init() {
        updateDiskStats()
    }
    
    func updateDiskStats() {
        let paths = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)
        if let documentDirectory = paths.first {
            do {
                let values = try documentDirectory.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityKey])
                if let total = values.volumeTotalCapacity, let free = values.volumeAvailableCapacity {
                    self.totalVolumeCapacity = Int64(total)
                    self.availableVolumeCapacity = Int64(free)
                }
            } catch {
                print("Error reading disk stats: \(error)")
            }
        }
    }
    
    func addFolders(_ urls: [URL]) {
        for url in urls {
            if !targetFolders.contains(url) {
                targetFolders.append(url)
            }
        }
    }
    
    func startScan() async {
        // Clear previous state
        items = []
        selection = []
        errorMessage = nil
        
        let folders = targetFolders
        guard !folders.isEmpty else { return }
        
        isScanning = true
        appendLog("Initiating scan for sectors: \(folders.map { $0.lastPathComponent }.joined(separator: ", "))")
        
        // Performing the actual file listing on a background task to avoid blocking the main thread
        let scannedItems = await Task.detached(priority: .userInitiated) { () -> [CleanerItem] in
            let fm = FileManager.default
            let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .localizedNameKey]
            var foundItems: [CleanerItem] = []
            
            for folder in folders {
                guard let enumerator = fm.enumerator(
                    at: folder,
                    includingPropertiesForKeys: keys,
                    options: [.skipsHiddenFiles, .skipsPackageDescendants],
                    errorHandler: nil
                ) else {
                    continue
                }
                
                for case let fileURL as URL in enumerator {
                    do {
                        let resourceValues = try fileURL.resourceValues(forKeys: Set(keys))
                        if resourceValues.isRegularFile ?? false {
                            let name = resourceValues.localizedName ?? fileURL.lastPathComponent
                            let size = Int64(resourceValues.fileSize ?? 0)
                            
                            let item = CleanerItem(name: name, size: size, path: fileURL)
                            foundItems.append(item)
                        }
                    } catch {
                        // Ignore individual file errors and continue
                        print("Error reading file resources: \(error)")
                    }
                }
            }
            
            // Sort by size descending
            foundItems.sort { $0.size > $1.size }
            return foundItems
        }.value
        
        self.items = scannedItems
        self.isScanning = false
        appendLog("Scan complete. Found \(items.count) items.")
        self.updateDiskStats()
    }
    
    func cleanSelected() async {
        errorMessage = nil
        let itemsToClean = items.filter { selection.contains($0.id) }
        
        appendLog("Purging \(itemsToClean.count) items...")
        
        guard !itemsToClean.isEmpty else { return }
        
        let deletedIDs = await Task.detached(priority: .userInitiated) { () -> (Set<UUID>, String?) in
            let fm = FileManager.default
            var successfullyDeleted = Set<UUID>()
            var lastError: String? = nil
            
            for item in itemsToClean {
                do {
                    try fm.removeItem(at: item.path)
                    successfullyDeleted.insert(item.id)
                    // Note: Append log requires access to MainActor, calling directly here is not safe.
                } catch {
                    lastError = error.localizedDescription
                }
            }
            return (successfullyDeleted, lastError)
        }.value
        
        // Update UI state
        self.items.removeAll { deletedIDs.0.contains($0.id) }
        self.selection.subtract(deletedIDs.0)
        
        if let errorText = deletedIDs.1 {
            self.errorMessage = errorText
            appendLog("Error during purge: \(errorText)")
        }
        
        self.selection = []
        appendLog("Purge complete.")
        
        self.updateDiskStats()
    }
    
    enum PurgeProtocol: String, CaseIterable, Identifiable {
        case xcodeDerivedData = "XCODE DERIVED DATA"
        case xcodeSimulators = "XCODE SIMULATORS"
        case iosDeviceSupport = "IOS DEVICE SUPPORT"
        case gradleCache = "GRADLE CACHES"
        case npmCache = "NPM CACHES"
        case cocoapodsCache = "COCOAPODS CACHE"
        case antigravityLeftovers = "ANTIGRAVITY LEFTOVERS"
        case flutterProjects = "FLUTTER PROJECTS"
        
        var id: String { self.rawValue }
    }
    
    func runSystemPurge(_ purge: PurgeProtocol) async {
        let command: String
        switch purge {
        case .xcodeDerivedData:
            command = "rm -rf ~/Library/Developer/Xcode/DerivedData/*"
        case .xcodeSimulators:
            command = "xcrun simctl delete unavailable"
        case .iosDeviceSupport:
            command = "rm -rf ~/Library/Developer/Xcode/iOS\\ DeviceSupport/*"
        case .gradleCache:
            command = "rm -rf ~/.gradle/caches/ ~/.gradle/daemon/ ~/.gradle/wrapper/dists/"
        case .npmCache:
            command = "npm cache clean --force || rm -rf ~/.npm"
        case .cocoapodsCache:
            command = "pod cache clean --all || rm -rf ~/Library/Caches/CocoaPods"
        case .antigravityLeftovers:
            command = "rm -rf ~/.antigravity ~/.gemini ~/.antigravity-ide"
        case .flutterProjects:
            command = "find ~/Desktop/Raj/Flutter\\ projects -name pubspec.yaml -exec dirname {} \\; | xargs -I {} sh -c 'cd \"{}\" && flutter clean'"
        }
        
        appendLog("Executing protocol: \(purge.rawValue)")
        
        await Task.detached(priority: .userInitiated) {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/bin/zsh")
            process.arguments = ["-lc", command]
            
            let pipe = Pipe()
            process.standardOutput = pipe
            process.standardError = pipe
            
            let outHandle = pipe.fileHandleForReading
            outHandle.readabilityHandler = { handle in
                let data = handle.availableData
                if !data.isEmpty, let str = String(data: data, encoding: .utf8) {
                    DispatchQueue.main.async {
                        for line in str.components(separatedBy: .newlines).filter({ !$0.isEmpty }) {
                            self.appendLog(line)
                        }
                    }
                }
            }
            
            do {
                try process.run()
                process.waitUntilExit()
            } catch {
                DispatchQueue.main.async {
                    self.appendLog("PROCESS ERROR: \(error.localizedDescription)")
                }
            }
            
            outHandle.readabilityHandler = nil
            DispatchQueue.main.async {
                self.appendLog("Protocol \(purge.rawValue) complete.")
            }
        }.value
        
        self.updateDiskStats()
    }
}
