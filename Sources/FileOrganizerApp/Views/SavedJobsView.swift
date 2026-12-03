import FileOrganizerCore
import SwiftUI

struct SavedJobsView: View {
    @Bindable var viewModel: OrganizerViewModel
    let onEditJob: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Saved & Scheduled Jobs")
                    .font(.title2.bold())
                Text("Manage recurring cleanups, run saved jobs manually, or configure automatic background execution.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            GroupBox {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Background Scheduler (macOS LaunchAgent)")
                            .font(.headline)
                        Text(viewModel.launchAgentInstalled
                             ? "Installed: checks every 15 minutes and runs any due scheduled jobs automatically."
                             : "Not installed: scheduled jobs will only run when you click 'Run Due Jobs Now'.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Run Due Jobs Now") {
                        viewModel.runDueJobsNow()
                    }
                    Button(viewModel.launchAgentInstalled ? "Disable Background Runner" : "Enable Background Runner") {
                        viewModel.toggleLaunchAgent()
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(6)
            }

            if viewModel.savedJobs.isEmpty {
                ContentUnavailableView(
                    "No Saved Jobs",
                    systemImage: "calendar.badge.clock",
                    description: Text("Create a job in the Organize tab and click 'Save Job' to reuse or schedule it.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.savedJobs) { job in
                        SavedJobRow(
                            job: job,
                            onRunNow: { viewModel.runSavedJobNow(job) },
                            onEdit: {
                                viewModel.loadJobIntoDraft(job)
                                onEditJob()
                            },
                            onDelete: { viewModel.deleteSavedJob(job) },
                            onUpdateSchedule: { updated in
                                viewModel.updateSavedJob(updated)
                            }
                        )
                    }
                }
                .listStyle(.inset)
            }
        }
        .padding(20)
        .navigationTitle("Saved & Scheduled Jobs")
    }
}

private struct SavedJobRow: View {
    let job: OrganizerJob
    let onRunNow: () -> Void
    let onEdit: () -> Void
    let onDelete: () -> Void
    let onUpdateSchedule: (OrganizerJob) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(job.name)
                        .font(.headline)
                    Text("\(job.sourceFolders.map(\.displayName).joined(separator: ", ")) • \(job.mode.displayName)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button("Run Now") { onRunNow() }
                    .buttonStyle(.borderedProminent)
                    .controlSize(.small)
                Button("Edit") { onEdit() }
                    .controlSize(.small)
                Button(role: .destructive) {
                    onDelete()
                } label: {
                    Image(systemName: "trash")
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 16) {
                Toggle("Scheduled", isOn: Binding(
                    get: { job.schedule.isEnabled },
                    set: { enabled in
                        var copy = job
                        copy.schedule.isEnabled = enabled
                        onUpdateSchedule(copy)
                    }
                ))
                .toggleStyle(.switch)
                .controlSize(.small)

                if job.schedule.isEnabled {
                    Text(job.schedule.summaryDescription)
                        .font(.callout.weight(.medium))
                        .foregroundStyle(.primary)

                    if let nextRun = job.schedule.nextPreviewDate() {
                        Label(
                            "Next: \(nextRun.formatted(date: .abbreviated, time: .shortened))",
                            systemImage: "clock"
                        )
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    }
                }

                Spacer()

                if let lastRun = job.schedule.lastRunDate {
                    Text("Last run: \(lastRun.formatted(date: .abbreviated, time: .shortened))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 6)
    }
}
