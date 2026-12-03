import FileOrganizerCore
import Foundation
import XCTest

final class OrganizerEngineTests: XCTestCase {
    private var tempRoot: URL!
    private var engine: OrganizerEngine!

    override func setUpWithError() throws {
        tempRoot = FileManager.default.temporaryDirectory
            .appendingPathComponent("FileOrganizerTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: tempRoot, withIntermediateDirectories: true)
        engine = OrganizerEngine()
    }

    override func tearDownWithError() throws {
        if let tempRoot, FileManager.default.fileExists(atPath: tempRoot.path) {
            try? FileManager.default.removeItem(at: tempRoot)
        }
    }

    func testInPlaceSubfoldersAndAppBundleHandling() throws {
        let downloads = tempRoot.appendingPathComponent("Downloads", isDirectory: true)
        try FileManager.default.createDirectory(at: downloads, withIntermediateDirectories: true)

        try Data("dmg".utf8).write(to: downloads.appendingPathComponent("SampleInstaller.dmg"))
        try Data("zip".utf8).write(to: downloads.appendingPathComponent("Archive.tar.gz"))
        try Data("partial".utf8).write(to: downloads.appendingPathComponent("Incomplete.crdownload"))
        try Data("ds".utf8).write(to: downloads.appendingPathComponent(".DS_Store"))

        // Simulated .app bundle directory
        let appBundle = downloads.appendingPathComponent("CoolTool.app", isDirectory: true)
        try FileManager.default.createDirectory(at: appBundle.appendingPathComponent("Contents"), withIntermediateDirectories: true)

        let installers = FileTypeCategory.builtInPresets[0]
        let apps = FileTypeCategory.builtInPresets[1]
        let archives = FileTypeCategory.builtInPresets[2]

        let job = OrganizerJob(
            name: "Downloads In-Place",
            sourceFolders: [FolderReference(path: downloads.path)],
            selectedCategories: [installers, apps, archives],
            mode: .inPlaceSubfolders
        )

        let summary = engine.planMoves(for: job)
        XCTAssertEqual(summary.plannedMoves.count, 3)
        XCTAssertEqual(summary.foldersToCreate.count, 3)

        let entry = engine.execute(plannedMoves: summary.plannedMoves, job: job)
        XCTAssertEqual(entry.moves.count, 3)
        XCTAssertTrue(entry.errors.isEmpty)

        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("Installers/SampleInstaller.dmg").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("Applications/CoolTool.app").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("Archives/Archive.tar.gz").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("Incomplete.crdownload").path))

