# MacCleaner

MacCleaner is a lightweight macOS utility built with SwiftUI that helps you free up disk space by scanning selected folders, identifying large files, and allowing you to easily delete them.

## Download

- **Latest Release:** [VORTEX v1.0 (Beta)](https://github.com/Rajkumar07793/MacCleaner/releases/tag/v1.0)
- **Direct DMG Download:** [VORTEX-beta.dmg](https://github.com/Rajkumar07793/MacCleaner/releases/download/v1.0/VORTEX-beta.dmg)

> **Beta Install Note:** Drag `MacCleaner.app` to `/Applications`, then allow it in **System Settings → Privacy & Security → Open Anyway** or run:
> ```zsh
> xattr -dr com.apple.quarantine /Applications/MacCleaner.app
> ```

## Screenshots

![VORTEX Dashboard](documentation/screenshots/dashboard.png)

## Features

- **Folder Scanning**: Add multiple folders to scan for files.
- **Size Sorting**: Files are automatically sorted by size (largest first) to help you quickly identify space hogs.
- **Safe Deletion**: Select specific files to delete permanently from your disk.
- **Developer System Purge**: Quickly clean out development caches (Xcode, npm, Gradle, etc.). Select multiple purge targets and execute them all at once.
- **Background Processing**: Scanning and deletion are performed asynchronously in the background to keep the UI responsive.

## Requirements

- macOS 14.0 or newer
- Xcode 15.0 or newer (for building the project)

## Getting Started

1. Open `MacCleaner.xcodeproj` in Xcode.
2. Select your Mac as the build destination.
3. Click the **Run** button (or press `Cmd + R`) to build and run the app.

## How to Use

1. Launch MacCleaner.
2. Add folders you want to scan.
3. Click "Start Scan" to find files in those directories.
4. Select the files you wish to remove.
5. Click "Clean Selected" to delete the selected files.

## Tech Stack

- **SwiftUI**: For modern and responsive user interface.
- **Combine**: Used for state management and UI updates.
- **Swift Concurrency (async/await)**: Used to perform file system operations on background threads efficiently.

## Building & Distribution (DMG)

### Beta / Unsigned Build (No Developer ID Required)
Build an ad-hoc signed `.dmg` (`build/release/VORTEX-beta.dmg`):
```zsh
./scripts/release_dmg.sh --beta-unsigned
```

**Note for Beta Testers:** Because this build is not notarized by Apple, macOS Gatekeeper will warn on first launch when downloaded from the web. Drag `MacCleaner.app` to `/Applications`, then either allow it in **System Settings → Privacy & Security → Open Anyway** or run:
```zsh
xattr -dr com.apple.quarantine /Applications/MacCleaner.app
```

### Public Release (Developer ID + Notarized)
Requires an active `Developer ID Application` certificate and a `notarytool` keychain profile (`vortex-notary`):
```zsh
./scripts/release_dmg.sh
```
