import AppKit
import SwiftUI

struct AboutSheet: View {
    @Bindable var viewModel: OrganizerViewModel
    let onShowPrivacy: () -> Void
    @Environment(\.dismiss) private var dismiss

    private let repoURL = URL(string: "https://github.com/p4cketw0lf/FolioRun")!
    private let issuesURL = URL(string: "https://github.com/p4cketw0lf/FolioRun/issues")!
    private let buyMeACoffeeURL = URL(string: "https://buymeacoffee.com/thomasjohnston")!

    var body: some View {
        VStack(spacing: 16) {
            if let icon = NSApp.applicationIconImage {
                Image(nsImage: icon)
                    .resizable()
                    .frame(width: 84, height: 84)
            }

            VStack(spacing: 4) {
                Text("FolioRun")
                    .font(.title.bold())
                Text("Version \(viewModel.currentAppVersion)")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Text("By p4cketw0lf")
                    .font(.callout.weight(.medium))
                    .padding(.top, 2)
            }

            Text("Native macOS file organizer with Dry Run previews, scheduled background jobs, and one-click Undo.")
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)

            Divider()

            VStack(spacing: 8) {
                HStack(spacing: 10) {
                    Button {
                        NSWorkspace.shared.open(repoURL)
                    } label: {
                        Label("GitHub Repository", systemImage: "link")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)

                    Button {
                        NSWorkspace.shared.open(issuesURL)
                    } label: {
                        Label("Report an Issue", systemImage: "exclamationmark.bubble")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                HStack(spacing: 10) {
                    Button {
                        dismiss()
                        DispatchQueue.main.async {
                            onShowPrivacy()
                        }
                    } label: {
                        Label("Privacy Policy", systemImage: "hand.raised")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)

                    Button {
                        viewModel.checkForUpdates(userInitiated: true)
                        dismiss()
                    } label: {
                        Label("Check for Updates", systemImage: "arrow.triangle.2.circlepath")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.bordered)
                }

                Button {
                    NSWorkspace.shared.open(buyMeACoffeeURL)
                } label: {
                    Label("Buy Me a Coffee", systemImage: "cup.and.saucer.fill")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(.orange)
            }

            HStack {
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(.top, 4)
        }
        .padding(24)
        .frame(width: 390)
    }
}
