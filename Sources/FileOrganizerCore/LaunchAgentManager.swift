import Foundation

/// Manages a macOS LaunchAgent plist (`~/Library/LaunchAgents/com.fileorganizer.scheduler.plist`)
/// so scheduled jobs run automatically in the background even when the main window is closed.
public final class LaunchAgentManager: @unchecked Sendable {
    public static let label = "com.foliorun.scheduler"
    public static let loginLabel = "com.foliorun.login"

    private let fileManager: FileManager

    public init(fileManager: FileManager = .default) {
        self.fileManager = fileManager
    }

    public var plistURL: URL {
        launchAgentsDir.appendingPathComponent("\(Self.label).plist")
    }

    public var loginPlistURL: URL {
        launchAgentsDir.appendingPathComponent("\(Self.loginLabel).plist")
    }

    private var launchAgentsDir: URL {
        let library = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library")
        return library.appendingPathComponent("LaunchAgents", isDirectory: true)
    }

    public var isInstalled: Bool {
        fileManager.fileExists(atPath: plistURL.path)
    }

    public var isLaunchAtLoginInstalled: Bool {
        fileManager.fileExists(atPath: loginPlistURL.path)
    }

    public func install(executablePath: String? = Bundle.main.executablePath, intervalSeconds: Int = 3600) throws {
        guard let executablePath, !executablePath.isEmpty else {
            throw NSError(
                domain: "LaunchAgentManager",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Could not determine executable path for LaunchAgent."]
            )
        }

        let launchAgentsDir = plistURL.deletingLastPathComponent()
        if !fileManager.fileExists(atPath: launchAgentsDir.path) {
            try fileManager.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)
        }

        let logDir = fileManager.urls(for: .libraryDirectory, in: .userDomainMask).first?
            .appendingPathComponent("Logs/FolioRun", isDirectory: true)
        if let logDir, !fileManager.fileExists(atPath: logDir.path) {
            try? fileManager.createDirectory(at: logDir, withIntermediateDirectories: true)
        }

        let plist: [String: Any] = [
            "Label": Self.label,
            "ProgramArguments": [executablePath, "--run-scheduled"],
            "StartInterval": max(300, intervalSeconds),
            "RunAtLoad": true,
            "StandardOutPath": logDir?.appendingPathComponent("scheduler.log").path ?? "/tmp/foliorun.log",
            "StandardErrorPath": logDir?.appendingPathComponent("scheduler-err.log").path ?? "/tmp/foliorun-err.log"
        ]

        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: plistURL, options: .atomic)

        runLaunchctl(["unload", plistURL.path])
        runLaunchctl(["load", plistURL.path])
    }

    public func uninstall() throws {
        if fileManager.fileExists(atPath: plistURL.path) {
            runLaunchctl(["unload", plistURL.path])
            try fileManager.removeItem(at: plistURL)
        }
    }

    public func installLaunchAtLogin(executablePath: String? = Bundle.main.executablePath) throws {
        guard let executablePath, !executablePath.isEmpty else {
            throw NSError(
                domain: "LaunchAgentManager",
                code: 2,
                userInfo: [NSLocalizedDescriptionKey: "Could not determine executable path for Launch at Login."]
            )
        }

        if !fileManager.fileExists(atPath: launchAgentsDir.path) {
            try fileManager.createDirectory(at: launchAgentsDir, withIntermediateDirectories: true)
        }

        let plist: [String: Any] = [
            "Label": Self.loginLabel,
            "ProgramArguments": [executablePath, "--menu-bar-only"],
            "RunAtLoad": true,
            "KeepAlive": false
        ]

        let data = try PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0)
        try data.write(to: loginPlistURL, options: .atomic)
    }

    public func uninstallLaunchAtLogin() throws {
        if fileManager.fileExists(atPath: loginPlistURL.path) {
            try fileManager.removeItem(at: loginPlistURL)
        }
    }

    @discardableResult
    private func runLaunchctl(_ args: [String]) -> Int32 {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/launchctl")
        process.arguments = args
        process.standardOutput = Pipe()
        process.standardError = Pipe()
        do {
            try process.run()
            process.waitUntilExit()
            return process.terminationStatus
        } catch {
            return -1
        }
    }
}
