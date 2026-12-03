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

/// Frequency mode for a scheduled job.
public enum ScheduleFrequency: String, Codable, CaseIterable, Identifiable, Sendable {
    case interval = "interval"
    case daily = "daily"
    case weekly = "weekly"
    case monthly = "monthly"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .interval: return "Interval"
        case .daily: return "Daily"
        case .weekly: return "Weekly"
        case .monthly: return "Monthly"
        }
    }
}

/// Unit for interval-based schedules.
public enum ScheduleIntervalUnit: String, Codable, CaseIterable, Identifiable, Sendable {
    case hours = "hours"
    case days = "days"

    public var id: String { rawValue }

    public var displayName: String {
        switch self {
        case .hours: return "Hours"
        case .days: return "Days"
        }
    }
}

/// Schedule configuration for a saved job.
public struct JobSchedule: Codable, Hashable, Sendable {
    public var isEnabled: Bool
    public var frequency: ScheduleFrequency
    public var intervalValue: Int
    public var intervalUnit: ScheduleIntervalUnit
    /// 24-hour clock hour (0...23) for daily, weekly, and monthly schedules.
    public var hour: Int
    /// Minute (0...59) for daily, weekly, and monthly schedules.
    public var minute: Int
    /// Calendar weekday numbers (1 = Sunday ... 7 = Saturday) for weekly schedules.
    public var weekdays: [Int]
    /// Day of month (1...28) for monthly schedules.
    public var dayOfMonth: Int
    public var lastRunDate: Date?
    /// Baseline date used for calendar-based schedules before their first run.
    public var createdAt: Date

    /// Legacy compatibility accessor for interval days.
    public var intervalDays: Int {
        get { intervalUnit == .days ? intervalValue : 1 }
        set {
            frequency = .interval
            intervalUnit = .days
            intervalValue = max(1, newValue)
        }
    }

    public init(
        isEnabled: Bool = false,
        frequency: ScheduleFrequency = .interval,
        intervalValue: Int = 7,
        intervalUnit: ScheduleIntervalUnit = .days,
        hour: Int = 9,
        minute: Int = 0,
        weekdays: [Int] = [2],
        dayOfMonth: Int = 1,
        lastRunDate: Date? = nil,
        createdAt: Date = Date()
    ) {
        self.isEnabled = isEnabled
        self.frequency = frequency
        self.intervalValue = max(1, intervalValue)
        self.intervalUnit = intervalUnit
        self.hour = min(23, max(0, hour))
        self.minute = min(59, max(0, minute))
        let validDays = Array(Set(weekdays.filter { (1...7).contains($0) })).sorted()
        self.weekdays = validDays.isEmpty ? [2] : validDays
        self.dayOfMonth = min(28, max(1, dayOfMonth))
        self.lastRunDate = lastRunDate
        self.createdAt = createdAt
    }

    /// Legacy convenience initializer.
    public init(isEnabled: Bool = false, intervalDays: Int = 7, lastRunDate: Date? = nil) {
        self.init(
            isEnabled: isEnabled,
            frequency: .interval,
            intervalValue: max(1, intervalDays),
            intervalUnit: .days,
            lastRunDate: lastRunDate
        )
    }

