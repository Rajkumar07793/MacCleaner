//
//  MacCleanerTests.swift
//  MacCleanerTests
//

import Testing
import Foundation
@testable import MacCleaner

struct MacCleanerTests {

    @Test @MainActor func testDashboardViewModelScanningAndCleaning() async throws {
        // 1. Create temporary directory
        let fm = FileManager.default
        let tempDir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try fm.createDirectory(at: tempDir, withIntermediateDirectories: true)
        
        defer {
            // Clean up temporary directory after test
            try? fm.removeItem(at: tempDir)
        }
        
        // 2. Create some dummy files of different sizes
        let file1URL = tempDir.appendingPathComponent("file1.txt")
        let file2URL = tempDir.appendingPathComponent("file2.txt")
        
        let data1 = Data(repeating: 65, count: 1024) // 1 KB
        let data2 = Data(repeating: 66, count: 2048) // 2 KB
        
        try data1.write(to: file1URL)
        try data2.write(to: file2URL)
        
        // 3. Setup view model
        let viewModel = DashboardViewModel()
        
        // Add folder
        viewModel.addFolders([tempDir])
        
        // 4. Scan
        await viewModel.startScan()
        
        // Assertions using Swift Testing
        #expect(viewModel.items.count == 2)
        
        // Since scanning sorts by size descending, file2 (2KB) should be first, and file1 (1KB) second.
        #expect(viewModel.items[0].name == "file2.txt")
        #expect(viewModel.items[0].size == 2048)
        #expect(viewModel.items[1].name == "file1.txt")
        #expect(viewModel.items[1].size == 1024)
        
        // 5. Select file2 for cleaning
        let file2ID = viewModel.items[0].id
        viewModel.selection = [file2ID]
        
        // Clean
        await viewModel.cleanSelected()
        
        // Assert file2 was deleted and state updated
        #expect(viewModel.items.count == 1)
        #expect(viewModel.items[0].name == "file1.txt")
        #expect(viewModel.selection.isEmpty)
        #expect(!fm.fileExists(atPath: file2URL.path))
        #expect(fm.fileExists(atPath: file1URL.path))
    }
}
