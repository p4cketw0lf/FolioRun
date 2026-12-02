// swift-tools-version: 5.10
import PackageDescription

let package = Package(
    name: "FolioRun",
    platforms: [
        .macOS(.v14)
    ],
    products: [
        .executable(
            name: "FolioRun",
            targets: ["FolioRun"]
        )
    ],
    targets: [
        .target(
            name: "FileOrganizerCore",
            path: "Sources/FileOrganizerCore"
        ),
        .executableTarget(
            name: "FolioRun",
            dependencies: ["FileOrganizerCore"],
            path: "Sources/FileOrganizerApp"
        ),
        .testTarget(
            name: "FileOrganizerTests",
            dependencies: ["FileOrganizerCore"],
            path: "Tests/FileOrganizerTests"
        )
    ]
)