        // Verify Undo restores all 3 items.
        let undoResult = engine.undo(entry: entry)
        XCTAssertTrue(undoResult.errors.isEmpty)
        XCTAssertTrue(undoResult.updatedEntry.isUndone)
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("SampleInstaller.dmg").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("CoolTool.app").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: downloads.appendingPathComponent("Archive.tar.gz").path))
    }

    func testConsolidateAcrossMultipleFolders() throws {
        let desktop = tempRoot.appendingPathComponent("Desktop", isDirectory: true)
        let documents = tempRoot.appendingPathComponent("Documents", isDirectory: true)
        let target = tempRoot.appendingPathComponent("CollectedDMGs", isDirectory: true)

        try FileManager.default.createDirectory(at: desktop, withIntermediateDirectories: true)
        try FileManager.default.createDirectory(at: documents, withIntermediateDirectories: true)

        try Data("1".utf8).write(to: desktop.appendingPathComponent("App1.dmg"))
        try Data("2".utf8).write(to: documents.appendingPathComponent("App2.dmg"))
        try Data("keep".utf8).write(to: documents.appendingPathComponent("Notes.txt"))

        let job = OrganizerJob(
            name: "Gather DMGs",
            sourceFolders: [FolderReference(path: desktop.path), FolderReference(path: documents.path)],
            selectedCategories: [],
            customExtensions: ["dmg"],
            customFolderName: "Installers",
            mode: .consolidateToFolder,
            consolidateDestination: FolderReference(path: target.path),
            createSubfoldersInConsolidate: false
        )

        let summary = engine.planMoves(for: job)
        XCTAssertEqual(summary.plannedMoves.count, 2)

        let entry = engine.execute(plannedMoves: summary.plannedMoves, job: job)
        XCTAssertEqual(entry.moves.count, 2)
        XCTAssertTrue(FileManager.default.fileExists(atPath: target.appendingPathComponent("App1.dmg").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: target.appendingPathComponent("App2.dmg").path))
        XCTAssertTrue(FileManager.default.fileExists(atPath: documents.appendingPathComponent("Notes.txt").path))
    }

    func testCollisionRenameAndSkip() throws {
        let source = tempRoot.appendingPathComponent("Source", isDirectory: true)
        let dest = source.appendingPathComponent("Installers", isDirectory: true)
        try FileManager.default.createDirectory(at: dest, withIntermediateDirectories: true)

        try Data("existing".utf8).write(to: dest.appendingPathComponent("Setup.dmg"))
        try Data("new".utf8).write(to: source.appendingPathComponent("Setup.dmg"))

        let installers = FileTypeCategory.builtInPresets[0]

        // Test skip
        let skipJob = OrganizerJob(
            sourceFolders: [FolderReference(path: source.path)],
            selectedCategories: [installers],
            mode: .inPlaceSubfolders,
            collisionPolicy: .skip
        )
        let skipPlan = engine.planMoves(for: skipJob)
        XCTAssertEqual(skipPlan.plannedMoves.first?.actionKind, .skip)

        // Test rename
        let renameJob = OrganizerJob(
            sourceFolders: [FolderReference(path: source.path)],
            selectedCategories: [installers],
            mode: .inPlaceSubfolders,
            collisionPolicy: .rename
        )
        let renamePlan = engine.planMoves(for: renameJob)
        XCTAssertEqual(renamePlan.plannedMoves.first?.destinationURL.lastPathComponent, "Setup (2).dmg")
    }

    func testMinimumAgeFilter() throws {
        let source = tempRoot.appendingPathComponent("AgeSource", isDirectory: true)
        try FileManager.default.createDirectory(at: source, withIntermediateDirectories: true)

        let freshFile = source.appendingPathComponent("Fresh.dmg")
        let oldFile = source.appendingPathComponent("Old.dmg")
        try Data("fresh".utf8).write(to: freshFile)
        try Data("old".utf8).write(to: oldFile)

        let twoDaysAgo = Date().addingTimeInterval(-48 * 3600)
        try FileManager.default.setAttributes([.modificationDate: twoDaysAgo], ofItemAtPath: oldFile.path)

        let job = OrganizerJob(
            sourceFolders: [FolderReference(path: source.path)],
            selectedCategories: [FileTypeCategory.builtInPresets[0]],
            minimumAgeHours: 24
        )

        let plan = engine.planMoves(for: job)
        XCTAssertEqual(plan.plannedMoves.count, 1)
        XCTAssertEqual(plan.plannedMoves.first?.fileName, "Old.dmg")
        XCTAssertEqual(plan.skippedCount, 1)
    }

    func testJobStoreScheduleDueRunner() throws {
        let storeDir = tempRoot.appendingPathComponent("Store", isDirectory: true)
        let store = JobStore(storageDirectory: storeDir)

        let folder = tempRoot.appendingPathComponent("ScheduledFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data("img".utf8).write(to: folder.appendingPathComponent("photo.png"))

        let images = FileTypeCategory.builtInPresets[3]
        let dueJob = OrganizerJob(
            name: "Due Cleanup",
            sourceFolders: [FolderReference(path: folder.path)],
            selectedCategories: [images],
            schedule: JobSchedule(isEnabled: true, intervalDays: 3, lastRunDate: Date().addingTimeInterval(-4 * 86400))
        )

        try store.saveJobs([dueJob])
        let entries = try store.runDueScheduledJobs(using: engine)

        XCTAssertEqual(entries.count, 1)
        XCTAssertEqual(entries.first?.moves.count, 1)
        XCTAssertTrue(FileManager.default.fileExists(atPath: folder.appendingPathComponent("Images/photo.png").path))
        XCTAssertEqual(store.loadHistory().count, 1)
    }

    func testIgnoredPathsAndAppToApplicationsRouting() throws {
        let folder = tempRoot.appendingPathComponent("MixedFolder", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)

        let keepDmg = folder.appendingPathComponent("KeepMe.dmg")
        let moveDmg = folder.appendingPathComponent("MoveMe.dmg")
        let appBundle = folder.appendingPathComponent("MyTool.app", isDirectory: true)
        try Data("keep".utf8).write(to: keepDmg)
        try Data("move".utf8).write(to: moveDmg)
        try FileManager.default.createDirectory(at: appBundle.appendingPathComponent("Contents"), withIntermediateDirectories: true)

        let installers = FileTypeCategory.builtInPresets[0]
        let apps = FileTypeCategory.builtInPresets[1]

        let job = OrganizerJob(
            name: "Ignored + Apps",
            sourceFolders: [FolderReference(path: folder.path)],
            selectedCategories: [installers, apps],
            moveAppsToApplicationsFolder: true
        )

        let summary = engine.planMoves(for: job, ignoredPaths: [keepDmg.standardizedFileURL.path])
        XCTAssertEqual(summary.skippedCount, 1)
        XCTAssertEqual(summary.plannedMoves.count, 2)

        let appMove = summary.plannedMoves.first { $0.fileName == "MyTool.app" }
        XCTAssertEqual(appMove?.destinationURL.path, "/Applications/MyTool.app")

        let dmgMove = summary.plannedMoves.first { $0.fileName == "MoveMe.dmg" }
        XCTAssertEqual(dmgMove?.destinationURL.path, folder.appendingPathComponent("Installers/MoveMe.dmg").path)
    }

    func testUpdateVersionComparison() {
        XCTAssertTrue(UpdateChecker.isNewerVersion("1.0.1", than: "1.0.0"))
        XCTAssertTrue(UpdateChecker.isNewerVersion("v1.10.0", than: "1.2.0"))
        XCTAssertTrue(UpdateChecker.isNewerVersion("2.0", than: "1.9.9"))
        XCTAssertFalse(UpdateChecker.isNewerVersion("1.0.0", than: "1.0.0"))
        XCTAssertFalse(UpdateChecker.isNewerVersion("v1.0.0", than: "1.0.1"))
    }

    func testUpdateReleaseParsesDMGAssetURL() throws {
        let json = """
        {
          "tag_name": "v1.0.2",
          "html_url": "https://github.com/p4cketw0lf/FolioRun/releases/tag/v1.0.2",
          "body": "Installer update",
          "assets": [
            {
              "name": "FolioRun.dmg",
              "browser_download_url": "https://github.com/p4cketw0lf/FolioRun/releases/download/v1.0.2/FolioRun.dmg"
            }
          ]
        }
        """
        let result = try UpdateChecker.parseRelease(data: Data(json.utf8), currentVersion: "1.0.1")
        guard case .updateAvailable(let info) = result else {
            return XCTFail("Expected .updateAvailable, got \(result)")
        }
        XCTAssertEqual(info.latestVersion, "1.0.2")
        XCTAssertEqual(
            info.dmgDownloadURL?.absoluteString,
            "https://github.com/p4cketw0lf/FolioRun/releases/download/v1.0.2/FolioRun.dmg"
        )
    }
}
