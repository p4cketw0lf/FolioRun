# FolioRun Privacy Policy

*Last updated: December 2026*

**Summary:** FolioRun is designed to run entirely on your Mac. We do not collect, store, sell, or share any of your personal information or files.

## 1. Local-Only File Processing
All file scanning, organizing, scheduling, and undo operations take place strictly on your Mac. Your filenames, folder paths, file contents, saved jobs, custom categories, ignored-file list, and run history never leave your device.

## 2. Local Data Storage
FolioRun stores its settings, saved jobs, custom presets, ignored paths, and move history locally on your Mac in:

```
~/Library/Application Support/FolioRun/
```

If you enable the Background Runner or Launch at Login, FolioRun creates standard macOS LaunchAgent files in `~/Library/LaunchAgents/` and scheduler logs in `~/Library/Logs/FolioRun/`. You can delete these files at any time.

## 3. No Analytics, Ads, or Accounts
FolioRun does not require an account and includes no third-party analytics, advertising SDKs, telemetry, or automated crash reporting.

## 4. Update Checks (Single Network Request)
FolioRun makes one read-only HTTPS request to GitHub's public Releases API (`https://api.github.com/repos/p4cketw0lf/FolioRun/releases/latest`) on launch or when you click **Check for Updates**. This request sends only a standard app version header (e.g., `FolioRun/1.0.0`) and transmits no personal data, filenames, or usage metrics. GitHub's own Privacy Statement applies to that network request.

## 5. macOS Folder Permissions
macOS asks for your permission before FolioRun accesses protected folders such as `Desktop`, `Downloads`, or `Documents`. You can revoke this access anytime in **System Settings → Privacy & Security → Files & Folders**.

## 6. Contact
Questions about this policy can be submitted via the project's GitHub repository: https://github.com/p4cketw0lf/FolioRun
