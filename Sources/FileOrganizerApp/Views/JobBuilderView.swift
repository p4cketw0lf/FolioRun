import FileOrganizerCore
import SwiftUI

struct JobBuilderView: View {
    @Bindable var viewModel: OrganizerViewModel
    @State private var customExtensionsInput: String = ""
    @State private var showNewCategorySheet = false
    @State private var showIgnoredFilesSheet = false

    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    headerSection
                    jobModeSection
                    foldersSection
                    fileTypesSection
                    modeSection
                    safetyOptionsSection
                }
                .padding(20)
            }

            Divider()

            actionBar
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(.bar)
        }
        .onAppear {
            customExtensionsInput = viewModel.draftJob.customExtensions.joined(separator: ", ")
        }
        .sheet(isPresented: $showNewCategorySheet) {
            NewCategorySheet { name, folderName, exts in
                viewModel.addCustomCategory(name: name, folderName: folderName, extensionsText: exts)
            }
        }
        .sheet(isPresented: $showIgnoredFilesSheet) {
            IgnoredFilesSheet(viewModel: viewModel)
        }
    }

    // MARK: - Sections

    private var headerSection: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(viewModel.editingSavedJobId == nil ? "Organize Files" : "Editing Saved Job: \(viewModel.draftJob.name)")
                    .font(.title2.bold())
                Text("Choose whether to run a one-time cleanup or set up a saved/scheduled job, then preview all changes.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if viewModel.editingSavedJobId != nil {
                Button("New Job") {
                    viewModel.startNewOneTimeJob()
                    customExtensionsInput = ""
                }
                .buttonStyle(.bordered)
            }
        }
    }

    private var jobModeSection: some View {
        SectionCard(
            stepNumber: nil,
            title: "Job Type & Schedule",
            systemImage: "calendar.badge.clock",
            summary: jobModeSummary
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Job Type", selection: $viewModel.jobCreationMode) {
                    ForEach(JobCreationMode.allCases) { mode in
                        Text(mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .onChange(of: viewModel.jobCreationMode) { _, newMode in
                    if newMode == .scheduled {
                        viewModel.draftJob.schedule.isEnabled = true
                        if viewModel.draftJob.name == "One-Time Cleanup" {
                            viewModel.draftJob.name = "Scheduled Cleanup"
                        }
                    } else {
                        viewModel.draftJob.schedule.isEnabled = false
                    }
                }

                if viewModel.jobCreationMode == .oneTime {
                    Text("Runs once without saving to your job list (you can still choose to save it in the preview).")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                } else {
                    HStack {
                        Text("Job Name:")
                            .frame(width: 90, alignment: .leading)
                        TextField("e.g. Weekly Downloads Cleanup", text: $viewModel.draftJob.name)
                            .textFieldStyle(.roundedBorder)
                    }

                    Toggle("Run automatically on a schedule", isOn: $viewModel.draftJob.schedule.isEnabled)

                    if viewModel.draftJob.schedule.isEnabled {
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text("Frequency:")
                                    .frame(width: 90, alignment: .leading)
                                Picker("Frequency", selection: $viewModel.draftJob.schedule.frequency) {
                                    ForEach(ScheduleFrequency.allCases) { freq in
                                        Text(freq.displayName).tag(freq)
                                    }
                                }
                                .labelsHidden()
                                .pickerStyle(.segmented)
                                .frame(maxWidth: 340)
                            }

                            switch viewModel.draftJob.schedule.frequency {
                            case .interval:
                                HStack(spacing: 12) {
                                    Text("Run every:")
                                        .frame(width: 90, alignment: .leading)
                                    Stepper(
                                        value: $viewModel.draftJob.schedule.intervalValue,
                                        in: 1...90
                                    ) {
                                        Text("\(viewModel.draftJob.schedule.intervalValue)")
                                            .monospacedDigit()
                                            .frame(minWidth: 26, alignment: .trailing)
                                    }
                                    Picker("Unit", selection: $viewModel.draftJob.schedule.intervalUnit) {
                                        ForEach(ScheduleIntervalUnit.allCases) { unit in
                                            Text(unit.displayName).tag(unit)
                                        }
                                    }
                                    .labelsHidden()
                                    .frame(width: 95)
                                }

                            case .daily:
                                HStack {
                                    Text("Time:")
                                        .frame(width: 90, alignment: .leading)
                                    DatePicker(
                                        "Time",
                                        selection: scheduleTimeBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .labelsHidden()
                                }

                            case .weekly:
                                HStack(alignment: .center, spacing: 6) {
                                    Text("Days:")
                                        .frame(width: 90, alignment: .leading)
                                    ForEach(weekdayOptions, id: \.number) { day in
                                        let isSelected = viewModel.draftJob.schedule.weekdays.contains(day.number)
                                        Button {
                                            toggleWeekday(day.number)
                                        } label: {
                                            Text(day.shortLabel)
                                                .font(.caption.weight(.semibold))
                                                .frame(width: 28, height: 26)
                                                .background(
                                                    isSelected ? Color.accentColor : Color.secondary.opacity(0.14),
                                                    in: RoundedRectangle(cornerRadius: 6)
                                                )
                                                .foregroundStyle(isSelected ? .white : .primary)
                                        }
                                        .buttonStyle(.plain)
                                        .help(day.fullName)
                                    }
                                }

                                HStack {
                                    Text("Time:")
                                        .frame(width: 90, alignment: .leading)
                                    DatePicker(
                                        "Time",
                                        selection: scheduleTimeBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .labelsHidden()
                                }

                            case .monthly:
                                HStack(spacing: 16) {
                                    Text("Day:")
                                        .frame(width: 90, alignment: .leading)
                                    Stepper(
                                        value: $viewModel.draftJob.schedule.dayOfMonth,
                                        in: 1...28
                                    ) {
                                        Text("Day \(viewModel.draftJob.schedule.dayOfMonth) of month")
                                            .monospacedDigit()
                                    }
                                    .frame(width: 175)

                                    DatePicker(
                                        "Time",
                                        selection: scheduleTimeBinding,
                                        displayedComponents: .hourAndMinute
                                    )
                                    .labelsHidden()
                                }
                            }

                            if let nextDate = viewModel.draftJob.schedule.nextPreviewDate() {
                                Label(
                                    "Next run: \(nextDate.formatted(date: .abbreviated, time: .shortened))",
                                    systemImage: "clock"
                                )
                                .font(.caption.weight(.medium))
                                .foregroundStyle(.secondary)
                            }

                            if !viewModel.launchAgentInstalled {
                                Label(
                                    "Tip: Enable the Background Runner in 'Saved & Scheduled' so scheduled jobs run automatically.",
                                    systemImage: "info.circle"
                                )
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            }
                        }
                    } else {
                        Text("Saved as a manual reusable job (no automatic schedule).")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var foldersSection: some View {
        SectionCard(
            stepNumber: 1,
            title: "Source Folders (Multiple Allowed)",
            systemImage: "folder",
            summary: foldersSummary
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Button {
                        viewModel.pickSourceFolders()
                    } label: {
                        Label("Add Folders…", systemImage: "folder.badge.plus")
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Downloads") { viewModel.addQuickFolder(.downloadsDirectory) }
                    Button("Desktop") { viewModel.addQuickFolder(.desktopDirectory) }
                    Button("Documents") { viewModel.addQuickFolder(.documentDirectory) }
                }

                if viewModel.draftJob.sourceFolders.isEmpty {
                    Text("No folders selected yet. Add one or more folders above.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                } else {
                    VStack(spacing: 6) {
                        ForEach(viewModel.draftJob.sourceFolders) { folder in
                            HStack {
                                Image(systemName: "folder.fill")
                                    .foregroundStyle(.blue)
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(folder.displayName)
                                        .fontWeight(.medium)
                                    Text(folder.path)
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Button {
                                    viewModel.removeSourceFolder(folder)
                                } label: {
                                    Image(systemName: "trash")
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                            }
                            .padding(8)
                            .background(Color.secondary.opacity(0.07), in: RoundedRectangle(cornerRadius: 6))
                        }
                    }
                }
            }
        }
    }

    private var fileTypesSection: some View {
        SectionCard(
            stepNumber: 2,
            title: "File Types & Suggested Folders",
            systemImage: "doc.on.doc",
            summary: fileTypesSummary
        ) {
            VStack(alignment: .leading, spacing: 12) {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 220), spacing: 10)], spacing: 10) {
                    ForEach(viewModel.allCategories) { category in
                        let selected = viewModel.isCategorySelected(category)
                        let tint = categoryTint(for: category)
                        Button {
                            viewModel.toggleCategory(category)
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(selected ? tint : Color.secondary.opacity(0.6))
                                Image(systemName: category.iconName)
                                    .font(.callout.weight(.semibold))
                                    .foregroundStyle(tint)
                                    .frame(width: 28, height: 28)
                                    .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 7))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(category.name)
                                        .fontWeight(.medium)
                                        .lineLimit(1)
                                    Text(category.extensions.map { ".\($0)" }.joined(separator: ", "))
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                }
                                Spacer()
                            }
                            .padding(8)
                            .background(
                                selected ? tint.opacity(0.12) : Color.secondary.opacity(0.06),
                                in: RoundedRectangle(cornerRadius: 9)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 9)
                                    .stroke(selected ? tint.opacity(0.55) : Color.secondary.opacity(0.12), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .help("\(category.name): \(category.extensions.map { ".\($0)" }.joined(separator: ", "))")
                        .contextMenu {
                            if !category.isBuiltIn {
                                Button("Delete Custom Category", role: .destructive) {
                                    viewModel.deleteCustomCategory(category)
                                }
                            }
                        }
                    }
                }

                Divider()

                HStack(alignment: .bottom, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Quick Custom Extensions (comma-separated, e.g. 3mf, dmg, log)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("e.g. 3mf, stl, torrent", text: $customExtensionsInput)
                            .textFieldStyle(.roundedBorder)
                            .onChange(of: customExtensionsInput) { _, newValue in
                                viewModel.draftJob.customExtensions = newValue
                                    .split(separator: ",")
                                    .map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
                                    .filter { !$0.isEmpty }
                            }
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Custom Folder Name")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("e.g. 3D Prints", text: $viewModel.draftJob.customFolderName)
                            .textFieldStyle(.roundedBorder)
                            .frame(width: 160)
                    }

                    Button {
                        showNewCategorySheet = true
                    } label: {
                        Label("New Preset…", systemImage: "plus")
                    }
                }
            }
        }
    }

    private var modeSection: some View {
        SectionCard(
            stepNumber: 3,
            title: "Where Files Should Go",
            systemImage: "arrow.triangle.branch",
            summary: viewModel.draftJob.mode == .inPlaceSubfolders ? "In-Place" : "Consolidate"
        ) {
            VStack(alignment: .leading, spacing: 12) {
                Picker("Mode", selection: $viewModel.draftJob.mode) {
                    ForEach(OrganizationMode.allCases, id: \.self) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }
                .pickerStyle(.radioGroup)

                Text(viewModel.draftJob.mode.subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                if viewModel.draftJob.mode == .consolidateToFolder {
                    Divider()
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Destination Folder")
                                .font(.subheadline.weight(.medium))
                            Text(viewModel.draftJob.consolidateDestination?.path ?? "Not selected")
                                .font(.caption)
                                .foregroundStyle(viewModel.draftJob.consolidateDestination == nil ? .red : .secondary)
                        }
                        Spacer()
                        Button("Choose Folder…") {
                            viewModel.pickConsolidateDestination()
                        }
                    }

                    Toggle("Create category subfolders inside destination", isOn: $viewModel.draftJob.createSubfoldersInConsolidate)
                }

                if isAppExtensionSelected {
                    Divider()
                    Toggle("Move .app bundles straight to /Applications instead of a subfolder",
                           isOn: $viewModel.draftJob.moveAppsToApplicationsFolder)
                }
            }
        }
    }

    private var isAppExtensionSelected: Bool {
        viewModel.draftJob.selectedCategories.contains(where: { $0.extensions.contains("app") }) ||
        viewModel.draftJob.customExtensions.contains("app")
    }

    private var safetyOptionsSection: some View {
        SectionCard(
            stepNumber: 4,
            title: "Safety & Filters",
            systemImage: "shield.checkered",
            summary: safetySummary
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("If destination file exists:")
                        .frame(width: 170, alignment: .leading)
                    Picker("", selection: $viewModel.draftJob.collisionPolicy) {
                        ForEach(CollisionPolicy.allCases, id: \.self) { policy in
                            Text(policy.displayName).tag(policy)
                        }
                    }
                    .labelsHidden()
                }

                HStack {
                    Text("Minimum file age:")
                        .frame(width: 170, alignment: .leading)
                    Stepper(value: $viewModel.draftJob.minimumAgeHours, in: 0...720, step: 1) {
                        Text(viewModel.draftJob.minimumAgeHours == 0
                             ? "Any age (move immediately)"
                             : "Older than \(viewModel.draftJob.minimumAgeHours) hour(s)")
                    }
                }

                Toggle("Include subfolders inside source directories (off by default to protect project folders)",
                       isOn: $viewModel.draftJob.includeSubdirectories)

                if !viewModel.ignoredPaths.isEmpty {
                    Divider()
                    HStack {
                        Label("\(viewModel.ignoredPaths.count) file(s) on your Always Ignore list", systemImage: "eye.slash")
                            .font(.callout)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("Manage Ignored…") {
                            showIgnoredFilesSheet = true
                        }
                        .controlSize(.small)
                    }
                }
            }
        }
    }

    // MARK: - Schedule Helpers

    private var scheduleTimeBinding: Binding<Date> {
        Binding(
            get: {
                var comps = DateComponents()
                comps.hour = viewModel.draftJob.schedule.hour
                comps.minute = viewModel.draftJob.schedule.minute
                return Calendar.current.date(from: comps) ?? Date()
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                viewModel.draftJob.schedule.hour = comps.hour ?? 9
                viewModel.draftJob.schedule.minute = comps.minute ?? 0
            }
        )
    }

    private var weekdayOptions: [(number: Int, shortLabel: String, fullName: String)] {
        [
            (1, "S", "Sunday"),
            (2, "M", "Monday"),
            (3, "T", "Tuesday"),
            (4, "W", "Wednesday"),
            (5, "T", "Thursday"),
            (6, "F", "Friday"),
            (7, "S", "Saturday")
        ]
    }

    private func toggleWeekday(_ number: Int) {
        var current = Set(viewModel.draftJob.schedule.weekdays)
        if current.contains(number) {
            // Keep at least one weekday selected.
            if current.count > 1 {
                current.remove(number)
            }
        } else {
            current.insert(number)
        }
        viewModel.draftJob.schedule.weekdays = current.sorted()
    }

    // MARK: - Section Summary Pills

    private var jobModeSummary: String {
        if viewModel.jobCreationMode == .oneTime {
            return "One-Time"
        }
        return viewModel.draftJob.schedule.isEnabled
            ? viewModel.draftJob.schedule.summaryDescription
            : "Manual Saved"
    }

    private var foldersSummary: String {
        let count = viewModel.draftJob.sourceFolders.count
        return count == 1 ? "1 folder" : "\(count) folders"
    }

    private var fileTypesSummary: String {
        let catCount = viewModel.draftJob.selectedCategories.count
        let extCount = viewModel.draftJob.customExtensions.count
        switch (catCount, extCount) {
        case (0, 0): return "None selected"
        case (_, 0): return catCount == 1 ? "1 category" : "\(catCount) categories"
        case (0, _): return extCount == 1 ? "1 custom ext" : "\(extCount) custom exts"
        default: return "\(catCount) cat + \(extCount) custom"
        }
    }

    private var safetySummary: String {
        let age = viewModel.draftJob.minimumAgeHours == 0 ? "Any age" : "\(viewModel.draftJob.minimumAgeHours)h+ old"
        let depth = viewModel.draftJob.includeSubdirectories ? "Recursive" : "Top-level"
        return "\(age) • \(depth)"
    }

    private func categoryTint(for category: FileTypeCategory) -> Color {
        switch category.iconName {
        case "shippingbox": return .orange
        case "app.badge": return .blue
        case "doc.zipper": return .purple
        case "photo.on.rectangle": return .pink
        case "doc.text": return .teal
        case "music.note": return .red
        case "film": return .indigo
        case "chevron.left.forwardslash.chevron.right": return .green
        default: return .accentColor
        }
    }

    private var hasFileTypesSelected: Bool {
        !viewModel.draftJob.selectedCategories.isEmpty || !viewModel.draftJob.customExtensions.isEmpty
    }

    private var actionBar: some View {
        HStack {
            if viewModel.jobCreationMode == .scheduled {
                Button("Save Without Running") {
                    viewModel.saveDraftJob()
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.draftJob.sourceFolders.isEmpty || !hasFileTypesSelected)
            }

            Spacer()

            Button {
                viewModel.scanPreview()
            } label: {
                Label(
                    viewModel.jobCreationMode == .scheduled ? "Preview & Save / Run…" : "Preview & Run…",
                    systemImage: "play.fill"
                )
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(viewModel.draftJob.sourceFolders.isEmpty || !hasFileTypesSelected)
        }
        .padding(.top, 4)
    }
}

