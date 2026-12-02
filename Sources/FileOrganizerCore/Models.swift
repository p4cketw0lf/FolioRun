import Foundation

/// Defines a named group of file extensions (e.g. "Installers" -> ["dmg", "pkg", "iso"]).
public struct FileTypeCategory: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var folderName: String
    public var extensions: [String]
    public var iconName: String
    public var isBuiltIn: Bool

    public init(
        id: UUID = UUID(),
        name: String,
        folderName: String,
        extensions: [String],
        iconName: String = "folder",
        isBuiltIn: Bool = false
    ) {
        self.id = id
        self.name = name
        self.folderName = folderName
        self.extensions = extensions.map { $0.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
        self.iconName = iconName
        self.isBuiltIn = isBuiltIn
    }

    public static let builtInPresets: [FileTypeCategory] = [
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111101")!,
            name: "Installers",
            folderName: "Installers",
            extensions: ["dmg", "pkg", "mpkg", "iso"],
            iconName: "shippingbox",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111102")!,
            name: "Mac Apps (.app)",
            folderName: "Applications",
            extensions: ["app"],
            iconName: "app.badge",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111103")!,
            name: "Archives",
            folderName: "Archives",
            extensions: ["zip", "tar", "gz", "tgz", "bz2", "xz", "rar", "7z"],
            iconName: "doc.zipper",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111104")!,
            name: "Images",
            folderName: "Images",
            extensions: ["png", "jpg", "jpeg", "heic", "webp", "gif", "svg", "tiff", "bmp"],
            iconName: "photo.on.rectangle",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111105")!,
            name: "Documents",
            folderName: "Documents",
            extensions: ["pdf", "doc", "docx", "xls", "xlsx", "ppt", "pptx", "txt", "md", "rtf", "csv", "pages", "numbers", "key"],
            iconName: "doc.text",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111106")!,
            name: "Audio",
            folderName: "Audio",
            extensions: ["mp3", "wav", "m4a", "flac", "aac", "ogg"],
            iconName: "music.note",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111107")!,
            name: "Video",
            folderName: "Video",
            extensions: ["mp4", "mov", "mkv", "avi", "webm", "m4v"],
            iconName: "film",
            isBuiltIn: true
        ),
        FileTypeCategory(
            id: UUID(uuidString: "11111111-1111-1111-1111-111111111108")!,
            name: "Code & Data",
            folderName: "Code & Data",
            extensions: ["json", "xml", "yaml", "yml", "sql", "py", "swift", "js", "ts", "html", "css", "sh"],
            iconName: "chevron.left.forwardslash.chevron.right",
            isBuiltIn: true
        )
    ]
}

/// How matching files are organized.
public enum OrganizationMode: String, Codable, CaseIterable, Sendable {
    /// Create category subfolders inside each source directory.
    case inPlaceSubfolders = "in_place"
    /// Move all matching files from all source directories into one chosen destination directory.
    case consolidateToFolder = "consolidate"

    public var displayName: String {
        switch self {
        case .inPlaceSubfolders:
            return "Organize In-Place (Subfolders)"
        case .consolidateToFolder:
            return "Clean Up / Consolidate to One Folder"
        }
    }

    public var subtitle: String {
        switch self {
        case .inPlaceSubfolders:
            return "Creates subfolders (e.g. Installers, Images) inside each selected folder."
        case .consolidateToFolder:
            return "Gathers matching files from all selected folders into a single destination folder."
        }
    }
}

/// How to handle destination filename conflicts.
public enum CollisionPolicy: String, Codable, CaseIterable, Sendable {
    case rename = "rename"
    case skip = "skip"
    case overwriteIfNewer = "overwrite_if_newer"
    case trashDuplicateIfIdentical = "trash_duplicate"

    public var displayName: String {
        switch self {
        case .rename:
            return "Rename (e.g. file (2).dmg)"
        case .skip:
            return "Skip Existing"
        case .overwriteIfNewer:
            return "Replace If Newer"
        case .trashDuplicateIfIdentical:
            return "Trash Duplicate If Identical (Else Rename)"
        }
    }
}

/// Schedule configuration for a saved job.
public struct JobSchedule: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var intervalDays: Int
    public var lastRunDate: Date?

    public init(isEnabled: Bool = false, intervalDays: Int = 7, lastRunDate: Date? = nil) {
        self.isEnabled = isEnabled
        self.intervalDays = max(1, intervalDays)
        self.lastRunDate = lastRunDate
    }

    public var nextRunDate: Date? {
        guard isEnabled else { return nil }
        let base = lastRunDate ?? Date.distantPast
        return Calendar.current.date(byAdding: .day, value: intervalDays, to: base)
    }

    public func isDue(at referenceDate: Date = Date()) -> Bool {
        guard isEnabled else { return false }
        guard let lastRunDate else { return true }
        guard let dueDate = Calendar.current.date(byAdding: .day, value: intervalDays, to: lastRunDate) else {
            return false
        }
        return referenceDate >= dueDate
    }
}

