//
//  DashboardViewModel.swift
//  MacCleaner
//

import Foundation
import Combine

@MainActor
class DashboardViewModel: ObservableObject {
    @Published var items: [CleanerItem] = [] {
        didSet { applyFilterAndSort() }
    }
    @Published var selection: Set<UUID> = []
    @Published var errorMessage: String? = nil
    @Published var isScanning: Bool = false
    @Published var isDeleting: Bool = false
    @Published var scannedItemCount: Int = 0
    @Published var scannedDataSize: Int64 = 0
    @Published var purgeStatusMessage: String? = nil
    @Published var logs: [String] = []
    @Published var includeHiddenFiles: Bool = false
    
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
        case large = "LARGE"
        case audio = "AUDIO"
        case video = "VIDEO"
        case docs = "DOCS"
    }
    @Published var currentFilter: FilterType = .all {
        didSet { applyFilterAndSort() }
    }
    
    // Sort State
    enum SortType: String, CaseIterable {
        case name = "NAME"
        case kind = "KIND"
        case dateModified = "DATE MODIFIED"
        case dateCreated = "DATE CREATED"
        case size = "SIZE"
    }
    @Published var currentSort: SortType = .size {
        didSet { applyFilterAndSort() }
    }
    
    @Published var filteredItems: [CleanerItem] = []
    
    private func applyFilterAndSort() {
        var result: [CleanerItem]
        switch currentFilter {
        case .all:
            result = items
        case .large:
            result = items.filter { $0.size >= 100 * 1024 * 1024 }
        case .audio:
            result = items.filter { ["mp3", "wav", "m4a", "flac"].contains($0.path.pathExtension.lowercased()) }
        case .video:
            result = items.filter { ["mp4", "mkv", "mov", "avi"].contains($0.path.pathExtension.lowercased()) }
        case .docs:
            result = items.filter { ["pdf", "doc", "docx", "txt", "rtf", "pages"].contains($0.path.pathExtension.lowercased()) }
        }
        
        switch currentSort {
        case .size:
            result.sort { $0.size > $1.size }
        case .name:
            result.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .kind:
            result.sort { $0.path.pathExtension.localizedStandardCompare($1.path.pathExtension) == .orderedAscending }
        case .dateModified:
            result.sort { $0.dateModified > $1.dateModified }
        case .dateCreated:
            result.sort { $0.dateCreated > $1.dateCreated }
        }
        
        filteredItems = result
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
        let includeHidden = includeHiddenFiles
        guard !folders.isEmpty else { return }
        
        isScanning = true
        scannedItemCount = 0
        scannedDataSize = 0
        appendLog("Initiating scan for sectors: \(folders.map { $0.lastPathComponent }.joined(separator: ", "))")
        
        // Performing the actual file listing on a background task to avoid blocking the main thread
        let scannedItems = await Task.detached(priority: .userInitiated) { [weak self] () -> [CleanerItem] in
            let fm = FileManager.default
            let keys: [URLResourceKey] = [.isRegularFileKey, .fileSizeKey, .localizedNameKey, .creationDateKey, .contentModificationDateKey]
            var foundItems: [CleanerItem] = []
            var localCount = 0
            var localSize: Int64 = 0
            
            var options: FileManager.DirectoryEnumerationOptions = [.skipsPackageDescendants]
            if !includeHidden {
                options.insert(.skipsHiddenFiles)
            }
            
            for folder in folders {
                guard let enumerator = fm.enumerator(
                    at: folder,
                    includingPropertiesForKeys: keys,
                    options: options,
                    errorHandler: nil
                ) else {
                    continue
                }
                
                while let fileURL = enumerator.nextObject() as? URL {
                    do {
                        let resourceValues = try fileURL.resourceValues(forKeys: Set(keys))
                        if resourceValues.isRegularFile ?? false {
                            let name = resourceValues.localizedName ?? fileURL.lastPathComponent
                            let size = Int64(resourceValues.fileSize ?? 0)
                            let dateCreated = resourceValues.creationDate ?? Date.distantPast
                            let dateModified = resourceValues.contentModificationDate ?? Date.distantPast
                            
                            let item = CleanerItem(name: name, size: size, path: fileURL, dateModified: dateModified, dateCreated: dateCreated)
                            foundItems.append(item)
                            
                            localCount += 1
                            localSize += size
                            
                            if localCount % 500 == 0 {
                                let c = localCount
                                let s = localSize
                                Task { @MainActor in
                                    self?.scannedItemCount = c
                                    self?.scannedDataSize = s
                                }
                            }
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
        
        isDeleting = true
        
        let deletedIDs = await Task.detached(priority: .userInitiated) { () -> (Set<UUID>, String?) in
            let fm = FileManager.default
            var successfullyDeleted = Set<UUID>()
            var lastError: String? = nil
            
            for item in itemsToClean {
                do {
                    try fm.removeItem(at: item.path)
                    successfullyDeleted.insert(item.id)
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
        self.isDeleting = false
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
        case flutterProjects = "FLUTTER PROJECTS"
        case dockerPrune = "DOCKER SYSTEM PRUNE"
        case nodeModules = "NODE_MODULES CLEANUP"
        case homebrewCache = "HOMEBREW CACHE"
        case userCaches = "USER CACHES"
        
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
        case .flutterProjects:
            command = "for dir in ~/Developer ~/Projects ~/Documents ~/Desktop; do [ -d \"$dir\" ] && find \"$dir\" -maxdepth 4 -name pubspec.yaml -exec dirname {} \\; ; done | xargs -I {} sh -c 'cd \"{}\" && (command -v flutter >/dev/null 2>&1 && flutter clean || rm -rf build .dart_tool)'"
        case .dockerPrune:
            command = "command -v docker >/dev/null 2>&1 && docker system prune -af --volumes || echo 'Docker CLI not found'"
        case .nodeModules:
            command = "for dir in ~/Developer ~/Projects ~/Documents ~/Desktop; do [ -d \"$dir\" ] && find \"$dir\" -maxdepth 4 -name node_modules -type d -prune -exec rm -rf {} + ; done"
        case .homebrewCache:
            command = "command -v brew >/dev/null 2>&1 && brew cleanup --prune=all || echo 'Homebrew not found'"
        case .userCaches:
            command = "rm -rf ~/Library/Caches/*"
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
