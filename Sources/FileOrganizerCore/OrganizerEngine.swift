import CryptoKit
import Foundation

public struct DestinationFolderSummary: Identifiable, Hashable, Sendable {
    public var id: String { url.path }
    public var url: URL
    public var exists: Bool
    public var fileCount: Int

    public init(url: URL, exists: Bool, fileCount: Int) {
        self.url = url
        self.exists = exists
        self.fileCount = fileCount
    }
}

public struct ScanSummary: Sendable {
    public var plannedMoves: [PlannedMove]
    public var foldersToCreate: [URL]
    public var skippedCount: Int
    public var warnings: [String]

    public init(
        plannedMoves: [PlannedMove],
        foldersToCreate: [URL] = [],
        skippedCount: Int = 0,
        warnings: [String] = []
    ) {
        self.plannedMoves = plannedMoves
        self.foldersToCreate = foldersToCreate
        self.skippedCount = skippedCount
        self.warnings = warnings
    }
}

public final class OrganizerEngine: @unchecked Sendable {
    public static let ignoredFileNames: Set<String> = [
        ".DS_Store",
        ".localized",
        "Thumbs.db",
        "desktop.ini"
    ]

    public static let ignoredPartialExtensions: Set<String> = [
        "crdownload",
        "download",
        "part",
        "tmp"
    ]

    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    // MARK: - Dry Run / Planning

    public func planMoves(
        for job: OrganizerJob,
        ignoredPaths: Set<String> = [],
        referenceDate: Date = Date()
    ) -> ScanSummary {
        var planned: [PlannedMove] = []
        var skipped = 0
        var warnings: [String] = []

        if job.sourceFolders.isEmpty {
            return ScanSummary(plannedMoves: [], skippedCount: 0, warnings: ["No source folders selected."])
        }

        if job.mode == .consolidateToFolder && job.consolidateDestination == nil {
            return ScanSummary(
                plannedMoves: [],
                skippedCount: 0,
                warnings: ["Choose a destination folder for Clean Up / Consolidate mode."]
            )
        }

        // Build extension -> (categoryName, folderName) lookup.
        let matcher = ExtensionMatcher(
            categories: job.selectedCategories,
            customExtensions: job.customExtensions,
            customFolderName: job.customFolderName
        )

        if matcher.isEmpty {
            return ScanSummary(
                plannedMoves: [],
                skippedCount: 0,
                warnings: ["No file types or extensions selected."]
            )
        }

        let targetFolderNames = Set(
            job.selectedCategories.map { $0.folderName } +
            (job.customExtensions.isEmpty ? [] : [job.customFolderName])
        )

        var reservedDestinations = Set<String>()

        for folderRef in job.sourceFolders {
            let sourceRoot = folderRef.url
            var isDir: ObjCBool = false
            guard fileManager.fileExists(atPath: sourceRoot.path, isDirectory: &isDir), isDir.boolValue else {
                warnings.append("Folder not found: \(sourceRoot.path)")
                continue
            }

            let candidateURLs = enumerateCandidateFiles(
                in: sourceRoot,
                includeSubdirectories: job.includeSubdirectories,
                excludedSubfolderNames: job.mode == .inPlaceSubfolders ? targetFolderNames : []
            )

            for fileURL in candidateURLs {
                if ignoredPaths.contains(fileURL.standardizedFileURL.path) {
                    skipped += 1
                    continue
                }

                let fileName = fileURL.lastPathComponent
                if Self.ignoredFileNames.contains(fileName) || fileName.hasPrefix(".") {
                    continue
                }

                let ext = fileURL.pathExtension.lowercased()
                if Self.ignoredPartialExtensions.contains(ext) {
                    continue
                }

                guard let match = matcher.match(fileURL: fileURL) else {
                    continue
                }

                // Minimum age check.
                let values = try? fileURL.resourceValues(forKeys: [
                    .contentModificationDateKey,
                    .creationDateKey,
                    .fileSizeKey,
                    .totalFileSizeKey
                ])
                if job.minimumAgeHours > 0 {
                    let modDate = values?.contentModificationDate ?? values?.creationDate
                    if let modDate {
                        let ageSeconds = referenceDate.timeIntervalSince(modDate)
                        if ageSeconds < Double(job.minimumAgeHours) * 3600.0 {
                            skipped += 1
                            continue
                        }
                    }
                }

                let destFolder: URL
                if job.moveAppsToApplicationsFolder && ext == "app" {
                    destFolder = URL(fileURLWithPath: "/Applications", isDirectory: true)
                } else {
                    switch job.mode {
                    case .inPlaceSubfolders:
                        destFolder = sourceRoot.appendingPathComponent(match.folderName, isDirectory: true)
                    case .consolidateToFolder:
                        guard let baseDest = job.consolidateDestination?.url else { continue }
                        if job.createSubfoldersInConsolidate {
                            destFolder = baseDest.appendingPathComponent(match.folderName, isDirectory: true)
                        } else {
                            destFolder = baseDest
                        }
                    }
                }

                // Already in target folder.
                if fileURL.deletingLastPathComponent().standardizedFileURL == destFolder.standardizedFileURL {
                    continue
                }

                let fileSize = Int64(values?.totalFileSize ?? values?.fileSize ?? 0)
                let resolved = resolveDestination(
                    sourceURL: fileURL,
                    destinationFolder: destFolder,
                    policy: job.collisionPolicy,
                    reservedDestinations: &reservedDestinations
                )

                if resolved.actionKind == .skip {
                    skipped += 1
                }

                planned.append(
                    PlannedMove(
                        sourceURL: fileURL,
                        destinationURL: resolved.destinationURL,
                        categoryName: match.categoryName,
                        fileSize: fileSize,
                        actionKind: resolved.actionKind,
                        reason: resolved.reason
                    )
                )
            }
        }

        let foldersToCreate = Self.foldersToCreate(for: planned, fileManager: fileManager)
        return ScanSummary(
            plannedMoves: planned,
            foldersToCreate: foldersToCreate,
            skippedCount: skipped,
            warnings: warnings
        )
    }

