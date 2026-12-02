import SwiftUI

struct PrivacyPolicySheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "hand.raised.fill")
                        .font(.title2)
                        .foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("FolioRun Privacy Policy")
                            .font(.title2.bold())
                        Text("Last updated: December 2026")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .padding(20)

            Divider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("FolioRun is designed to run entirely on your Mac. We do not collect, store, sell, or share any of your personal information or files.")
                        .font(.callout.weight(.medium))
                        .padding(12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.accentColor.opacity(0.08), in: RoundedRectangle(cornerRadius: 8))

                    policySection(
                        title: "1. Local-Only File Processing",
                        bodyText: "All file scanning, organizing, scheduling, and undo operations take place strictly on your Mac. Your filenames, folder paths, file contents, saved jobs, custom categories, ignored-file list, and run history never leave your device."
                    )

                    policySection(
                        title: "2. Local Data Storage",
                        bodyText: "FolioRun stores its settings, saved jobs, custom presets, ignored paths, and move history locally in ~/Library/Application Support/FolioRun/. If you enable the Background Runner or Launch at Login, FolioRun creates standard macOS LaunchAgent files in ~/Library/LaunchAgents/ and scheduler logs in ~/Library/Logs/FolioRun/. You can delete these files at any time."
                    )

                    policySection(
                        title: "3. No Analytics, Ads, or Accounts",
                        bodyText: "FolioRun does not require an account and includes no third-party analytics, advertising SDKs, telemetry, or automated crash reporting."
                    )

                    policySection(
                        title: "4. Update Checks (Single Network Request)",
                        bodyText: "FolioRun makes one read-only HTTPS request to GitHub's public Releases API (api.github.com/repos/p4cketw0lf/FolioRun/releases/latest) on launch or when you click Check for Updates. This request sends only a standard app version header (e.g. FolioRun/1.0.0) and transmits no personal data, filenames, or usage metrics. GitHub's own Privacy Statement applies to that network request."
                    )

                    policySection(
                        title: "5. macOS Folder Permissions",
                        bodyText: "macOS asks for your permission before FolioRun accesses protected folders such as Desktop, Downloads, or Documents. You can revoke this access anytime in System Settings → Privacy & Security → Files & Folders."
                    )

                    policySection(
                        title: "6. Contact",
                        bodyText: "Questions about this policy can be submitted via the project's GitHub repository (github.com/p4cketw0lf/FolioRun)."
                    )
                }
                .padding(20)
            }
        }
        .frame(minWidth: 560, minHeight: 480)
    }

    private func policySection(title: String, bodyText: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.headline)
            Text(bodyText)
                .font(.callout)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
