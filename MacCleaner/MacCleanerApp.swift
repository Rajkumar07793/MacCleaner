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
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(themeManager)
        }
    }
}
