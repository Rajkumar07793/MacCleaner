# MacCleaner

MacCleaner is a lightweight macOS utility built with SwiftUI that helps you free up disk space by scanning selected folders, identifying large files, and allowing you to easily delete them.

## Features

- **Folder Scanning**: Add multiple folders to scan for files.
- **Size Sorting**: Files are automatically sorted by size (largest first) to help you quickly identify space hogs.
- **Safe Deletion**: Select specific files to delete permanently from your disk.
- **Developer System Purge**: Quickly clean out development caches (Xcode, npm, Gradle, etc.). Select multiple purge targets and execute them all at once.
- **Background Processing**: Scanning and deletion are performed asynchronously in the background to keep the UI responsive.

## Requirements

- macOS 12.0 or newer
- Xcode 14.0 or newer (for building the project)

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