/// A folder selected by the user, with optional security-scoped bookmark data.
public struct FolderReference: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var path: String
    public var bookmarkData: Data?

    public init(id: UUID = UUID(), path: String, bookmarkData: Data? = nil) {
        self.id = id
        self.path = (path as NSString).standardizingPath
        self.bookmarkData = bookmarkData
    }

    public var url: URL {
        URL(fileURLWithPath: path, isDirectory: true)
    }

    public var displayName: String {
        (path as NSString).lastPathComponent
    }
}

/// Complete configuration for an organization job (used for both one-time and saved jobs).
public struct OrganizerJob: Identifiable, Codable, Hashable, Sendable {
    public var id: UUID
    public var name: String
    public var sourceFolders: [FolderReference]
    public var selectedCategories: [FileTypeCategory]
    public var customExtensions: [String]
    public var customFolderName: String
    public var mode: OrganizationMode
    public var consolidateDestination: FolderReference?
    public var createSubfoldersInConsolidate: Bool
    public var collisionPolicy: CollisionPolicy
    public var minimumAgeHours: Int
    public var includeSubdirectories: Bool
    public var moveAppsToApplicationsFolder: Bool
    public var schedule: JobSchedule
    public var createdAt: Date

    public init(
        id: UUID = UUID(),
        name: String = "Untitled Cleanup",
        sourceFolders: [FolderReference] = [],
        selectedCategories: [FileTypeCategory] = [],
        customExtensions: [String] = [],
        customFolderName: String = "Custom",
        mode: OrganizationMode = .inPlaceSubfolders,
        consolidateDestination: FolderReference? = nil,
        createSubfoldersInConsolidate: Bool = false,
        collisionPolicy: CollisionPolicy = .rename,
        minimumAgeHours: Int = 0,
        includeSubdirectories: Bool = false,
        moveAppsToApplicationsFolder: Bool = false,
        schedule: JobSchedule = JobSchedule(),
        createdAt: Date = Date()
    ) {
        self.id = id
        self.name = name
        self.sourceFolders = sourceFolders
        self.selectedCategories = selectedCategories
        self.customExtensions = customExtensions.map {
            $0.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        }.filter { !$0.isEmpty }
        self.customFolderName = customFolderName
        self.mode = mode
        self.consolidateDestination = consolidateDestination
        self.createSubfoldersInConsolidate = createSubfoldersInConsolidate
        self.collisionPolicy = collisionPolicy
        self.minimumAgeHours = max(0, minimumAgeHours)
        self.includeSubdirectories = includeSubdirectories
        self.moveAppsToApplicationsFolder = moveAppsToApplicationsFolder
        self.schedule = schedule
        self.createdAt = createdAt
    }

    enum CodingKeys: String, CodingKey {
        case id, name, sourceFolders, selectedCategories, customExtensions, customFolderName
        case mode, consolidateDestination, createSubfoldersInConsolidate, collisionPolicy
        case minimumAgeHours, includeSubdirectories, moveAppsToApplicationsFolder, schedule, createdAt
    }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        id = try c.decode(UUID.self, forKey: .id)
        name = try c.decode(String.self, forKey: .name)
        sourceFolders = try c.decode([FolderReference].self, forKey: .sourceFolders)
        selectedCategories = try c.decode([FileTypeCategory].self, forKey: .selectedCategories)
        customExtensions = try c.decode([String].self, forKey: .customExtensions)
        customFolderName = try c.decode(String.self, forKey: .customFolderName)
        mode = try c.decode(OrganizationMode.self, forKey: .mode)
        consolidateDestination = try c.decodeIfPresent(FolderReference.self, forKey: .consolidateDestination)
        createSubfoldersInConsolidate = try c.decode(Bool.self, forKey: .createSubfoldersInConsolidate)
        collisionPolicy = try c.decode(CollisionPolicy.self, forKey: .collisionPolicy)
        minimumAgeHours = try c.decode(Int.self, forKey: .minimumAgeHours)
        includeSubdirectories = try c.decode(Bool.self, forKey: .includeSubdirectories)
        moveAppsToApplicationsFolder = try c.decodeIfPresent(Bool.self, forKey: .moveAppsToApplicationsFolder) ?? false
        schedule = try c.decode(JobSchedule.self, forKey: .schedule)
        createdAt = try c.decode(Date.self, forKey: .createdAt)
    }
}
