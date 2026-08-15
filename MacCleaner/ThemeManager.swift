import SwiftUI
import Combine

class ThemeManager: ObservableObject {
    enum ThemeType: String, CaseIterable {
        case defaultCyan = "NEON CYAN"
        case matrixGreen = "MATRIX GREEN"
        case cyberpunkMagenta = "CYBERPUNK MAGENTA"
        case sithRed = "SITH RED"
    }
    
    @Published var currentTheme: ThemeType = .defaultCyan {
        didSet { updateColors() }
    }
    
    @Published var primary: Color = Color(red: 0.0, green: 1.0, blue: 1.0)
    @Published var secondary: Color = Color.orange
    
    init() {
        updateColors()
    }
    
    private func updateColors() {
        switch currentTheme {
        case .defaultCyan:
            primary = Color(red: 0.0, green: 1.0, blue: 1.0)
            secondary = Color.orange
        case .matrixGreen:
            primary = Color(red: 0.0, green: 1.0, blue: 0.0)
            secondary = Color(red: 0.0, green: 0.8, blue: 0.0)
        case .cyberpunkMagenta:
            primary = Color(red: 1.0, green: 0.0, blue: 1.0)
            secondary = Color(red: 0.0, green: 1.0, blue: 1.0)
        case .sithRed:
            primary = Color.red
            secondary = Color.orange
        }
    }
}
