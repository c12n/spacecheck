import Foundation

struct FolderStat: Identifiable {
    let id = UUID()
    let name: String
    let path: String
    let bytes: Int64
    let fileCount: Int
    let clearable: Bool
}

struct FileStat: Identifiable {
    let id = UUID()
    let name: String
    let path: String
    let bytes: Int64
}

struct CategoryStat: Identifiable {
    let id = UUID()
    let name: String
    let bytes: Int64
}

struct ScanResult {
    var folders: [FolderStat] = []
    var categories: [CategoryStat] = []
    var largest: [FileStat] = []
    var totalBytes: Int64 = 0
    var totalFiles: Int = 0
    var deviceTotal: Int64 = 0
    var deviceFree: Int64 = 0
    var iCloudBytes: Int64? = nil
    var iCloudNote: String = "iCloud container not available for this install. Sign with an iCloud-enabled profile to measure it."
    var scannedAt: Date = Date()
}

enum StorageScanner {
    static func sandboxFolders() -> [(name: String, url: URL, clearable: Bool)] {
        let fm = FileManager.default
        let home = URL(fileURLWithPath: NSHomeDirectory())
        var folders: [(String, URL, Bool)] = []
        if let docs = fm.urls(for: .documentDirectory, in: .userDomainMask).first {
            folders.append(("Documents", docs, false))
        }
        if let lib = fm.urls(for: .libraryDirectory, in: .userDomainMask).first {
            folders.append(("Library", lib, false))
            folders.append(("Library/Caches", lib.appendingPathComponent("Caches"), true))
            if let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask).first {
                folders.append(("Application Support", support, false))
            }
        }
        folders.append(("tmp", URL(fileURLWithPath: NSTemporaryDirectory()), true))
        _ = home
        return folders
    }

    static func category(for url: URL) -> String {
        switch url.pathExtension.lowercased() {
        case "jpg", "jpeg", "png", "gif", "heic", "webp", "tiff", "bmp":
            return "Images"
        case "mp4", "mov", "m4v", "mkv", "avi", "webm":
            return "Video"
        case "mp3", "m4a", "wav", "flac", "aac", "ogg":
            return "Audio"
        case "pdf", "doc", "docx", "txt", "md", "rtf", "pages", "key", "numbers", "xls", "xlsx", "ppt", "pptx", "csv", "json":
            return "Documents"
        case "zip", "tar", "gz", "bz2", "xz", "7z", "rar", "ipa":
            return "Archives"
        case "db", "sqlite", "sqlite3", "plist", "dat", "bin":
            return "App data"
        default:
            return "Other"
        }
    }

    /// Recursive size of one folder, plus per-file records for the
    /// category and largest-file breakdowns. Own sandbox paths only:
    /// callers pass URLs from sandboxFolders() or the ubiquity container.
    static func scanFolder(_ url: URL) -> (bytes: Int64, files: [FileStat]) {
        let fm = FileManager.default
        var total: Int64 = 0
        var files: [FileStat] = []
        guard let enumerator = fm.enumerator(
            at: url,
            includingPropertiesForKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey],
            options: [.skipsHiddenFiles]
        ) else { return (0, []) }
        for case let fileURL as URL in enumerator {
            let values = try? fileURL.resourceValues(forKeys: [.isRegularFileKey, .totalFileAllocatedSizeKey, .fileSizeKey])
            guard values?.isRegularFile == true else { continue }
            let size = Int64(values?.totalFileAllocatedSize ?? values?.fileSize ?? 0)
            total += size
            files.append(FileStat(name: fileURL.lastPathComponent, path: fileURL.path, bytes: size))
        }
        return (total, files)
    }

    static func scan() -> ScanResult {
        var result = ScanResult()
        var categoryBytes: [String: Int64] = [:]
        var allFiles: [FileStat] = []
        var seenPaths = Set<String>()

        for folder in sandboxFolders() {
            let (bytes, files) = scanFolder(folder.url)
            result.folders.append(FolderStat(
                name: folder.name, path: folder.url.path,
                bytes: bytes, fileCount: files.count, clearable: folder.clearable
            ))
            // Library contains Caches and Application Support, so only
            // count each file once toward totals and categories.
            for file in files where !seenPaths.contains(file.path) {
                seenPaths.insert(file.path)
                allFiles.append(file)
                categoryBytes[category(for: URL(fileURLWithPath: file.path)), default: 0] += file.bytes
            }
        }

        result.totalBytes = allFiles.reduce(0) { $0 + $1.bytes }
        result.totalFiles = allFiles.count
        result.categories = categoryBytes
            .map { CategoryStat(name: $0.key, bytes: $0.value) }
            .filter { $0.bytes > 0 }
            .sorted { $0.bytes > $1.bytes }
        result.largest = Array(allFiles.sorted { $0.bytes > $1.bytes }.prefix(20))

        // Device space via filesystem attributes.
        if let attrs = try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()) {
            result.deviceTotal = (attrs[.systemSize] as? NSNumber)?.int64Value ?? 0
            result.deviceFree = (attrs[.systemFreeSize] as? NSNumber)?.int64Value ?? 0
        }

        // iCloud ubiquity container, when this install has one.
        if FileManager.default.ubiquityIdentityToken != nil,
           let container = FileManager.default.url(forUbiquityContainerIdentifier: nil) {
            let (bytes, _) = scanFolder(container)
            result.iCloudBytes = bytes
            result.iCloudNote = "Measured in this app's iCloud container."
        }

        result.scannedAt = Date()
        return result
    }

    /// Deletes the contents (not the folder itself) of a clearable
    /// sandbox folder. Returns bytes freed.
    @discardableResult
    static func clearFolder(at path: String) -> Int64 {
        let fm = FileManager.default
        let url = URL(fileURLWithPath: path)
        let before = scanFolder(url).bytes
        if let items = try? fm.contentsOfDirectory(at: url, includingPropertiesForKeys: nil) {
            for item in items {
                try? fm.removeItem(at: item)
            }
        }
        let after = scanFolder(url).bytes
        return max(0, before - after)
    }
}

func formatBytes(_ bytes: Int64) -> String {
    ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
}
