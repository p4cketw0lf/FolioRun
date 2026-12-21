import Foundation

/// Persists saved jobs, custom file type categories, and run history as JSON.
public final class JobStore: @unchecked Sendable {
    /// Posted via `DistributedNotificationCenter` when background runs update jobs or history on disk.
    public static let dataDidChangeNotification = Notification.Name("com.foliorun.dataDidChange")

    public let storageDirectory: URL
    private let fileManager: FileManager
    private let encoder: JSONEncoder
    private let decoder: JSONDecoder

    public init(storageDirectory: URL? = nil, fileManager: FileManager = .default) {
        self.fileManager = fileManager
        if let storageDirectory {
            self.storageDirectory = storageDirectory
        } else {
            let appSupport = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
                ?? URL(fileURLWithPath: NSTemporaryDirectory())
            let targetDir = appSupport.appendingPathComponent("FolioRun", isDirectory: true)
            let legacyDir = appSupport.appendingPathComponent("FileOrganizer", isDirectory: true)
            if !fileManager.fileExists(atPath: targetDir.path) && fileManager.fileExists(atPath: legacyDir.path) {
                try? fileManager.copyItem(at: legacyDir, to: targetDir)
            }
            self.storageDirectory = targetDir
        }

        let enc = JSONEncoder()
        enc.outputFormatting = [.prettyPrinted, .sortedKeys]
        enc.dateEncodingStrategy = .iso8601
        self.encoder = enc

        let dec = JSONDecoder()
        dec.dateDecodingStrategy = .iso8601
        self.decoder = dec
    }

    private var jobsURL: URL { storageDirectory.appendingPathComponent("jobs.json") }
    private var historyURL: URL { storageDirectory.appendingPathComponent("history.json") }
    private var customCategoriesURL: URL { storageDirectory.appendingPathComponent("custom_categories.json") }
    private var ignoredPathsURL: URL { storageDirectory.appendingPathComponent("ignored_paths.json") }

    // MARK: - Jobs

    public func loadJobs() -> [OrganizerJob] {
        load([OrganizerJob].self, from: jobsURL) ?? []
    }

    public func saveJobs(_ jobs: [OrganizerJob]) throws {
        try save(jobs, to: jobsURL)
    }

    // MARK: - History

    public func loadHistory() -> [RunHistoryEntry] {
        load([RunHistoryEntry].self, from: historyURL) ?? []
    }

    public func saveHistory(_ history: [RunHistoryEntry]) throws {
        // Keep most recent 100 runs to bound disk usage.
        let trimmed = Array(history.prefix(100))
        try save(trimmed, to: historyURL)
    }

    // MARK: - Custom Categories

    public func loadCustomCategories() -> [FileTypeCategory] {
        load([FileTypeCategory].self, from: customCategoriesURL) ?? []
    }

    public func saveCustomCategories(_ categories: [FileTypeCategory]) throws {
        try save(categories, to: customCategoriesURL)
    }

    // MARK: - Ignored Files

    public func loadIgnoredPaths() -> [String] {
        load([String].self, from: ignoredPathsURL) ?? []
    }

    public func saveIgnoredPaths(_ paths: [String]) throws {
        let uniqueSorted = Array(Set(paths)).sorted()
        try save(uniqueSorted, to: ignoredPathsURL)
    }

    // MARK: - Scheduled Runner Helper

    /// Runs all saved jobs that are currently due, updating their `lastRunDate` and appending history.
    @discardableResult
    public func runDueScheduledJobs(
        using engine: OrganizerEngine = OrganizerEngine(),
        referenceDate: Date = Date()
    ) throws -> [RunHistoryEntry] {
        var jobs = loadJobs()
        var history = loadHistory()
        let ignored = Set(loadIgnoredPaths())
        var newEntries: [RunHistoryEntry] = []

        for index in jobs.indices {
            guard jobs[index].schedule.isDue(at: referenceDate) else { continue }
            let summary = engine.planMoves(for: jobs[index], ignoredPaths: ignored, referenceDate: referenceDate)
            let entry = engine.execute(plannedMoves: summary.plannedMoves, job: jobs[index], wasScheduled: true)
            jobs[index].schedule.lastRunDate = referenceDate
            if !entry.moves.isEmpty || !entry.errors.isEmpty {
                history.insert(entry, at: 0)
                newEntries.append(entry)
            }
        }

        try saveJobs(jobs)
        try saveHistory(history)
        return newEntries
    }

    // MARK: - Generic JSON Helpers

    private func load<T: Decodable>(_ type: T.Type, from url: URL) -> T? {
        guard fileManager.fileExists(atPath: url.path) else { return nil }
        guard let data = try? Data(contentsOf: url) else { return nil }
        return try? decoder.decode(type, from: data)
    }

    private func save<T: Encodable>(_ value: T, to url: URL) throws {
        if !fileManager.fileExists(atPath: storageDirectory.path) {
            try fileManager.createDirectory(at: storageDirectory, withIntermediateDirectories: true)
        }
        let data = try encoder.encode(value)
        try data.write(to: url, options: .atomic)
    }
}