// MARK: - Section Card Component

private struct SectionCard<Content: View>: View {
    let stepNumber: Int?
    let title: String
    let systemImage: String
    let summary: String?
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 10) {
                if let stepNumber {
                    Text("\(stepNumber)")
                        .font(.callout.bold())
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color.accentColor, in: Circle())
                } else {
                    Image(systemName: systemImage)
                        .font(.callout.weight(.semibold))
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(Color.accentColor, in: RoundedRectangle(cornerRadius: 6))
                }

                Text(title)
                    .font(.title3.weight(.semibold))

                Spacer()

                if let summary {
                    Text(summary)
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.secondary.opacity(0.14), in: Capsule())
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(Color.secondary.opacity(0.06))

            Divider()

            content
                .padding(14)
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.55), in: RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.secondary.opacity(0.16), lineWidth: 1)
        )
    }
}

// MARK: - Dry Run Preview Sheet

struct DryRunPreviewSheet: View {
    @Bindable var viewModel: OrganizerViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var alsoSaveJob: Bool = false
    @State private var confirmCreateNewFolders: Bool = false

    private var destinationSummaries: [DestinationFolderSummary] {
        OrganizerEngine.destinationSummaries(for: viewModel.plannedMoves)
    }

    private var newFolderCount: Int {
        destinationSummaries.filter { !$0.exists }.count
    }