    enum CodingKeys: String, CodingKey {
        case isEnabled
        case frequency
        case intervalValue
        case intervalUnit
        case intervalDays
        case hour
        case minute
        case weekdays
        case dayOfMonth
        case lastRunDate
        case createdAt
    }

    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.isEnabled = try container.decodeIfPresent(Bool.self, forKey: .isEnabled) ?? false
        self.frequency = try container.decodeIfPresent(ScheduleFrequency.self, forKey: .frequency) ?? .interval
        let legacyDays = try container.decodeIfPresent(Int.self, forKey: .intervalDays)
        self.intervalValue = max(1, try container.decodeIfPresent(Int.self, forKey: .intervalValue) ?? legacyDays ?? 7)
        self.intervalUnit = try container.decodeIfPresent(ScheduleIntervalUnit.self, forKey: .intervalUnit) ?? .days
        self.hour = min(23, max(0, try container.decodeIfPresent(Int.self, forKey: .hour) ?? 9))
        self.minute = min(59, max(0, try container.decodeIfPresent(Int.self, forKey: .minute) ?? 0))
        let decodedDays = try container.decodeIfPresent([Int].self, forKey: .weekdays) ?? [2]
        let validDays = Array(Set(decodedDays.filter { (1...7).contains($0) })).sorted()
        self.weekdays = validDays.isEmpty ? [2] : validDays
        self.dayOfMonth = min(28, max(1, try container.decodeIfPresent(Int.self, forKey: .dayOfMonth) ?? 1))
        self.lastRunDate = try container.decodeIfPresent(Date.self, forKey: .lastRunDate)
        self.createdAt = try container.decodeIfPresent(Date.self, forKey: .createdAt) ?? Date()
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(isEnabled, forKey: .isEnabled)
        try container.encode(frequency, forKey: .frequency)
        try container.encode(intervalValue, forKey: .intervalValue)
        try container.encode(intervalUnit, forKey: .intervalUnit)
        try container.encode(hour, forKey: .hour)
        try container.encode(minute, forKey: .minute)
        try container.encode(weekdays, forKey: .weekdays)
        try container.encode(dayOfMonth, forKey: .dayOfMonth)
        try container.encodeIfPresent(lastRunDate, forKey: .lastRunDate)
        try container.encode(createdAt, forKey: .createdAt)
    }

    public var nextRunDate: Date? {
        nextRunDate(from: Date())
    }

    /// Computes the next scheduled run date relative to `referenceDate` (for UI preview & due checks).
    public func nextRunDate(from referenceDate: Date, calendar: Calendar = .current) -> Date? {
        guard isEnabled else { return nil }
        switch frequency {
        case .interval:
            let component: Calendar.Component = intervalUnit == .hours ? .hour : .day
            let base = lastRunDate ?? referenceDate
            return calendar.date(byAdding: component, value: max(1, intervalValue), to: base)
        case .daily, .weekly, .monthly:
            let baseline = lastRunDate ?? referenceDate
            return nextCalendarOccurrence(after: baseline, calendar: calendar)
        }
    }

    /// Computes the next upcoming occurrence strictly after `referenceDate` (useful for live UI preview in editor).
    public func nextPreviewDate(from referenceDate: Date = Date(), calendar: Calendar = .current) -> Date? {
        guard isEnabled else { return nil }
        switch frequency {
        case .interval:
            let component: Calendar.Component = intervalUnit == .hours ? .hour : .day
            if let lastRunDate,
               let scheduled = calendar.date(byAdding: component, value: max(1, intervalValue), to: lastRunDate),
               scheduled > referenceDate {
                return scheduled
            }
            return calendar.date(byAdding: component, value: max(1, intervalValue), to: referenceDate)
        case .daily, .weekly, .monthly:
            return nextCalendarOccurrence(after: referenceDate, calendar: calendar)
        }
    }

    public func isDue(at referenceDate: Date = Date(), calendar: Calendar = .current) -> Bool {
        guard isEnabled else { return false }
        switch frequency {
        case .interval:
            guard let lastRunDate else { return true }
            let component: Calendar.Component = intervalUnit == .hours ? .hour : .day
            guard let dueDate = calendar.date(byAdding: component, value: max(1, intervalValue), to: lastRunDate) else {
                return false
            }
            return referenceDate >= dueDate
        case .daily, .weekly, .monthly:
            let baseline = lastRunDate ?? createdAt
            guard let dueDate = nextCalendarOccurrence(after: baseline, calendar: calendar) else {
                return false
            }
            return referenceDate >= dueDate
        }
    }

    public var summaryDescription: String {
        guard isEnabled else { return "Manual" }
        switch frequency {
        case .interval:
            let unitLabel = intervalUnit == .hours
                ? (intervalValue == 1 ? "hour" : "hours")
                : (intervalValue == 1 ? "day" : "days")
            return "Every \(intervalValue) \(unitLabel)"
        case .daily:
            return "Daily at \(formattedTime)"
        case .weekly:
            let dayNames = weekdays.compactMap { Self.shortWeekdayName($0) }.joined(separator: ", ")
            return "\(dayNames) at \(formattedTime)"
        case .monthly:
            return "Monthly on day \(dayOfMonth) at \(formattedTime)"
        }
    }

    public var formattedTime: String {
        var comps = DateComponents()
        comps.hour = hour
        comps.minute = minute
        let date = Calendar.current.date(from: comps) ?? Date()
        return date.formatted(date: .omitted, time: .shortened)
    }

    private func nextCalendarOccurrence(after baseline: Date, calendar: Calendar) -> Date? {
        switch frequency {
        case .interval:
            return nil
        case .daily:
            let comps = DateComponents(hour: hour, minute: minute, second: 0)
            return calendar.nextDate(after: baseline, matching: comps, matchingPolicy: .nextTime)
        case .weekly:
            let activeDays = weekdays.isEmpty ? [2] : weekdays
            return activeDays.compactMap { weekday in
                let comps = DateComponents(hour: hour, minute: minute, second: 0, weekday: weekday)
                return calendar.nextDate(after: baseline, matching: comps, matchingPolicy: .nextTime)
            }.min()
        case .monthly:
            let clampedDay = min(28, max(1, dayOfMonth))
            let comps = DateComponents(day: clampedDay, hour: hour, minute: minute, second: 0)
            return calendar.nextDate(after: baseline, matching: comps, matchingPolicy: .nextTime)
        }
    }

    public static func shortWeekdayName(_ weekday: Int) -> String? {
        switch weekday {
        case 1: return "Sun"
        case 2: return "Mon"
        case 3: return "Tue"
        case 4: return "Wed"
        case 5: return "Thu"
        case 6: return "Fri"
        case 7: return "Sat"
        default: return nil
        }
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
