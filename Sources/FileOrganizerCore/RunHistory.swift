import Foundation

public enum PlannedActionKind: String, Codable, Sendable {
    case move
    case overwrite
    case trashDuplicate
    case skip
}

public struct PlannedMove: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var sourceURL: URL
    public var destinationURL: URL
    public var categoryName: String
    public var fileSize: Int64
    public var actionKind: PlannedActionKind
    public var reason: String?
    public var isIncluded: Bool

    public init(
        id: UUID = UUID(),
        sourceURL: URL,
        destinationURL: URL,
        categoryName: String,
        fileSize: Int64,
        actionKind: PlannedActionKind = .move,
        reason: String? = nil,
        isIncluded: Bool = true
    ) {
        self.id = id
        self.sourceURL = sourceURL
        self.destinationURL = destinationURL
        self.categoryName = categoryName
        self.fileSize = fileSize
        self.actionKind = actionKind
        self.reason = reason
        self.isIncluded = isIncluded && actionKind != .skip
    }

    public var fileName: String {
        sourceURL.lastPathComponent
    }
}

public struct ExecutedMoveRecord: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var sourcePath: String
    public var destinationPath: String
    public var trashedResultPath: String?
    public var actionKind: PlannedActionKind
    public var categoryName: String
    public var fileSize: Int64

    public init(
        id: UUID = UUID(),
        sourcePath: String,
        destinationPath: String,
        trashedResultPath: String? = nil,
        actionKind: PlannedActionKind,
        categoryName: String,
        fileSize: Int64
    ) {
        self.id = id
        self.sourcePath = sourcePath
        self.destinationPath = destinationPath
        self.trashedResultPath = trashedResultPath
        self.actionKind = actionKind
        self.categoryName = categoryName
        self.fileSize = fileSize
    }
}

public struct RunHistoryEntry: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var jobId: UUID?
    public var jobName: String
    public var runDate: Date
    public var wasScheduled: Bool
    public var moves: [ExecutedMoveRecord]
    public var errors: [String]
    public var isUndone: Bool

    public init(
        id: UUID = UUID(),
        jobId: UUID? = nil,
        jobName: String,
        runDate: Date = Date(),
        wasScheduled: Bool = false,
        moves: [ExecutedMoveRecord],
        errors: [String] = [],
        isUndone: Bool = false
    ) {
        self.id = id
        self.jobId = jobId
        self.jobName = jobName
        self.runDate = runDate
        self.wasScheduled = wasScheduled
        self.moves = moves
        self.errors = errors
        self.isUndone = isUndone
    }

    public var movedCount: Int {
        moves.count
    }
}
