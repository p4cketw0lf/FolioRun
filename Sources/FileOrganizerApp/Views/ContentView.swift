import AppKit
import SwiftUI

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "System"
    case light = "Light"
    case dark = "Dark"

    var id: String { rawValue }

    var nsAppearance: NSAppearance? {
        switch self {
        case .system: return nil
        case .light: return NSAppearance(named: .aqua)
        case .dark: return NSAppearance(named: .darkAqua)
        }
    }
}

enum SidebarTab: String, CaseIterable, Identifiable {
    case organize = "Organize"
    case savedJobs = "Saved & Scheduled"
    case history = "History & Undo"
    case help = "User Guide"

    var id: String { rawValue }

    var iconName: String {
        switch self {
        case .organize: return "wand.and.stars"
        case .savedJobs: return "calendar.badge.clock"
        case .history: return "clock.arrow.circlepath"
        case .help: return "questionmark.circle"
        }
    }
}

struct ContentView: View {
    private static let buyMeACoffeeURL = URL(string: "https://buymeacoffee.com/thomasjohnston")!

    @Bindable var viewModel: OrganizerViewModel
    @State private var selectedTab: SidebarTab = .organize
    @State private var showPrivacySheet: Bool = false
    @AppStorage("appAppearance") private var appearanceRaw: String = AppAppearance.system.rawValue

    private var appearance: AppAppearance {
        AppAppearance(rawValue: appearanceRaw) ?? .system
    }

    var body: some View {
        NavigationSplitView {
            VStack(spacing: 0) {
                List(SidebarTab.allCases, selection: $selectedTab) { tab in
                    Label(tab.rawValue, systemImage: tab.iconName)
                        .tag(tab)
                }
                .listStyle(.sidebar)

                Divider()

                VStack(alignment: .leading, spacing: 10) {
                    Toggle("Launch at Login", isOn: Binding(
                        get: { viewModel.launchAtLoginInstalled },
                        set: { _ in viewModel.toggleLaunchAtLogin() }
                    ))
                    .toggleStyle(.switch)
                    .controlSize(.small)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Appearance")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Picker("Appearance", selection: $appearanceRaw) {
                            ForEach(AppAppearance.allCases) { mode in
                                Text(mode.rawValue).tag(mode.rawValue)
                            }
                        }
                        .pickerStyle(.segmented)
                        .labelsHidden()
                    }

                    HStack(spacing: 6) {
                        Button("v\(viewModel.currentAppVersion)") {
                            viewModel.showAboutSheet = true
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        .help("About FolioRun")
                        Text("•")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Button("Privacy") {
                            showPrivacySheet = true
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        Spacer()
                        Button(viewModel.isCheckingForUpdates ? "Checking…" : "Updates") {
                            viewModel.checkForUpdates(userInitiated: true)
                        }
                        .buttonStyle(.link)
                        .font(.caption)
                        .disabled(viewModel.isCheckingForUpdates)
                    }
                }
                .padding(12)
            }
            .navigationTitle("FolioRun")
        } detail: {
            VStack(spacing: 0) {
                if let update = viewModel.availableUpdate {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.green)
                        Text("FolioRun v\(update.latestVersion) is available")
                            .font(.callout.weight(.medium))
                        Spacer()
                        if viewModel.isDownloadingUpdate {
                            HStack(spacing: 6) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Downloading…")
                                    .font(.callout)
                                    .foregroundStyle(.secondary)
                            }
                        } else {
                            Button("Download Update") {
                                viewModel.openUpdateDownload()
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.small)
                        }
                        Button {
                            viewModel.availableUpdate = nil
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(.plain)
                        .disabled(viewModel.isDownloadingUpdate)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.green.opacity(0.12))
                    Divider()
                }

                if let status = viewModel.statusMessage {
                    HStack {
                        Image(systemName: "info.circle.fill")
                            .foregroundStyle(.blue)
                        Text(status)
                            .font(.callout)
                        Spacer()
                        if let latest = viewModel.lastRunEntry, !latest.isUndone, !latest.moves.isEmpty {
                            Button("Undo") {
                                viewModel.undoEntry(latest)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        Button {
                            viewModel.statusMessage = nil
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(Color.accentColor.opacity(0.08))
                    Divider()
                }

                switch selectedTab {
                case .organize:
                    JobBuilderView(viewModel: viewModel)
                case .savedJobs:
                    SavedJobsView(viewModel: viewModel) {
                        selectedTab = .organize
                    }
                case .history:
                    HistoryView(viewModel: viewModel)
                case .help:
                    HelpView(onShowPrivacy: { showPrivacySheet = true })
                }
            }
        }
        .toolbar {
            ToolbarItem(placement: .automatic) {
                Button {
                    NSWorkspace.shared.open(Self.buyMeACoffeeURL)
                } label: {
                    Image(systemName: "cup.and.saucer.fill")
                        .foregroundStyle(.orange)
                }
                .help("Buy Me a Coffee")
            }
        }
        .sheet(isPresented: $viewModel.showPreviewSheet) {
            DryRunPreviewSheet(viewModel: viewModel)
        }
        .sheet(isPresented: $showPrivacySheet) {
            PrivacyPolicySheet()
        }
        .sheet(isPresented: $viewModel.showAboutSheet) {
            AboutSheet(viewModel: viewModel) {
                showPrivacySheet = true
            }
        }
        .onAppear {
            NSApp.appearance = appearance.nsAppearance
        }
        .task {
            viewModel.checkForUpdates(userInitiated: false)
        }
        .onChange(of: appearanceRaw) { _, _ in
            NSApp.appearance = appearance.nsAppearance
        }
    }
}
