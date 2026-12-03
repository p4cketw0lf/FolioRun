import Foundation

public struct UpdateInfo: Equatable, Sendable {
    public var latestVersion: String
    public var releaseURL: URL
    public var dmgDownloadURL: URL?
    public var releaseNotes: String

    public init(
        latestVersion: String,
        releaseURL: URL,
        dmgDownloadURL: URL? = nil,
        releaseNotes: String
    ) {
        self.latestVersion = latestVersion
        self.releaseURL = releaseURL
        self.dmgDownloadURL = dmgDownloadURL
        self.releaseNotes = releaseNotes
    }
}

public enum UpdateCheckResult: Equatable, Sendable {
    case updateAvailable(UpdateInfo)
    case upToDate(currentVersion: String)
    case noReleasesYet(currentVersion: String)
    case failed(String)
}

public final class UpdateChecker: Sendable {
    public let repositoryOwner: String
    public let repositoryName: String

    public init(repositoryOwner: String = "p4cketw0lf", repositoryName: String = "FolioRun") {
        self.repositoryOwner = repositoryOwner
        self.repositoryName = repositoryName
    }

    public var latestReleaseAPIURL: URL {
        URL(string: "https://api.github.com/repos/\(repositoryOwner)/\(repositoryName)/releases/latest")!
    }

    public func checkForUpdate(currentVersion: String) async -> UpdateCheckResult {
        var request = URLRequest(url: latestReleaseAPIURL)
        request.setValue("application/vnd.github+json", forHTTPHeaderField: "Accept")
        request.setValue("FolioRun/\(currentVersion)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 10

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failed("Invalid response from GitHub.")
            }

            if httpResponse.statusCode == 404 {
                return .noReleasesYet(currentVersion: currentVersion)
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                return .failed("GitHub returned status \(httpResponse.statusCode).")
            }

            return try Self.parseRelease(data: data, currentVersion: currentVersion)
        } catch {
            return .failed(error.localizedDescription)
        }
    }

    public static func parseRelease(data: Data, currentVersion: String) throws -> UpdateCheckResult {
        let release = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
        let latestTag = normalizeVersion(release.tagName)
        let current = normalizeVersion(currentVersion)

        if isNewerVersion(latestTag, than: current), let url = URL(string: release.htmlURL) {
            let dmgURL = release.assets?
                .first(where: { $0.name.lowercased().hasSuffix(".dmg") })
                .flatMap { URL(string: $0.browserDownloadURL) }

            return .updateAvailable(
                UpdateInfo(
                    latestVersion: latestTag,
                    releaseURL: url,
                    dmgDownloadURL: dmgURL,
                    releaseNotes: release.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                )
            )
        } else {
            return .upToDate(currentVersion: current)
        }
    }

    public func downloadInstaller(from url: URL, version: String) async throws -> URL {
        var request = URLRequest(url: url)
        request.setValue("FolioRun/\(version)", forHTTPHeaderField: "User-Agent")
        request.timeoutInterval = 120

        let (tempURL, response) = try await URLSession.shared.download(for: request)
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw NSError(
                domain: "FolioRunUpdate",
                code: 1,
                userInfo: [NSLocalizedDescriptionKey: "Could not download the installer from GitHub."]
            )
        }

        let fm = FileManager.default
        let safeVersion = Self.normalizeVersion(version)
        let fileName = "FolioRun-\(safeVersion).dmg"
        let destinationDir = fm.urls(for: .downloadsDirectory, in: .userDomainMask).first ?? fm.temporaryDirectory
        let destinationURL = destinationDir.appendingPathComponent(fileName)

        if fm.fileExists(atPath: destinationURL.path) {
            try fm.removeItem(at: destinationURL)
        }
        try fm.moveItem(at: tempURL, to: destinationURL)
        return destinationURL
    }

    public static func normalizeVersion(_ raw: String) -> String {
        raw.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "^[vV]", with: "", options: .regularExpression)
    }

    public static func isNewerVersion(_ candidate: String, than current: String) -> Bool {
        let lhs = parseVersionComponents(candidate)
        let rhs = parseVersionComponents(current)
        let maxCount = max(lhs.count, rhs.count)

        for index in 0..<maxCount {
            let l = index < lhs.count ? lhs[index] : 0
            let r = index < rhs.count ? rhs[index] : 0
            if l != r {
                return l > r
            }
        }
        return false
    }

    private static func parseVersionComponents(_ version: String) -> [Int] {
        normalizeVersion(version)
            .split(separator: "-")
            .first?
            .split(separator: ".")
            .map { Int($0) ?? 0 } ?? [0]
    }
}

private struct GitHubReleaseResponse: Decodable {
    let tagName: String
    let htmlURL: String
    let body: String?
    let assets: [GitHubReleaseAsset]?

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case body
        case assets
    }
}

private struct GitHubReleaseAsset: Decodable {
    let name: String
    let browserDownloadURL: String

    enum CodingKeys: String, CodingKey {
        case name
        case browserDownloadURL = "browser_download_url"
    }
}
