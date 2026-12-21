import AppKit
import FileOrganizerCore
import Foundation
import Observation
@preconcurrency import UserNotifications

enum JobCreationMode: String, CaseIterable, Identifiable {
    case oneTime = "One-Time Job"
    case scheduled = "Saved / Scheduled Job"

    var id: String { rawValue }
}

@MainActor
@Observable
final class OrganizerViewModel {
    var jobCreationMode: JobCreationMode = .oneTime
    var draftJob: OrganizerJob
    var editingSavedJobId: UUID?

    var savedJobs: [OrganizerJob] = []
    var customCategories: [FileTypeCategory] = []
    var history: [RunHistoryEntry] = []
    var ignoredPaths: [String] = []

    var plannedMoves: [PlannedMove] = []
    var scanWarnings: [String] = []
    var skippedByFilterCount: Int = 0
    var showPreviewSheet: Bool = false
    var showAboutSheet: Bool = false

    var statusMessage: String?
    var lastRunEntry: RunHistoryEntry?
    var launchAgentInstalled: Bool = false
    var launchAtLoginInstalled: Bool = false
    var availableUpdate: UpdateInfo?
    var isCheckingForUpdates: Bool = false
    var isDownloadingUpdate: Bool = false

    private let engine = OrganizerEngine()
    private let store = JobStore()
    private let launchAgent = LaunchAgentManager()
    private let updateChecker = UpdateChecker()
    private var storageWatcher: DispatchSourceFileSystemObject?
    private var distributedObserver: NSObjectProtocol?
    private var activeObserver: NSObjectProtocol?
    private var wakeObserver: NSObjectProtocol?