    private var canRunNow: Bool {
        let hasActiveMoves = viewModel.plannedMoves.contains { $0.isIncluded && $0.actionKind != .skip }
        let foldersConfirmed = newFolderCount == 0 || confirmCreateNewFolders
        return hasActiveMoves && foldersConfirmed
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Dry Run Preview")
                        .font(.title2.bold())
                    let activeCount = viewModel.plannedMoves.filter { $0.isIncluded && $0.actionKind != .skip }.count
                    Text("\(activeCount) item(s) ready to organize • \(newFolderCount) new folder(s) to create • \(viewModel.skippedByFilterCount) skipped")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Close") { dismiss() }
            }

            if !destinationSummaries.isEmpty {
                GroupBox {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(destinationSummaries) { dest in
                            HStack(spacing: 8) {
                                Image(systemName: dest.exists ? "folder.fill" : "folder.badge.plus")
                                    .foregroundStyle(dest.exists ? .blue : .green)

                                Text(abbreviatePath(dest.url))
                                    .font(.callout.monospaced())
                                    .lineLimit(1)
                                    .truncationMode(.middle)

                                Text("\(dest.fileCount) file\(dest.fileCount == 1 ? "" : "s")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)

                                Text(dest.exists ? "Exists" : "New (will create)")
                                    .font(.caption2.weight(.semibold))
                                    .padding(.horizontal, 7)
                                    .padding(.vertical, 2)
                                    .background(
                                        (dest.exists ? Color.blue : Color.green).opacity(0.16),
                                        in: Capsule()
                                    )
                                    .foregroundStyle(dest.exists ? .blue : .green)

                                Spacer()

                                if dest.exists {
                                    Button("Show in Finder") {
                                        NSWorkspace.shared.activateFileViewerSelecting([dest.url])
                                    }
                                    .buttonStyle(.bordered)
                                    .controlSize(.mini)
                                }
                            }
                        }

                        if newFolderCount > 0 {
                            Divider()
                            Toggle(isOn: $confirmCreateNewFolders) {
                                Text("Allow creating \(newFolderCount) new folder\(newFolderCount == 1 ? "" : "s") listed above")
                                    .font(.callout.weight(.medium))
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(6)
                } label: {
                    Label("Destination Folders (Where Your Files Will Go)", systemImage: "folder.fill")
                        .font(.subheadline.weight(.semibold))
                }
            }

            if !viewModel.scanWarnings.isEmpty {
                ForEach(viewModel.scanWarnings, id: \.self) { warning in
                    Label(warning, systemImage: "exclamationmark.triangle.fill")
                        .foregroundStyle(.orange)
                        .font(.callout)
                }
            }

            if viewModel.plannedMoves.isEmpty {
                ContentUnavailableView(
                    "Nothing to Move",
                    systemImage: "checkmark.circle",
                    description: Text("No matching files were found in the selected folders with the current filters.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach($viewModel.plannedMoves) { $move in
                        HStack(spacing: 10) {
                            Toggle("", isOn: $move.isIncluded)
                                .labelsHidden()
                                .disabled(move.actionKind == .skip)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack {
                                    Text(move.fileName)
                                        .fontWeight(.medium)
                                    Text(move.categoryName)
                                        .font(.caption2)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(Color.accentColor.opacity(0.15), in: Capsule())
                                    if let reason = move.reason {
                                        Text(reason)
                                            .font(.caption2)
                                            .foregroundStyle(move.actionKind == .skip ? .orange : .secondary)
                                    }
                                }
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("From: \(abbreviatePath(move.sourceURL.deletingLastPathComponent()))")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                    Text("To: \(abbreviatePath(move.destinationURL.deletingLastPathComponent()))/\(move.destinationURL.lastPathComponent)")
                                        .font(.caption.weight(.medium))
                                        .foregroundStyle(.primary)
                                }
                            }
                            Spacer()
                            Text(ByteCountFormatter.string(fromByteCount: move.fileSize, countStyle: .file))
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .opacity(move.actionKind == .skip ? 0.5 : 1.0)
                        .contextMenu {
                            Button("Always Ignore This File") {
                                viewModel.alwaysIgnore(move: move)
                            }
                        }
                    }
                }
                .listStyle(.bordered)

                Text("Tip: Right-click any row to permanently add that file to your Always Ignore list.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            HStack {
                if viewModel.jobCreationMode == .oneTime && viewModel.editingSavedJobId == nil {
                    Toggle("Also save this job for future reuse", isOn: $alsoSaveJob)
                }
                Spacer()
                Button("Cancel") { dismiss() }
                if viewModel.jobCreationMode == .scheduled {
                    Button("Save Schedule Only") {
                        viewModel.saveDraftJob()
                        dismiss()
                    }
                    .buttonStyle(.bordered)
                }
                Button(viewModel.jobCreationMode == .scheduled ? "Save & Run Now" : "Run Now") {
                    let shouldSave = viewModel.jobCreationMode == .scheduled || alsoSaveJob || viewModel.editingSavedJobId != nil
                    viewModel.executePlannedMoves(saveJob: shouldSave)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!canRunNow)
            }
        }
        .padding(20)
        .frame(minWidth: 740, minHeight: 500)
    }

    private func abbreviatePath(_ url: URL) -> String {
        (url.path as NSString).abbreviatingWithTildeInPath
    }
}

// MARK: - New Custom Category Sheet

private struct NewCategorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""
    @State private var folderName = ""
    @State private var extensionsText = ""
    let onAdd: (String, String, String) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New File Type Category")
                .font(.title3.bold())
            TextField("Category Name (e.g. 3D Models)", text: $name)
                .textFieldStyle(.roundedBorder)
            TextField("Subfolder Name (defaults to Category Name)", text: $folderName)
                .textFieldStyle(.roundedBorder)
            TextField("Extensions (comma-separated, e.g. stl, obj, 3mf)", text: $extensionsText)
                .textFieldStyle(.roundedBorder)

