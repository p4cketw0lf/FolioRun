import Foundation

public struct UpdateInfo: Equatable, Sendable {
    public var latestVersion: String
    public var releaseURL: URL
    public var releaseNotes: String

    public init(latestVersion: String, releaseURL: URL, releaseNotes: String) {
        self.latestVersion = latestVersion
        self.releaseURL = releaseURL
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

            let release = try JSONDecoder().decode(GitHubReleaseResponse.self, from: data)
            let latestTag = Self.normalizeVersion(release.tagName)
            let current = Self.normalizeVersion(currentVersion)

            if Self.isNewerVersion(latestTag, than: current), let url = URL(string: release.htmlURL) {
                return .updateAvailable(
                    UpdateInfo(
                        latestVersion: latestTag,
                        releaseURL: url,
                        releaseNotes: release.body?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                    )
                )
            } else {
                return .upToDate(currentVersion: current)
            }
        } catch {
            return .failed(error.localizedDescription)
        }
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

    enum CodingKeys: String, CodingKey {
        case tagName = "tag_name"
        case htmlURL = "html_url"
        case body
    }
}
