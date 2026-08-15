import Foundation
import Combine
import AppKit

struct InstalledApp: Identifiable {
    let id = UUID()
    let name: String
    let path: URL
    let size: Int64
    let icon: NSImage
    let relatedPaths: [URL]
    
    // Properties used for sorting
    let kind: String
    let dateModified: Date
    let dateCreated: Date
}

@MainActor
class AppUninstallerViewModel: ObservableObject {
    @Published var apps: [InstalledApp] = [] {
        didSet { sortApps() }
    }
    @Published var isScanning = false
    @Published var isDeleting = false
    @Published var selection: Set<UUID> = []
    
    // Sort State
    enum SortType: String, CaseIterable {
        case name = "NAME"
        case kind = "KIND"
        case dateModified = "DATE MODIFIED"
        case dateCreated = "DATE CREATED"
        case size = "SIZE"
    }
    @Published var currentSort: SortType = .size {
        didSet { sortApps() }
    }
    
    @Published var sortedApps: [InstalledApp] = []
    
    private func sortApps() {
        var result = apps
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
        sortedApps = result
    }
    
    func scanApps() async {
        isScanning = true
        apps = []
        selection = []
        
        let appPaths = await Task.detached(priority: .userInitiated) { () -> [InstalledApp] in
            let fm = FileManager.default
            let urlsToScan = [
                URL(fileURLWithPath: "/Applications"),
                URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Applications")
            ]
            
            var foundApps: [InstalledApp] = []
            
            for url in urlsToScan {
                guard let enumerator = fm.enumerator(at: url, includingPropertiesForKeys: [.isApplicationKey], options: [.skipsPackageDescendants, .skipsHiddenFiles]) else { continue }
                
                while let fileURL = enumerator.nextObject() as? URL {
                    if fileURL.pathExtension == "app" {
                        let name = fileURL.deletingPathExtension().lastPathComponent
                        let icon = NSWorkspace.shared.icon(forFile: fileURL.path)
                        let bundle = Bundle(url: fileURL)
                        let bundleID = bundle?.bundleIdentifier
                        let kind = "Application"
                        
                        let keys: [URLResourceKey] = [.creationDateKey, .contentModificationDateKey]
                        let vals = try? fileURL.resourceValues(forKeys: Set(keys))
                        let dateCreated = vals?.creationDate ?? Date.distantPast
                        let dateModified = vals?.contentModificationDate ?? Date.distantPast
                        
                        var relatedPaths: [URL] = []
                        let library = URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library")
                        
                        if let bid = bundleID {
                            let pref = library.appendingPathComponent("Preferences").appendingPathComponent("\(bid).plist")
                            if fm.fileExists(atPath: pref.path) { relatedPaths.append(pref) }
                            
                            let cache = library.appendingPathComponent("Caches").appendingPathComponent(bid)
                            if fm.fileExists(atPath: cache.path) { relatedPaths.append(cache) }
                            
                            let appSupport = library.appendingPathComponent("Application Support").appendingPathComponent(bid)
                            if fm.fileExists(atPath: appSupport.path) { relatedPaths.append(appSupport) }
                        }
                        
                        let cacheName = library.appendingPathComponent("Caches").appendingPathComponent(name)
                        if fm.fileExists(atPath: cacheName.path) {
                            if !relatedPaths.contains(cacheName) { relatedPaths.append(cacheName) }
                        }
                        
                        let appSupportName = library.appendingPathComponent("Application Support").appendingPathComponent(name)
                        if fm.fileExists(atPath: appSupportName.path) {
                            if !relatedPaths.contains(appSupportName) { relatedPaths.append(appSupportName) }
                        }
                        
                        // Recursive size calculation (can be slow, but necessary for apps)
                        var totalSize: Int64 = 0
                        
                        let allPathsToSize = [fileURL] + relatedPaths
                        for path in allPathsToSize {
                            if let dirEnumerator = fm.enumerator(at: path, includingPropertiesForKeys: [.fileSizeKey]) {
                                while let innerURL = dirEnumerator.nextObject() as? URL {
                                    if let innerSize = (try? innerURL.resourceValues(forKeys: [.fileSizeKey]))?.fileSize {
                                        totalSize += Int64(innerSize)
                                    }
                                }
                            } else if let size = (try? fm.attributesOfItem(atPath: path.path)[.size] as? Int64) {
                                totalSize += size
                            }
                        }
                        
                        foundApps.append(InstalledApp(name: name, path: fileURL, size: totalSize, icon: icon, relatedPaths: relatedPaths, kind: kind, dateModified: dateModified, dateCreated: dateCreated))
                    }
                }
            }
            
            return foundApps.sorted { $0.size > $1.size }
        }.value
        
        self.apps = appPaths
        self.isScanning = false
    }
    
    func uninstallSelected() async {
        let appsToDelete = apps.filter { selection.contains($0.id) }
        guard !appsToDelete.isEmpty else { return }
        
        isDeleting = true
        
        await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            for app in appsToDelete {
                let allPaths = app.relatedPaths + [app.path]
                for url in allPaths {
                    do {
                        try fm.removeItem(at: url)
                    } catch {
                        print("Failed to remove \(url): \(error)")
                    }
                }
            }
        }.value
        
        self.apps.removeAll { selection.contains($0.id) }
        self.selection.removeAll()
        self.isDeleting = false
    }
}
