//
//  MacCleanerApp.swift
//  MacCleaner
//
//  Created by RAJKUMAR on 12/08/26.
//

import SwiftUI

@main
struct MacCleanerApp: App {
    @StateObject private var themeManager = ThemeManager()
    @StateObject private var updaterManager = UpdaterManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(themeManager)
                .environmentObject(updaterManager)
        }
        .commands {
            CommandGroup(after: .appInfo) {
                Button("Check for Updates...") {
                    updaterManager.checkForUpdates()
                }
            }
        }
    }
}
