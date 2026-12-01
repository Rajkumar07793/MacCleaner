import Foundation
import Combine

struct OrganizedFilePlan: Identifiable {
    let id = UUID()
    let sourceURL: URL
    let category: FileCategory
    let destinationFolder: URL
    let size: Int64

    var fileName: String { sourceURL.lastPathComponent }
}

enum FileCategory: String, CaseIterable {
    case images = "Images"
    case documents = "Documents"
    case archives = "Archives"
    case media = "Media"
    case codeAndData = "Code & Data"
    case other = "Other"

    static func classify(extension ext: String) -> FileCategory {
        switch ext.lowercased() {
        case "png", "jpg", "jpeg", "gif", "webp", "heic", "svg", "tiff":
            return .images
        case "pdf", "doc", "docx", "txt", "md", "csv", "xlsx", "xls", "pptx", "pages", "rtf":
            return .documents
        case "zip", "tar", "gz", "tgz", "rar", "7z", "dmg", "pkg", "iso":
            return .archives
        case "mp4", "mov", "mkv", "avi", "webm", "mp3", "wav", "m4a", "flac", "aac":
            return .media
        case "swift", "py", "js", "ts", "tsx", "jsx", "json", "yaml", "yml", "xml", "sql", "sh", "html", "css":
            return .codeAndData
        default:
            return .other
        }
    }
}

@MainActor
final class SmartOrganizerViewModel: ObservableObject {
    @Published var targetFolder: URL
    @Published var plans: [OrganizedFilePlan] = []
    @Published var selection: Set<UUID> = []
    @Published var isScanning = false
    @Published var isOrganizing = false
    @Published var statusMessage: String? = nil

    init() {
        self.targetFolder = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
            ?? FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Downloads")
    }

    func scanFolder() async {
        isScanning = true
        statusMessage = nil
        plans = []
        selection = []

        let folder = targetFolder
        let result: [OrganizedFilePlan] = await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            guard let contents = try? fm.contentsOfDirectory(
                at: folder,
                includingPropertiesForKeys: [.isRegularFileKey, .fileSizeKey],
                options: [.skipsHiddenFiles]
            ) else {
                return []
            }

            var collected: [OrganizedFilePlan] = []
            for url in contents {
                guard let values = try? url.resourceValues(forKeys: [.isRegularFileKey, .fileSizeKey]),
                      values.isRegularFile == true else { continue }
                let category = FileCategory.classify(extension: url.pathExtension)
                let destFolder = folder.appendingPathComponent(category.rawValue, isDirectory: true)
                let size = Int64(values.fileSize ?? 0)
                collected.append(OrganizedFilePlan(
                    sourceURL: url,
                    category: category,
                    destinationFolder: destFolder,
                    size: size
                ))
            }
            return collected.sorted { $0.category.rawValue < $1.category.rawValue }
        }.value

        plans = result
        selection = Set(result.map(\.id))
        isScanning = false
        statusMessage = result.isEmpty ? "No loose top-level files found." : "Ready to organize \(result.count) files."
    }

    func organizeSelected() async {
        let selectedPlans = plans.filter { selection.contains($0.id) }
        guard !selectedPlans.isEmpty else { return }

        isOrganizing = true
        let movedIDs: (Set<UUID>, Int) = await Task.detached(priority: .userInitiated) {
            let fm = FileManager.default
            var moved = Set<UUID>()
            var errors = 0

            for plan in selectedPlans {
                do {
                    if !fm.fileExists(atPath: plan.destinationFolder.path) {
                        try fm.createDirectory(at: plan.destinationFolder, withIntermediateDirectories: true)
                    }
                    let destURL = Self.uniqueDestinationURL(for: plan.sourceURL, in: plan.destinationFolder, fm: fm)
                    try fm.moveItem(at: plan.sourceURL, to: destURL)
                    moved.insert(plan.id)
                } catch {
                    errors += 1
                }
            }
            return (moved, errors)
        }.value

        plans.removeAll { movedIDs.0.contains($0.id) }
        selection.subtract(movedIDs.0)
        isOrganizing = false
        statusMessage = movedIDs.1 == 0
            ? "Organized \(movedIDs.0.count) files."
            : "Organized \(movedIDs.0.count) files (\(movedIDs.1) skipped due to permissions)."
    }

    private nonisolated static func uniqueDestinationURL(for source: URL, in folder: URL, fm: FileManager) -> URL {
        let base = source.deletingPathExtension().lastPathComponent
        let ext = source.pathExtension
        var candidate = folder.appendingPathComponent(source.lastPathComponent)
        var counter = 1
        while fm.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(base)-\(counter)" : "\(base)-\(counter).\(ext)"
            candidate = folder.appendingPathComponent(name)
            counter += 1
        }
        return candidate
    }
}
