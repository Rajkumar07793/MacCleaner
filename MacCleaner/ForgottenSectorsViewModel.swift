import Foundation
import Combine
import AppKit

struct ForgottenFile: Identifiable {
    let id = UUID()
    let url: URL
    let size: Int64
    
    // Properties used for sorting
    let name: String
    let kind: String
    let dateModified: Date
    let dateCreated: Date
}

@MainActor
class ForgottenSectorsViewModel: ObservableObject {
    @Published var forgottenFiles: [ForgottenFile] = [] {
        didSet { sortFiles() }
    }
    @Published var selection: Set<UUID> = []
    @Published var isScanning = false
    @Published var isDeleting = false
    @Published var scannedItemCount: Int = 0
    @Published var scannedDataSize: Int64 = 0
    @Published var targetFolders: [URL] = []
    
    @Published var minimumSizeMB: Int = 50
    @Published var olderThanMonths: Int = 6
    @Published var includeHiddenFiles: Bool = false
    
    // Sort State
    enum SortType: String, CaseIterable {
        case name = "NAME"
        case kind = "KIND"
        case dateModified = "DATE MODIFIED"
        case dateCreated = "DATE CREATED"
        case size = "SIZE"
    }
    @Published var currentSort: SortType = .size {
        didSet { sortFiles() }
    }
    
    @Published var sortedFiles: [ForgottenFile] = []
    
    private func sortFiles() {
        var result = forgottenFiles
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
        sortedFiles = result
    }
    
    func addFolders(_ urls: [URL]) {
        for url in urls {
            if !targetFolders.contains(url) {
                targetFolders.append(url)
            }
        }
    }
    
    func scanForForgottenSectors() async {
        isScanning = true
        scannedItemCount = 0
        scannedDataSize = 0
        forgottenFiles = []
        selection = []
        
        let folders = targetFolders
        guard !folders.isEmpty else {
            isScanning = false
            return
        }
        
        let months = self.olderThanMonths
        let sizeThresholdMB = self.minimumSizeMB
        let includeHidden = self.includeHiddenFiles
        
        let files = await Task.detached(priority: .userInitiated) { [weak self] () -> [ForgottenFile] in
            let fm = FileManager.default
            var foundFiles: [ForgottenFile] = []
            var localCount = 0
            var localSize: Int64 = 0
            
            let thresholdDate = Calendar.current.date(byAdding: .month, value: -months, to: Date()) ?? Date()
            let sizeThreshold: Int64 = Int64(sizeThresholdMB) * 1024 * 1024
            
            var options: FileManager.DirectoryEnumerationOptions = [.skipsPackageDescendants]
            if !includeHidden {
                options.insert(.skipsHiddenFiles)
            }
            
            for folder in folders {
                if let enumerator = fm.enumerator(at: folder, includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey], options: options) {
                    
                    while let fileURL = enumerator.nextObject() as? URL {
                        guard let resourceValues = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey, .contentModificationDateKey]),
                              resourceValues.isRegularFile == true,
                              let size = resourceValues.fileSize, Int64(size) > sizeThreshold else {
                            continue
                        }
                        
                        let modDate = resourceValues.contentModificationDate ?? Date.distantPast
                        
                        if modDate < thresholdDate {
                            let name = fileURL.lastPathComponent
                            let kind = fileURL.pathExtension
                            let keys: [URLResourceKey] = [.creationDateKey]
                            let vals = try? fileURL.resourceValues(forKeys: Set(keys))
                            let cDate = vals?.creationDate ?? Date.distantPast
                            
                            foundFiles.append(ForgottenFile(url: fileURL, size: Int64(size), name: name, kind: kind, dateModified: modDate, dateCreated: cDate))
                        }
                        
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
            
            return foundFiles.sorted { $0.size > $1.size }
        }.value
        
        self.forgottenFiles = files
        self.isScanning = false
    }
    
    func deleteSelected() async {
        let itemsToDelete = forgottenFiles.filter { selection.contains($0.id) }
        guard !itemsToDelete.isEmpty else { return }
        
        isDeleting = true
        
        await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            for item in itemsToDelete {
                do {
                    try fm.removeItem(at: item.url)
                } catch {
                    print("Failed to remove: \(error)")
                }
            }
        }.value
        
        self.forgottenFiles.removeAll { selection.contains($0.id) }
        self.selection.removeAll()
        self.isDeleting = false
    }
}
