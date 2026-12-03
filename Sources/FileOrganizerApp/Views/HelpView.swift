import SwiftUI

struct HelpView: View {
    var onShowPrivacy: (() -> Void)? = nil

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("FolioRun User Guide")
                        .font(.largeTitle.bold())
                    Text("Everything you need to know to organize, schedule, and safely undo file cleanups on your Mac.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }

                guideSection(
                    title: "Getting Started & Permissions",
                    icon: "lock.shield",
                    items: [
                        "Install Location: Copy FolioRun.app into your /Applications folder. If you enable the Background Runner, turn it off and back on once from the /Applications copy so the scheduler points there.",
                        "Folder Access: The first time FolioRun scans Desktop, Downloads, or Documents, macOS will ask you to allow access. Approve this once so manual and scheduled runs work."
                    ]
                )

                guideSection(
                    title: "One-Time vs. Saved / Scheduled Jobs",
                    icon: "calendar.badge.clock",
                    items: [
                        "One-Time Job: Runs immediately without cluttering your Saved Jobs list. You can still check 'Also save this job for future reuse' in the Dry Run Preview if you change your mind.",
                        "Saved / Scheduled Job: Give the job a name and choose a schedule: Interval (every X hours or days), Daily at a specific time, Weekly on selected days of the week + time, or Monthly on a specific day (1-28) + time. A live 'Next run' label shows exactly when it will fire next, or you can turn off the schedule to keep it as a reusable manual job.",
                        "Preview First: Both modes always show a Dry Run Preview before any files are moved."
                    ]
                )

                guideSection(
                    title: "Step 1: Source Folders",
                    icon: "folder",
                    items: [
                        "Click 'Add Folders…' to pick any folders on your Mac, or use the quick buttons (Downloads, Desktop, Documents).",
                        "You can select multiple folders at once, which is especially useful when gathering a specific file type (like .dmg installers) from several places."
                    ]
                )

                guideSection(
                    title: "Step 2: File Types & Custom Extensions",
                    icon: "doc.on.doc",
                    items: [
                        "Nothing is selected by default so you never accidentally move file types you didn't intend to.",
                        "Click any built-in preset (Installers, Mac Applications, Archives, Images, Documents, Audio, Video, Code & Data) to include it.",
                        "Use 'Quick Custom Extensions' (comma-separated, e.g. 3mf, stl) with 'Custom Folder Name' for one-off extensions, or click '+ New Preset…' to save your own reusable category."
                    ]
                )

                guideSection(
                    title: "Step 3: Where Files Should Go",
                    icon: "arrow.triangle.branch",
                    items: [
                        "Organize In-Place (Subfolders): Creates category subfolders (e.g. Downloads/Installers, Downloads/Archives) inside each selected source folder.",
                        "Clean Up / Consolidate to One Folder: Scans all selected source folders and moves matching files into a single destination folder you choose.",
                        "Mac Applications (.app): When .app is selected, you can choose to move .app bundles straight to /Applications instead of a subfolder."
                    ]
                )

                guideSection(
                    title: "Step 4: Safety, Filters & Always Ignore",
                    icon: "shield.checkered",
                    items: [
                        "Collision Policy: Choose what happens if a file with the same name already exists in the destination (Rename to 'file (2).ext', Skip, Replace If Newer, or Trash Duplicate If Identical).",
                        "Minimum File Age: Wait X hours before moving recently downloaded/modified files.",
                        "Top-Level Only (Default): Only scans files directly inside your chosen folders so unzipped folders or code projects aren't torn apart.",
                        "Active Download Protection: Automatically skips hidden files, .DS_Store, and incomplete browser downloads (.crdownload, .download, .part, .tmp).",
                        "Always Ignore List: Right-click any file in the Dry Run Preview and choose 'Always Ignore This File' to permanently exclude it. Manage ignored files under Step 4."
                    ]
                )

                guideSection(
                    title: "Dry Run Preview & New Folders",
                    icon: "checkmark.circle",
                    items: [
                        "The Destination Folders box at the top shows every target folder, how many files will move there, and whether it already exists or will be created.",
                        "If new folders will be created, you must check the confirmation box before 'Run Now' is enabled.",
                        "Uncheck individual files in the list if you want to leave specific items where they are."
                    ]
                )

                guideSection(
                    title: "Background Scheduler, Menu Bar & Appearance",
                    icon: "gearshape.2",
                    items: [
                        "Background Runner: In 'Saved & Scheduled', click 'Enable Background Runner' to install a macOS LaunchAgent that checks every 15 minutes for due jobs, even when the main window is closed. If your Mac was asleep at a scheduled time, the job runs automatically on the next check after wake.",
                        "Launch at Login: Toggle 'Launch at Login' at the bottom of the left sidebar (or in the top menu bar dropdown) to start FolioRun quietly in the menu bar whenever you log into your Mac.",
                        "Menu Bar Companion: Click the folder-gear icon in the top macOS menu bar to see your next scheduled run, run due jobs immediately, or undo the last run.",
                        "Appearance: Switch between System, Light, and Dark mode anytime using the Appearance picker at the bottom of the left sidebar."
                    ]
                )

                guideSection(
                    title: "History & One-Click Undo",
                    icon: "clock.arrow.circlepath",
                    items: [
                        "Every run is logged in the 'History & Undo' tab with timestamps and exact From → To paths.",
                        "Click 'Undo Run' on any completed entry to move all files from that run back to their original locations."
                    ]
                )

                if let onShowPrivacy {
                    HStack {
                        Label("FolioRun runs 100% locally with zero tracking or analytics.", systemImage: "hand.raised")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("View Privacy Policy…") {
                            onShowPrivacy()
                        }
                        .buttonStyle(.bordered)
                    }
                    .padding(12)
                    .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
                }
            }
            .padding(24)
        }
        .navigationTitle("User Guide")
    }

    private func guideSection(title: String, icon: String, items: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(Color.accentColor)
                Text(title)
                    .font(.title3.weight(.semibold))
            }

            VStack(alignment: .leading, spacing: 6) {
                ForEach(items, id: \.self) { item in
                    HStack(alignment: .top, spacing: 8) {
                        Text("•")
                            .foregroundStyle(Color.accentColor)
                            .fontWeight(.bold)
                        Text(item)
                            .font(.callout)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color.secondary.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
        }
    }
}
