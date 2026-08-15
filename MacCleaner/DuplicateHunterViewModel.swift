import Foundation
import CryptoKit
import Combine

struct DuplicateGroup: Identifiable {
    let id = UUID()
    let size: Int64
    let hash: String
    var files: [URL]
    
    // Properties used for sorting (derived from the first file)
    let name: String
    let kind: String
    let dateModified: Date
    let dateCreated: Date
}

@MainActor
class DuplicateHunterViewModel: ObservableObject {
    @Published var duplicateGroups: [DuplicateGroup] = [] {
        didSet { sortGroups() }
    }
    @Published var selection: Set<URL> = []
    @Published var isScanning = false
    @Published var isDeleting = false
    @Published var targetFolders: [URL] = []
    
    @Published var scannedItemCount: Int = 0
    @Published var scannedDataSize: Int64 = 0
    
    // Sort State
    enum SortType: String, CaseIterable {
        case name = "NAME"
        case kind = "KIND"
        case dateModified = "DATE MODIFIED"
        case dateCreated = "DATE CREATED"
        case size = "SIZE"
    }
    @Published var currentSort: SortType = .size {
        didSet { sortGroups() }
    }
    
    @Published var sortedGroups: [DuplicateGroup] = []
    
    private func sortGroups() {
        var result = duplicateGroups
        switch currentSort {
        case .size:
            result.sort { $0.size > $1.size }
        case .name:
            result.sort { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        case .kind:
            result.sort { $0.kind.localizedStandardCompare($1.kind) == .orderedAscending }
        case .dateModified:
            result.sort { $0.dateModified > $1.dateModified }
        case .dateCreated:
            result.sort { $0.dateCreated > $1.dateCreated }
        }
        sortedGroups = result
    }
    
    func addFolders(_ urls: [URL]) {
        for url in urls {
            if !targetFolders.contains(url) {
                targetFolders.append(url)
            }
        }
    }
    
    func scanForDuplicates() async {
        isScanning = true
        scannedItemCount = 0
        scannedDataSize = 0
        duplicateGroups = []
        selection = []
        
        let folders = targetFolders
        guard !folders.isEmpty else {
            isScanning = false
            return
        }
        
        let groups = await Task.detached(priority: .userInitiated) { [weak self] () -> [DuplicateGroup] in
            let fm = FileManager.default
            var sizeDict: [Int64: [URL]] = [:]
            var localCount = 0
            var localSize: Int64 = 0
            
            // 1. Group by size
            for folder in folders {
                if let enumerator = fm.enumerator(at: folder, includingPropertiesForKeys: [.fileSizeKey, .isRegularFileKey], options: [.skipsHiddenFiles, .skipsPackageDescendants]) {
                    while let fileURL = enumerator.nextObject() as? URL {
                        guard let resourceValues = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                              resourceValues.isRegularFile == true,
                              let size = resourceValues.fileSize, size > 0 else {
                            continue
                        }
                        sizeDict[Int64(size), default: []].append(fileURL)
                        
                        localCount += 1
                        localSize += Int64(size)
                        
                        if localCount % 500 == 0 {
                            let c = localCount
                            let s = localSize
                            Task { @MainActor in
                                self?.scannedItemCount = c
                                self?.scannedDataSize = s
                            }
                        }
                    }
                }
            }
            
            // 2. Hash files with same size to confirm duplicate
            var resultGroups: [DuplicateGroup] = []
            
            for (size, urls) in sizeDict where urls.count > 1 {
                var hashDict: [String: [URL]] = [:]
                
                for url in urls {
                    if let hash = DuplicateHunterViewModel.hashFile(url: url) {
                        hashDict[hash, default: []].append(url)
                    }
                }
                
                for (hash, duplicateUrls) in hashDict where duplicateUrls.count > 1 {
                    if let firstUrl = duplicateUrls.first {
                        let keys: [URLResourceKey] = [.creationDateKey, .contentModificationDateKey]
                        let vals = try? firstUrl.resourceValues(forKeys: Set(keys))
                        
                        let name = firstUrl.lastPathComponent
                        let kind = firstUrl.pathExtension
                        let cDate = vals?.creationDate ?? Date.distantPast
                        let mDate = vals?.contentModificationDate ?? Date.distantPast
                        
                        resultGroups.append(DuplicateGroup(size: size, hash: hash, files: duplicateUrls, name: name, kind: kind, dateModified: mDate, dateCreated: cDate))
                    }
                }
            }
            
            return resultGroups
        }.value
        
        self.duplicateGroups = groups
        self.isScanning = false
    }
    
    nonisolated private static func hashFile(url: URL) -> String? {
        do {
            let fileHandle = try FileHandle(forReadingFrom: url)
            defer { try? fileHandle.close() }
            
            // Just read the first 1MB for speed (heuristic for large files) or hash whole file if small
            let data = try fileHandle.read(upToCount: 1024 * 1024) ?? Data()
            let hash = SHA256.hash(data: data)
            return hash.compactMap { String(format: "%02x", $0) }.joined()
        } catch {
            return nil
        }
    }
    
    func deleteSelected() async {
        let itemsToDelete = Array(selection)
        guard !itemsToDelete.isEmpty else { return }
        
        isDeleting = true
        
        await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            for url in itemsToDelete {
                do {
                    try fm.removeItem(at: url)
                } catch {
                    print("Failed to delete \(url): \(error)")
                }
            }
        }.value
        
        // Remove deleted items from groups
        var updatedGroups = duplicateGroups
        for i in 0..<updatedGroups.count {
            updatedGroups[i].files.removeAll { selection.contains($0) }
        }
        
        self.duplicateGroups = updatedGroups.filter { $0.files.count > 1 }
        self.selection.removeAll()
        self.isDeleting = false
    }
    
    func smartSelect() {
        selection.removeAll()
        
        for group in duplicateGroups {
            // Sort files by creation date (oldest first)
            let sortedFiles = group.files.sorted { url1, url2 in
                let date1 = (try? url1.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantFuture
                let date2 = (try? url2.resourceValues(forKeys: [.creationDateKey]))?.creationDate ?? Date.distantFuture
                return date1 < date2
            }
            
            // Keep the oldest, select the rest
            if sortedFiles.count > 1 {
                for i in 1..<sortedFiles.count {
                    selection.insert(sortedFiles[i])
                }
            }
        }
    }
}