            HStack {
                Spacer()
                Button("Cancel") { dismiss() }
                Button("Add Category") {
                    onAdd(name, folderName, extensionsText)
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty || extensionsText.trimmingCharacters(in: .whitespaces).isEmpty)
            }
        }
        .padding(20)
        .frame(width: 400)
    }
}

// MARK: - Ignored Files Management Sheet

private struct IgnoredFilesSheet: View {
    @Bindable var viewModel: OrganizerViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Always Ignore List")
                    .font(.title2.bold())
                Spacer()
                Button("Done") { dismiss() }
            }

            Text("These files will never be moved by one-time or scheduled jobs.")
                .font(.callout)
                .foregroundStyle(.secondary)

            if viewModel.ignoredPaths.isEmpty {
                ContentUnavailableView(
                    "No Ignored Files",
                    systemImage: "eye.slash",
                    description: Text("Right-click any file in a Dry Run Preview and choose 'Always Ignore This File'.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.ignoredPaths, id: \.self) { path in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(URL(fileURLWithPath: path).lastPathComponent)
                                    .fontWeight(.medium)
                                Text((path as NSString).abbreviatingWithTildeInPath)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Button("Remove") {
                                viewModel.removeIgnoredPath(path)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                    }
                }
                .listStyle(.bordered)
            }
        }
        .padding(20)
        .frame(minWidth: 520, minHeight: 360)
    }
}
