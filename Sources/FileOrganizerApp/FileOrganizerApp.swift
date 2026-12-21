import AppKit
import FileOrganizerCore
import Foundation
import SwiftUI
import UserNotifications

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        if CommandLine.arguments.contains("--menu-bar-only") {
            NSApp.setActivationPolicy(.accessory)
            DispatchQueue.main.async {
                for window in NSApp.windows where window.title == "FolioRun" {
                    window.close()
                }
            }
        }
    }
}

@main
struct FileOrganizerApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var viewModel = OrganizerViewModel()
    @Environment(\.openWindow) private var openWindow

    init() {
        if CommandLine.arguments.contains("--run-scheduled") {
            let store = JobStore()
            let engine = OrganizerEngine()
            let entries = (try? store.runDueScheduledJobs(using: engine)) ?? []
            DistributedNotificationCenter.default().postNotificationName(
                JobStore.dataDidChangeNotification,
                object: nil,
                userInfo: nil,
                deliverImmediately: true
            )
            let totalMoved = entries.reduce(0) { $0 + $1.moves.count }
            if totalMoved > 0, Bundle.main.bundleIdentifier != nil {
                let center = UNUserNotificationCenter.current()
                let content = UNMutableNotificationContent()
                content.title = "FolioRun"
                content.body = "Scheduled cleanup moved \(totalMoved) item(s)."
                content.sound = .default
                let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
                center.add(req)
                RunLoop.current.run(until: Date().addingTimeInterval(0.5))
            } else {
                RunLoop.current.run(until: Date().addingTimeInterval(0.1))
            }
            exit(0)
        }
    }

    var body: some Scene {
        WindowGroup("FolioRun", id: "main") {
            ContentView(viewModel: viewModel)
                .frame(minWidth: 820, minHeight: 560)
        }
        .defaultSize(width: 960, height: 660)
        .commands {
            CommandGroup(replacing: .appInfo) {
                Button("About FolioRun") {
                    viewModel.showAboutSheet = true
                }
            }
        }

        MenuBarExtra("FolioRun", systemImage: "folder.badge.gearshape") {
            MenuBarContent(viewModel: viewModel) {
                NSApp.setActivationPolicy(.regular)
                openWindow(id: "main")
                NSApp.activate(ignoringOtherApps: true)
            }
        }
    }
}

private struct MenuBarContent: View {
    @Bindable var viewModel: OrganizerViewModel
    let onOpenMainWindow: () -> Void

    var body: some View {
        let scheduledCount = viewModel.savedJobs.filter { $0.schedule.isEnabled }.count
        Text("Scheduled Jobs: \(scheduledCount)")
            .font(.caption)
            .foregroundStyle(.secondary)

        if let nextDate = nextScheduledDate {
            if nextDate <= Date() {
                Text("Next Due: Due now (\(nextDate.formatted(date: .abbreviated, time: .shortened)))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Next Due: \(nextDate.formatted(date: .abbreviated, time: .shortened))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }

        Divider()

        Button("Open FolioRun") {
            onOpenMainWindow()
        }

        Button("Run Due Scheduled Jobs Now") {
            viewModel.runDueJobsNow()
        }

        if let latest = viewModel.history.first, !latest.isUndone, !latest.moves.isEmpty {
            Button("Undo Last Run (\(latest.moves.count) files)") {
                viewModel.undoEntry(latest)
            }
        }

        Divider()

        Toggle("Launch at Login", isOn: Binding(
            get: { viewModel.launchAtLoginInstalled },
            set: { _ in viewModel.toggleLaunchAtLogin() }
        ))

        if let update = viewModel.availableUpdate {
            Button("Download Update (v\(update.latestVersion))…") {
                viewModel.openUpdateDownload()
            }
        } else {
            Button("Check for Updates…") {
                viewModel.checkForUpdates(userInitiated: true)
            }
        }

        Divider()

        Button("Quit") {
            NSApp.terminate(nil)
        }
    }

    private var nextScheduledDate: Date? {
        viewModel.savedJobs
            .compactMap { $0.schedule.nextRunDate }
            .min()
    }
}
