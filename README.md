# VORTEX (MacCleaner)

![GitHub Downloads](https://img.shields.io/github/downloads/Rajkumar07793/MacCleaner/total)

VORTEX (`MacCleaner`) is a lightweight, local-first macOS utility built with SwiftUI that helps you reclaim disk space, purge developer caches, remove duplicate files and unused apps, and organize loose folders.

## Download

- **Homebrew (Recommended):**
  ```zsh
  brew install --cask --no-quarantine Rajkumar07793/vortex/vortex
  ```
- **Latest Release:** [VORTEX v1.0 (Beta)](https://github.com/Rajkumar07793/MacCleaner/releases/tag/v1.0)
- **Direct DMG Download:** [VORTEX-beta.dmg](https://github.com/Rajkumar07793/MacCleaner/releases/download/v1.0/VORTEX-beta.dmg)

> **Beta Install Note:** Drag `MacCleaner.app` to `/Applications`, then allow it in **System Settings → Privacy & Security → Open Anyway** or run:
> ```zsh
> xattr -dr com.apple.quarantine /Applications/MacCleaner.app
> ```

## Screenshots

![VORTEX Dashboard](documentation/screenshots/dashboard.png)

## Features

- **Sector Scanner**: Add multiple folders, filter/sort by size, kind, or date, and safely remove large files.
- **Forgotten Sectors**: Find old, oversized files that haven't been touched in months.
- **Duplicate Hunter**: Detect and purge duplicate files across selected folders.
- **App Uninstaller**: Remove applications along with their leftover support files.
- **Smart File Organizer**: Preview and auto-sort loose files (e.g., `Downloads`) into `Images`, `Documents`, `Archives`, `Media`, `Code & Data`, and `Other`.
- **Developer System Purge**: Clean Xcode `DerivedData`/simulators/device support, Gradle, npm, CocoaPods, Flutter, Docker, `node_modules`, Homebrew, and user caches in one place.
- **Full Disk Access & Theme Controls**: Built-in Full Disk Access status indicator, theme switcher, and terminal log drawer.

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
Build an ad-hoc signed `.dmg` (`build/release/VORTEX-beta.dmg`) using the beta install instructions in [Download](#download) above:
```zsh
./scripts/release_dmg.sh --beta-unsigned
```

### Public Release (Developer ID + Notarized)
Requires an active `Developer ID Application` certificate and a `notarytool` keychain profile (`vortex-notary`):
```zsh
./scripts/release_dmg.sh
```