    public static func foldersToCreate(
        for plannedMoves: [PlannedMove],
        fileManager: FileManager = .default
    ) -> [URL] {
        var seen = Set<String>()
        var result: [URL] = []

        for move in plannedMoves where move.isIncluded && move.actionKind != .skip && move.actionKind != .trashDuplicate {
            let folderURL = move.destinationURL.deletingLastPathComponent().standardizedFileURL
            if !seen.contains(folderURL.path) {
                seen.insert(folderURL.path)
                var isDir: ObjCBool = false
                if !fileManager.fileExists(atPath: folderURL.path, isDirectory: &isDir) {
                    result.append(folderURL)
                }
            }
        }

        return result.sorted { $0.path < $1.path }
    }

    public static func destinationSummaries(
        for plannedMoves: [PlannedMove],
        fileManager: FileManager = .default
    ) -> [DestinationFolderSummary] {
        var counts: [String: (url: URL, count: Int)] = [:]

        for move in plannedMoves where move.isIncluded && move.actionKind != .skip && move.actionKind != .trashDuplicate {
            let folderURL = move.destinationURL.deletingLastPathComponent().standardizedFileURL
            if let existing = counts[folderURL.path] {
                counts[folderURL.path] = (existing.url, existing.count + 1)
            } else {
                counts[folderURL.path] = (folderURL, 1)
            }
        }

        return counts.values
            .map { entry in
                var isDir: ObjCBool = false
                let exists = fileManager.fileExists(atPath: entry.url.path, isDirectory: &isDir)
                return DestinationFolderSummary(url: entry.url, exists: exists, fileCount: entry.count)
            }
            .sorted { $0.url.path < $1.url.path }
    }

    // MARK: - Execution

