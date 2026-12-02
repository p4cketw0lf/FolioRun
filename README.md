# FolioRun

A native macOS (Swift + SwiftUI) app for organizing files across one or more folders by file type, either as a one-time cleanup or on a recurring schedule.

## Features
- **Multi-Folder Selection:** Organize `Downloads`, `Desktop`, `Documents`, or any custom directories at once.
- **Smart Presets & Custom Extensions:** Built-in categories (*Installers*, *Mac Apps (`.app`)*, *Archives*, *Images*, *Documents*, *Audio*, *Video*, *Code & Data*) plus custom extensions and user-defined presets. Nothing is pre-selected by default.
- **Two Organization Modes:**
  - **Organize In-Place (Subfolders):** Creates category subfolders inside each source folder.
  - **Clean Up / Consolidate:** Gathers matching files from multiple folders into a single destination folder.
  - Optional direct routing of `.app` bundles to `/Applications`.
- **Dry Run Preview & Safety:**
  - Preview every planned file move and new folder before anything changes.
  - Explicit confirmation required before creating new folders.
  - Collision handling (*Rename*, *Skip*, *Replace If Newer*, *Trash Duplicate If Identical*), minimum file age filter, top-level-only default, automatic partial-download protection (`.crdownload`, `.download`, `.part`, `.tmp`), and an **Always Ignore** list.
- **One-Time & Scheduled Jobs:** Run a one-time cleanup or save recurring jobs (`Every X day(s)`) with an optional macOS `LaunchAgent` background runner, menu bar companion, and **Launch at Login** (menu bar only).
- **History & One-Click Undo:** Full move log with one-click restore.
- **In-App User Guide & Appearance Toggle:** Built-in User Guide tab and `System / Light / Dark` appearance switcher.

---

## Download & Install
1. Open the **Releases** section on the right side of this repository and download the latest `FolioRun.zip`.
2. Double-click `FolioRun.zip` to unzip it, then drag **`FolioRun.app`** into your `/Applications` folder.
3. Open **FolioRun** (official releases are signed and notarized with Apple Developer ID).
4. Approve macOS folder access when prompted for `Downloads`, `Desktop`, or `Documents`.

---

## Building From Source

### Requirements
- macOS 14.0+ (Sonoma or newer)
- Xcode Command Line Tools (Swift 6)

### Run Tests
```zsh
swift test
```

### Build `FolioRun.app`
```zsh
./build_app.sh
open build/FolioRun.app
```

### Build a Signed & Notarized Release Zip
```zsh
./release_sign.sh
```

---

## Privacy
FolioRun runs 100% locally on your Mac with zero analytics, tracking, or accounts. See [PRIVACY.md](PRIVACY.md) for full details.