    var currentAppVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }

    var allCategories: [FileTypeCategory] {
        FileTypeCategory.builtInPresets + customCategories
    }

    init() {
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        let initialFolders = downloads.map { [FolderReference(path: $0.path)] } ?? []
        self.draftJob = OrganizerJob(
            name: "Downloads Cleanup",
            sourceFolders: initialFolders,
            selectedCategories: []
        )
        launchAgent.upgradeSchedulerIntervalIfNeeded()
        reloadAll()
        startObservingExternalChanges()
    }

    private func startObservingExternalChanges() {
        distributedObserver = DistributedNotificationCenter.default().addObserver(
            forName: JobStore.dataDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reloadAll()
            }
        }

        activeObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reloadAll()
            }
        }

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.reloadAll()
            }
        }

        startStorageDirectoryWatcher()
    }

    private func startStorageDirectoryWatcher() {
        let dirURL = store.storageDirectory
        try? FileManager.default.createDirectory(at: dirURL, withIntermediateDirectories: true)
        let fd = open(dirURL.path, O_EVTONLY)
        guard fd >= 0 else { return }

        let source = DispatchSource.makeFileSystemObjectSource(
            fileDescriptor: fd,
            eventMask: [.write, .rename, .extend, .attrib],
            queue: DispatchQueue.global(qos: .utility)
        )
        source.setEventHandler { [weak self] in
            Task { @MainActor [weak self] in
                self?.reloadAll()
            }
        }
        source.setCancelHandler {
            close(fd)
        }
        source.resume()
        storageWatcher = source
    }

    func reloadAll() {
        savedJobs = store.loadJobs()
        customCategories = store.loadCustomCategories()
        history = store.loadHistory()
        ignoredPaths = store.loadIgnoredPaths()
        launchAgentInstalled = launchAgent.isInstalled
        launchAtLoginInstalled = launchAgent.isLaunchAtLoginInstalled
    }

    // MARK: - Folder Picking

    func pickSourceFolders() {
        let panel = NSOpenPanel()
        panel.title = "Select Folders to Organize"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false

        if panel.runModal() == .OK {
            for url in panel.urls {
                addSourceFolder(url)
            }
        }
    }

    func addQuickFolder(_ directory: FileManager.SearchPathDirectory) {
        if let url = FileManager.default.urls(for: directory, in: .userDomainMask).first {
            addSourceFolder(url)
        }
    }

    func addSourceFolder(_ url: URL) {
        let standardized = url.standardizedFileURL.path
        guard !draftJob.sourceFolders.contains(where: { $0.path == standardized }) else { return }
        let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
        draftJob.sourceFolders.append(FolderReference(path: standardized, bookmarkData: bookmark))
    }

    func removeSourceFolder(_ folder: FolderReference) {
        draftJob.sourceFolders.removeAll { $0.id == folder.id }
    }

    func pickConsolidateDestination() {
        let panel = NSOpenPanel()
        panel.title = "Choose Destination Folder"
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        panel.canCreateDirectories = true

        if panel.runModal() == .OK, let url = panel.url {
            let bookmark = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            draftJob.consolidateDestination = FolderReference(path: url.standardizedFileURL.path, bookmarkData: bookmark)
        }
    }

    // MARK: - Categories

    func isCategorySelected(_ category: FileTypeCategory) -> Bool {
        draftJob.selectedCategories.contains(where: { $0.id == category.id })
    }

    func toggleCategory(_ category: FileTypeCategory) {
        if let idx = draftJob.selectedCategories.firstIndex(where: { $0.id == category.id }) {
            draftJob.selectedCategories.remove(at: idx)
        } else {
            draftJob.selectedCategories.append(category)
        }
    }

    func addCustomCategory(name: String, folderName: String, extensionsText: String) {
        let exts = extensionsText
            .split(separator: ",")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
            .filter { !$0.isEmpty }
        guard !name.trimmingCharacters(in: .whitespaces).isEmpty, !exts.isEmpty else { return }

        let targetFolder = folderName.trimmingCharacters(in: .whitespaces).isEmpty ? name : folderName
        let category = FileTypeCategory(
            name: name.trimmingCharacters(in: .whitespaces),
            folderName: targetFolder.trimmingCharacters(in: .whitespaces),
            extensions: exts,
            iconName: "tag",
            isBuiltIn: false
        )
        customCategories.append(category)
        try? store.saveCustomCategories(customCategories)
        draftJob.selectedCategories.append(category)
    }

    func deleteCustomCategory(_ category: FileTypeCategory) {
        customCategories.removeAll { $0.id == category.id }
        draftJob.selectedCategories.removeAll { $0.id == category.id }
        try? store.saveCustomCategories(customCategories)
    }

    // MARK: - Preview & Execute

    func scanPreview() {
        let summary = engine.planMoves(for: draftJob, ignoredPaths: Set(ignoredPaths))
        plannedMoves = summary.plannedMoves
        scanWarnings = summary.warnings
        skippedByFilterCount = summary.skippedCount
        showPreviewSheet = true
    }

    func alwaysIgnore(move: PlannedMove) {
        let path = move.sourceURL.standardizedFileURL.path
        if !ignoredPaths.contains(path) {
            ignoredPaths.append(path)
            ignoredPaths.sort()
            try? store.saveIgnoredPaths(ignoredPaths)
        }
        plannedMoves.removeAll { $0.id == move.id }
        skippedByFilterCount += 1
        statusMessage = "Added \"\(move.fileName)\" to Always Ignore list."
    }

    func removeIgnoredPath(_ path: String) {
        ignoredPaths.removeAll { $0 == path }
        try? store.saveIgnoredPaths(ignoredPaths)
    }

    func executePlannedMoves(saveJob: Bool) {
        let entry = engine.execute(plannedMoves: plannedMoves, job: draftJob, wasScheduled: false)
        lastRunEntry = entry

        if !entry.moves.isEmpty || !entry.errors.isEmpty {
            history.insert(entry, at: 0)
            try? store.saveHistory(history)
        }

        if saveJob {
            saveDraftJob(markLastRun: true)
        }

        let movedCount = entry.moves.count
        if entry.errors.isEmpty {
            statusMessage = "Organized \(movedCount) item\(movedCount == 1 ? "" : "s")."
        } else {
            statusMessage = "Organized \(movedCount) item(s) with \(entry.errors.count) error(s)."
        }

        showPreviewSheet = false
        sendNotification(title: "FolioRun", body: statusMessage ?? "Cleanup complete.")
    }

    func saveDraftJob(markLastRun: Bool = false) {
        var jobToSave = draftJob
        if markLastRun {
            jobToSave.schedule.lastRunDate = Date()
        }

        if let editId = editingSavedJobId, let idx = savedJobs.firstIndex(where: { $0.id == editId }) {
            jobToSave.id = editId
            savedJobs[idx] = jobToSave
        } else {
            jobToSave.id = UUID()
            savedJobs.append(jobToSave)
            editingSavedJobId = jobToSave.id
        }

        do {
            try store.saveJobs(savedJobs)
            statusMessage = "Saved job \"\(jobToSave.name)\"."
        } catch {
            statusMessage = "Failed to save job: \(error.localizedDescription)"
        }
    }

    func startNewOneTimeJob() {
        editingSavedJobId = nil
        jobCreationMode = .oneTime
        let downloads = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first
        draftJob = OrganizerJob(
            name: "One-Time Cleanup",
            sourceFolders: downloads.map { [FolderReference(path: $0.path)] } ?? [],
            selectedCategories: []
        )
        lastRunEntry = nil
        statusMessage = nil
    }

    // MARK: - Saved Jobs

    func loadJobIntoDraft(_ job: OrganizerJob) {
        draftJob = job
        editingSavedJobId = job.id
        jobCreationMode = .scheduled
        lastRunEntry = nil
    }

    func deleteSavedJob(_ job: OrganizerJob) {
        savedJobs.removeAll { $0.id == job.id }
        if editingSavedJobId == job.id {
            editingSavedJobId = nil
        }
        try? store.saveJobs(savedJobs)
    }

    func updateSavedJob(_ job: OrganizerJob) {
        if let idx = savedJobs.firstIndex(where: { $0.id == job.id }) {
            savedJobs[idx] = job
            try? store.saveJobs(savedJobs)
        }
    }

    func runSavedJobNow(_ job: OrganizerJob) {
        let summary = engine.planMoves(for: job, ignoredPaths: Set(ignoredPaths))
        let entry = engine.execute(plannedMoves: summary.plannedMoves, job: job, wasScheduled: false)
        if !entry.moves.isEmpty || !entry.errors.isEmpty {
            history.insert(entry, at: 0)
            try? store.saveHistory(history)
        }
        var updated = job
        updated.schedule.lastRunDate = Date()
        updateSavedJob(updated)
        statusMessage = "Ran \"\(job.name)\": moved \(entry.moves.count) item(s)."
        sendNotification(title: job.name, body: "Moved \(entry.moves.count) item(s).")
    }

    func runDueJobsNow() {
        do {
            let entries = try store.runDueScheduledJobs(using: engine)
            reloadAll()
            let total = entries.reduce(0) { $0 + $1.moves.count }
            statusMessage = entries.isEmpty
                ? "No scheduled jobs are due right now."
                : "Ran \(entries.count) scheduled job(s), moved \(total) item(s)."
            if total > 0 {
                sendNotification(title: "Scheduled Cleanup", body: "Moved \(total) item(s).")
            }
        } catch {
            statusMessage = "Scheduled run failed: \(error.localizedDescription)"
        }
    }

    // MARK: - Undo

    func undoEntry(_ entry: RunHistoryEntry) {
        let result = engine.undo(entry: entry)
        if let idx = history.firstIndex(where: { $0.id == entry.id }) {
            history[idx] = result.updatedEntry
            try? store.saveHistory(history)
        }
        if result.errors.isEmpty {
            statusMessage = "Undid \"\(entry.jobName)\" (\(entry.moves.count) item(s) restored)."
        } else {
            statusMessage = "Undo completed with \(result.errors.count) issue(s)."
        }
    }

    // MARK: - Background LaunchAgent

    func toggleLaunchAgent() {
        do {
            if launchAgentInstalled {
                try launchAgent.uninstall()
                launchAgentInstalled = false
                statusMessage = "Background scheduler disabled."
            } else {
                try launchAgent.install()
                launchAgentInstalled = true
                statusMessage = "Background scheduler enabled (checks every 15 minutes for due jobs)."
            }
        } catch {
            statusMessage = "Scheduler error: \(error.localizedDescription)"
        }
    }

    func toggleLaunchAtLogin() {
        do {
            if launchAtLoginInstalled {
                try launchAgent.uninstallLaunchAtLogin()
                launchAtLoginInstalled = false
                statusMessage = "Launch at Login disabled."
            } else {
                try launchAgent.installLaunchAtLogin()
                launchAtLoginInstalled = true
                statusMessage = "FolioRun will now launch automatically when you log in."
            }
        } catch {
            statusMessage = "Launch at Login error: \(error.localizedDescription)"
        }
    }

    // MARK: - Updates

    func checkForUpdates(userInitiated: Bool) {
        guard !isCheckingForUpdates else { return }
        isCheckingForUpdates = true
        if userInitiated {
            statusMessage = "Checking GitHub for updates…"
        }

        Task {
            let result = await updateChecker.checkForUpdate(currentVersion: currentAppVersion)
            isCheckingForUpdates = false

            switch result {
            case .updateAvailable(let info):
                availableUpdate = info
                if userInitiated {
                    statusMessage = "FolioRun v\(info.latestVersion) is available!"
                }
            case .upToDate(let current):
                availableUpdate = nil
                if userInitiated {
                    statusMessage = "FolioRun v\(current) is up to date."
                }
            case .noReleasesYet(let current):
                availableUpdate = nil
                if userInitiated {
                    statusMessage = "No GitHub releases published yet (running v\(current))."
                }
            case .failed(let message):
                if userInitiated {
                    statusMessage = "Update check failed: \(message)"
                }
            }
        }
    }

    func openUpdateDownload() {
        guard let update = availableUpdate, !isDownloadingUpdate else { return }

        guard let dmgURL = update.dmgDownloadURL else {
            NSWorkspace.shared.open(update.releaseURL)
            return
        }

        isDownloadingUpdate = true
        statusMessage = "Downloading FolioRun v\(update.latestVersion)…"

        Task {
            do {
                let localDMG = try await updateChecker.downloadInstaller(from: dmgURL, version: update.latestVersion)
                isDownloadingUpdate = false
                statusMessage = "Opening installer… Drag FolioRun into Applications to finish updating."
                NSWorkspace.shared.open(localDMG)
                try? await Task.sleep(for: .seconds(1.5))
                NSApp.terminate(nil)
            } catch {
                isDownloadingUpdate = false
                statusMessage = "Update download failed: \(error.localizedDescription)"
            }
        }
    }

    // MARK: - Notifications

    private func sendNotification(title: String, body: String) {
        // UNUserNotificationCenter requires a valid .app bundle identifier.
        guard Bundle.main.bundleIdentifier != nil else { return }
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            guard granted else { return }
            let content = UNMutableNotificationContent()
            content.title = title
            content.body = body
            content.sound = .default
            let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
            center.add(request)
        }
    }
}