    public func execute(
        plannedMoves: [PlannedMove],
        job: OrganizerJob,
        wasScheduled: Bool = false
    ) -> RunHistoryEntry {
        var executed: [ExecutedMoveRecord] = []
        var errors: [String] = []

        for move in plannedMoves where move.isIncluded && move.actionKind != .skip {
            do {
                switch move.actionKind {
                case .move:
                    try ensureDirectoryExists(move.destinationURL.deletingLastPathComponent())
                    try fileManager.moveItem(at: move.sourceURL, to: move.destinationURL)
                    executed.append(
                        ExecutedMoveRecord(
                            sourcePath: move.sourceURL.path,
                            destinationPath: move.destinationURL.path,
                            actionKind: .move,
                            categoryName: move.categoryName,
                            fileSize: move.fileSize
                        )
                    )

                case .overwrite:
                    try ensureDirectoryExists(move.destinationURL.deletingLastPathComponent())
                    if fileManager.fileExists(atPath: move.destinationURL.path) {
                        var trashedURL: NSURL?
                        try fileManager.trashItem(at: move.destinationURL, resultingItemURL: &trashedURL)
                    }
                    try fileManager.moveItem(at: move.sourceURL, to: move.destinationURL)
                    executed.append(
                        ExecutedMoveRecord(
                            sourcePath: move.sourceURL.path,
                            destinationPath: move.destinationURL.path,
                            actionKind: .overwrite,
                            categoryName: move.categoryName,
                            fileSize: move.fileSize
                        )
                    )

                case .trashDuplicate:
                    var trashedURL: NSURL?
                    try fileManager.trashItem(at: move.sourceURL, resultingItemURL: &trashedURL)
                    executed.append(
                        ExecutedMoveRecord(
                            sourcePath: move.sourceURL.path,
                            destinationPath: move.destinationURL.path,
                            trashedResultPath: trashedURL?.path,
                            actionKind: .trashDuplicate,
                            categoryName: move.categoryName,
                            fileSize: move.fileSize
                        )
                    )

                case .skip:
                    break
                }
            } catch {
                errors.append("Failed to process \(move.sourceURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        return RunHistoryEntry(
            jobId: job.id,
            jobName: job.name,
            runDate: Date(),
            wasScheduled: wasScheduled,
            moves: executed,
            errors: errors,
            isUndone: false
        )
    }

    // MARK: - Undo

    public func undo(entry: RunHistoryEntry) -> (updatedEntry: RunHistoryEntry, errors: [String]) {
        var undoErrors: [String] = []
        var updated = entry

        for record in entry.moves.reversed() {
            let originalURL = URL(fileURLWithPath: record.sourcePath)
            let movedURL = URL(fileURLWithPath: record.destinationPath)

            do {
                try ensureDirectoryExists(originalURL.deletingLastPathComponent())

                switch record.actionKind {
                case .move, .overwrite:
                    guard fileManager.fileExists(atPath: movedURL.path) else {
                        undoErrors.append("Missing moved file: \(movedURL.lastPathComponent)")
                        continue
                    }
                    let targetURL = uniqueURLIfNeeded(for: originalURL)
                    try fileManager.moveItem(at: movedURL, to: targetURL)

                case .trashDuplicate:
                    if let trashedPath = record.trashedResultPath {
                        let trashedURL = URL(fileURLWithPath: trashedPath)
                        if fileManager.fileExists(atPath: trashedURL.path) {
                            let targetURL = uniqueURLIfNeeded(for: originalURL)
                            try fileManager.moveItem(at: trashedURL, to: targetURL)
                        } else {
                            undoErrors.append("Trashed duplicate no longer at \(trashedURL.lastPathComponent)")
                        }
                    }

                case .skip:
                    break
                }
            } catch {
                undoErrors.append("Undo failed for \(originalURL.lastPathComponent): \(error.localizedDescription)")
            }
        }

        if undoErrors.isEmpty {
            updated.isUndone = true
        }
        return (updated, undoErrors)
    }

    // MARK: - Private Helpers

    private func enumerateCandidateFiles(
        in root: URL,
        includeSubdirectories: Bool,
        excludedSubfolderNames: Set<String>
    ) -> [URL] {
        let keys: [URLResourceKey] = [.isDirectoryKey, .isPackageKey, .isHiddenKey]

        if !includeSubdirectories {
            guard let items = try? fileManager.contentsOfDirectory(
                at: root,
                includingPropertiesForKeys: keys,
                options: [.skipsHiddenFiles]
            ) else {
                return []
            }
            return items.filter { url in
                isOrganizableItem(url: url)
            }
        }

        var results: [URL] = []
        guard let enumerator = fileManager.enumerator(
            at: root,
            includingPropertiesForKeys: keys,
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else {
            return []
        }

        for case let url as URL in enumerator {
            let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
            let isDir = vals?.isDirectory ?? false
            let isPkg = vals?.isPackage ?? false

            if isDir && !isPkg {
                if excludedSubfolderNames.contains(url.lastPathComponent) {
                    enumerator.skipDescendants()
                }
                continue
            }

            if isOrganizableItem(url: url) {
                results.append(url)
            }
        }

        return results
    }

    private func isOrganizableItem(url: URL) -> Bool {
        let vals = try? url.resourceValues(forKeys: [.isDirectoryKey, .isPackageKey])
        let isDir = vals?.isDirectory ?? false
        let isPkg = vals?.isPackage ?? false
        let ext = url.pathExtension.lowercased()

        // Allow regular files, packages (.app, .pkg), and explicit .app/.pkg directories.
        if !isDir { return true }
        if isPkg || ext == "app" || ext == "pkg" || ext == "mpkg" { return true }
        return false
    }

    private func resolveDestination(
        sourceURL: URL,
        destinationFolder: URL,
        policy: CollisionPolicy,
        reservedDestinations: inout Set<String>
    ) -> (destinationURL: URL, actionKind: PlannedActionKind, reason: String?) {
        let desired = destinationFolder.appendingPathComponent(sourceURL.lastPathComponent)
        let existsOnDisk = fileManager.fileExists(atPath: desired.path)
        let alreadyReserved = reservedDestinations.contains(desired.path)

        if !existsOnDisk && !alreadyReserved {
            reservedDestinations.insert(desired.path)
            return (desired, .move, nil)
        }

        switch policy {
        case .rename:
            let renamed = uniqueURL(desired, reserved: &reservedDestinations)
            return (renamed, .move, "Renamed to avoid conflict")

        case .skip:
            return (desired, .skip, "Already exists in destination")

        case .overwriteIfNewer:
            if existsOnDisk {
                let srcDate = (try? sourceURL.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
                let dstDate = (try? desired.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
                if srcDate > dstDate {
                    reservedDestinations.insert(desired.path)
                    return (desired, .overwrite, "Newer than existing file")
                } else {
                    return (desired, .skip, "Destination is same age or newer")
                }
            } else {
                let renamed = uniqueURL(desired, reserved: &reservedDestinations)
                return (renamed, .move, "Renamed due to batch conflict")
            }

        case .trashDuplicateIfIdentical:
            if existsOnDisk && filesAreIdentical(sourceURL, desired) {
                return (desired, .trashDuplicate, "Identical file already exists; will move source to Trash")
            } else {
                let renamed = uniqueURL(desired, reserved: &reservedDestinations)
                return (renamed, .move, "Different file with same name; renamed")
            }
        }
    }

    private func uniqueURL(_ url: URL, reserved: inout Set<String>) -> URL {
        let folder = url.deletingLastPathComponent()
        let ext = url.pathExtension
        let stem = ext.isEmpty ? url.lastPathComponent : url.deletingPathExtension().lastPathComponent

        var counter = 2
        while true {
            let candidateName = ext.isEmpty ? "\(stem) (\(counter))" : "\(stem) (\(counter)).\(ext)"
            let candidate = folder.appendingPathComponent(candidateName)
            if !fileManager.fileExists(atPath: candidate.path) && !reserved.contains(candidate.path) {
                reserved.insert(candidate.path)
                return candidate
            }
            counter += 1
        }
    }

    private func uniqueURLIfNeeded(for url: URL) -> URL {
        var dummy = Set<String>()
        if !fileManager.fileExists(atPath: url.path) {
            return url
        }
        return uniqueURL(url, reserved: &dummy)
    }

    private func filesAreIdentical(_ a: URL, _ b: URL) -> Bool {
        let sizeA = (try? a.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
        let sizeB = (try? b.resourceValues(forKeys: [.fileSizeKey]))?.fileSize
        guard let sizeA, let sizeB, sizeA == sizeB else { return false }
        guard let hashA = sha256(of: a), let hashB = sha256(of: b) else { return false }
        return hashA == hashB
    }

    private func sha256(of url: URL) -> String? {
        guard let handle = try? FileHandle(forReadingFrom: url) else { return nil }
        defer { try? handle.close() }
        var hasher = SHA256()
        while true {
            let data = handle.readData(ofLength: 65536)
            if data.isEmpty { break }
            hasher.update(data: data)
        }
        return hasher.finalize().map { String(format: "%02x", $0) }.joined()
    }

    private func ensureDirectoryExists(_ url: URL) throws {
        var isDir: ObjCBool = false
        if !fileManager.fileExists(atPath: url.path, isDirectory: &isDir) {
            try fileManager.createDirectory(at: url, withIntermediateDirectories: true)
        }
    }
}

private struct ExtensionMatcher {
    private let extensionMap: [String: (categoryName: String, folderName: String)]

    var isEmpty: Bool {
        extensionMap.isEmpty
    }

    init(categories: [FileTypeCategory], customExtensions: [String], customFolderName: String) {
        var map: [String: (String, String)] = [:]
        for category in categories {
            for ext in category.extensions {
                map[ext.lowercased()] = (category.name, category.folderName)
            }
        }
        for ext in customExtensions {
            let cleaned = ext.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ". "))
            if !cleaned.isEmpty && map[cleaned] == nil {
                map[cleaned] = (customFolderName, customFolderName)
            }
        }
        self.extensionMap = map
    }

    func match(fileURL: URL) -> (categoryName: String, folderName: String)? {
        let nameLower = fileURL.lastPathComponent.lowercased()
        if nameLower.hasSuffix(".tar.gz"), let tarGz = extensionMap["tar.gz"] {
            return tarGz
        }
        let ext = fileURL.pathExtension.lowercased()
        guard !ext.isEmpty else { return nil }
        return extensionMap[ext]
    }
}
