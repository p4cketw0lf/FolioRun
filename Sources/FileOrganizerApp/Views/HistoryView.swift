import FileOrganizerCore
import SwiftUI

struct HistoryView: View {
    @Bindable var viewModel: OrganizerViewModel

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("History & Undo")
                    .font(.title2.bold())
                Text("Inspect past file moves and restore any run back to its original locations.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            if viewModel.history.isEmpty {
                ContentUnavailableView(
                    "No Cleanup History Yet",
                    systemImage: "clock.arrow.circlepath",
                    description: Text("Completed runs will appear here with full move logs and one-click Undo.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    ForEach(viewModel.history) { entry in
                        HistoryEntryRow(entry: entry) {
                            viewModel.undoEntry(entry)
                        }
                    }
                }
                .listStyle(.inset)
            }
        }
        .padding(20)
        .navigationTitle("History & Undo")
    }
}

private struct HistoryEntryRow: View {
    let entry: RunHistoryEntry
    let onUndo: () -> Void
    @State private var isExpanded = false

    var body: some View {
        DisclosureGroup(isExpanded: $isExpanded) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(entry.moves) { move in
                    HStack {
                        Text(URL(fileURLWithPath: move.sourcePath).lastPathComponent)
                            .font(.caption.weight(.medium))
                        Text("→ \(move.destinationPath)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                        Spacer()
                        Text(move.actionKind.rawValue)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
                if !entry.errors.isEmpty {
                    ForEach(entry.errors, id: \.self) { err in
                        Text(err)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }
            }
            .padding(.vertical, 4)
        } label: {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text(entry.jobName)
                            .font(.headline)
                        if entry.wasScheduled {
                            Text("Scheduled")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.blue.opacity(0.15), in: Capsule())
                        }
                        if entry.isUndone {
                            Text("Undone")
                                .font(.caption2)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(Color.orange.opacity(0.15), in: Capsule())
                        }
                    }
                    Text("\(entry.runDate.formatted(date: .abbreviated, time: .shortened)) • \(entry.movedCount) item(s) moved")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                if !entry.isUndone && !entry.moves.isEmpty {
                    Button("Undo Run") {
                        onUndo()
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
    }
}
