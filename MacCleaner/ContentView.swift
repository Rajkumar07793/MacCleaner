import SwiftUI
import AppKit

enum NavigationTarget: String, CaseIterable {
    case dashboard = "MAINFRAME STATUS"
    case scanner = "SECTOR SCANNER"
    case forgotten = "FORGOTTEN SECTORS"
    case duplicates = "DUPLICATE HUNTER"
    case uninstaller = "APP UNINSTALLER"
    case organizer = "SMART ORGANIZER"
    case systemPurge = "SYSTEM PURGE"
}

struct ContentView: View {
    @EnvironmentObject var themeManager: ThemeManager
    @EnvironmentObject var updaterManager: UpdaterManager
    @StateObject private var viewModel = DashboardViewModel()
    @StateObject private var permissions = PermissionsManager()
    @State private var currentTarget: NavigationTarget = .dashboard
    @State private var showLogs = false
    @State private var terminalHeight: CGFloat = 250
    @State private var isTerminalFullScreen = false
    
    enum SidebarFocus: Hashable {
        case target(NavigationTarget)
        case themePicker
    }
    
    @FocusState private var focusedNavigation: SidebarFocus?

    
    @State private var focusRightPanel = false
    @State private var focusLeftPanel = false
    
    // Theme colors
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    let darkBackground = Color(white: 0.05)
    
    var body: some View {
        ZStack {
            // Background
            darkBackground.edgesIgnoringSafeArea(.all)
            
            // Grid Overlay
            GridBackground()
                .stroke(neonCyan.opacity(0.1), lineWidth: 0.5)
            
            HStack(spacing: 0) {
                // Sidebar
                VStack(alignment: .leading, spacing: 20) {
                    Text("V.O.R.T.E.X.")
                        .font(.system(size: 24, weight: .heavy, design: .monospaced))
                        .foregroundColor(neonCyan)
                        .padding(.bottom, 20)
                    
                    ForEach(NavigationTarget.allCases, id: \.self) { target in
                        Button(action: {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { currentTarget = target }
                            focusedNavigation = .target(target)
                        }) {
                            HStack {
                                Image(systemName: iconForTarget(target))
                                    .frame(width: 24)
                                Text(target.rawValue)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(currentTarget == target ? .black : neonCyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 10)
                            .background(currentTarget == target ? neonCyan : (focusedNavigation == .target(target) ? Color.white.opacity(0.15) : Color.clear))
                            .overlay(Rectangle().stroke(currentTarget == target ? neonCyan : (focusedNavigation == .target(target) ? .white : neonCyan), lineWidth: focusedNavigation == .target(target) ? 3 : 1))
                            .shadow(color: currentTarget == target ? neonCyan : (focusedNavigation == .target(target) ? .white.opacity(0.8) : .clear), radius: focusedNavigation == .target(target) ? 8 : 5)
                            .scaleEffect(focusedNavigation == .target(target) ? 1.03 : 1.0)
                            .animation(.spring(), value: focusedNavigation)
                        }
                        .buttonStyle(.plain)
                        .focused($focusedNavigation, equals: .target(target))
                    }
                    
                    Spacer()

                    // Full Disk Access Status
                    Button(action: {
                        SoundManager.shared.playSound("Tink")
                        if !permissions.hasFullDiskAccess {
                            permissions.openFullDiskAccessSettings()
                        } else {
                            permissions.refreshStatus()
                        }
                    }) {
                        HStack(spacing: 8) {
                            Circle()
                                .fill(permissions.hasFullDiskAccess ? Color.green : neonOrange)
                                .frame(width: 8, height: 8)
                            Text(permissions.hasFullDiskAccess ? "FULL DISK ACCESS: OK" : "GRANT FULL DISK ACCESS")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(permissions.hasFullDiskAccess ? .green : neonOrange)
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.5))
                        .overlay(Rectangle().stroke(permissions.hasFullDiskAccess ? Color.green.opacity(0.6) : neonOrange, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                        permissions.refreshStatus()
                    }

                    // Check for Updates
                    Button(action: {
                        SoundManager.shared.playSound("Tink")
                        updaterManager.checkForUpdates()
                    }) {
                        HStack(spacing: 8) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 11))
                                .foregroundColor(neonCyan)
                            Text(updaterManager.statusMessage?.uppercased() ?? "CHECK UPDATES")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(neonCyan)
                                .lineLimit(1)
                            Spacer()
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.5))
                        .overlay(Rectangle().stroke(neonCyan.opacity(0.4), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .disabled(updaterManager.isChecking)
                    
                    // Theme Switcher
                    VStack(alignment: .leading, spacing: 8) {
                        Text("THEME OVERRIDE")
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.7))
                        
                        Picker("", selection: $themeManager.currentTheme) {
                            ForEach(ThemeManager.ThemeType.allCases, id: \.self) { theme in
                                Text(theme.rawValue).tag(theme)
                            }
                        }
                        .pickerStyle(MenuPickerStyle())
                        .accentColor(neonCyan)
                        .frame(maxWidth: .infinity)
                        .focused($focusedNavigation, equals: .themePicker)
                        .background(focusedNavigation == .themePicker ? Color.white.opacity(0.15) : Color.clear)
                        .overlay(Rectangle().stroke(focusedNavigation == .themePicker ? .white : Color.clear, lineWidth: focusedNavigation == .themePicker ? 2 : 0))
                        .shadow(color: focusedNavigation == .themePicker ? .white.opacity(0.8) : .clear, radius: focusedNavigation == .themePicker ? 8 : 0)
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 10)
                }
                .onChange(of: focusLeftPanel) { _, newValue in
                    if newValue {
                        focusLeftPanel = false
                        focusedNavigation = .target(currentTarget)
                    }
                }
                .padding(20)
                .frame(width: 250)
                .background(Color.black.opacity(0.6))
                .border(width: 1, edges: [.trailing], color: neonCyan)
                .onMoveCommand { direction in
                    let targets = NavigationTarget.allCases
                    guard let currentFocus = focusedNavigation else {
                        focusedNavigation = .target(targets.first!)
                        return
                    }
                    
                    switch currentFocus {
                    case .target(let target):
                        let currentIndex = targets.firstIndex(of: target) ?? 0
                        switch direction {
                        case .up:
                            if currentIndex > 0 {
                                focusedNavigation = .target(targets[currentIndex - 1])
                            }
                        case .down:
                            if currentIndex < targets.count - 1 {
                                focusedNavigation = .target(targets[currentIndex + 1])
                            } else {
                                focusedNavigation = .themePicker
                            }
                        case .right:
                            focusedNavigation = nil
                            focusRightPanel = true
                        default:
                            break
                        }
                    case .themePicker:
                        switch direction {
                        case .up:
                            focusedNavigation = .target(targets.last!)
                        case .right:
                            focusedNavigation = nil
                            focusRightPanel = true
                        default:
                            break
                        }
                    }
                }
                
                // Main Content Area
                VStack(spacing: 0) {
                    // Header HUD
                    HStack {
                        VStack(alignment: .leading) {
                            Text("STORAGE CAPACITY")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(neonCyan)
                            
                            GeometryReader { geometry in
                                ZStack(alignment: .leading) {
                                    Rectangle()
                                        .fill(Color.black)
                                        .frame(height: 10)
                                        .border(neonCyan, width: 1)
                                    
                                    if viewModel.totalVolumeCapacity > 0 {
                                        let ratio = 1.0 - (Double(viewModel.availableVolumeCapacity) / Double(viewModel.totalVolumeCapacity))
                                        Rectangle()
                                            .fill(ratio > 0.85 ? neonOrange : neonCyan)
                                            .frame(width: geometry.size.width * CGFloat(ratio), height: 10)
                                            .shadow(color: ratio > 0.85 ? neonOrange : neonCyan, radius: 5)
                                    }
                                }
                            }
                            .frame(height: 10)
                        }
                        .frame(maxWidth: 300)
                        
                        Spacer()
                        
                        Text(formatBytes(viewModel.availableVolumeCapacity) + " FREE")
                            .font(.system(size: 14, weight: .bold, design: .monospaced))
                            .foregroundColor(neonCyan)
                    }
                    .padding()
                    .background(Color.black.opacity(0.8))
                    .border(width: 1, edges: [.bottom], color: neonCyan)
                    
                    // Selected View
                    ZStack {
                        switch currentTarget {
                        case .dashboard:
                            DashboardOverviewView(viewModel: viewModel, currentTarget: $currentTarget)
                        case .scanner:
                            SectorScannerView(viewModel: viewModel, showLogs: $showLogs, focusRightPanel: $focusRightPanel, focusLeftPanel: $focusLeftPanel)
                        case .forgotten:
                            ForgottenSectorsView(focusRightPanel: $focusRightPanel, focusLeftPanel: $focusLeftPanel)
                        case .duplicates:
                            DuplicateHunterView(focusRightPanel: $focusRightPanel, focusLeftPanel: $focusLeftPanel)
                        case .uninstaller:
                            AppUninstallerView(focusRightPanel: $focusRightPanel, focusLeftPanel: $focusLeftPanel)
                        case .organizer:
                            SmartOrganizerView()
                        case .systemPurge:
                            SystemPurgeView(viewModel: viewModel, showLogs: $showLogs, focusRightPanel: $focusRightPanel, focusLeftPanel: $focusLeftPanel)
                        }
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            
            // Terminal Log Drawer (Global overlay)
            if showLogs {
                VStack(spacing: 0) {
                    if !isTerminalFullScreen {
                        Spacer()
                    }
                    terminalLogView
                        .transition(.move(edge: .bottom))
                }
                .zIndex(1)
            }
        }
        .frame(minWidth: 900, minHeight: 600)
        .alert("SYSTEM ERROR", isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { _ in viewModel.errorMessage = nil }
        )) {
            Button("ACKNOWLEDGE", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .onAppear {
            if focusedNavigation == nil && !focusRightPanel {
                focusedNavigation = .target(.dashboard)
            }
        }
    }
    
    private func iconForTarget(_ target: NavigationTarget) -> String {
        switch target {
        case .dashboard: return "chart.bar.xaxis"
        case .scanner: return "magnifyingglass"
        case .forgotten: return "clock.arrow.circlepath"
        case .duplicates: return "doc.on.doc"
        case .uninstaller: return "trash.slash"
        case .organizer: return "folder.badge.gearshape"
        case .systemPurge: return "bolt.fill"
        }
    }
    
    private var terminalLogView: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Draggable Handle
            HStack {
                Spacer()
                Capsule()
                    .fill(neonCyan.opacity(0.5))
                    .frame(width: 40, height: 4)
                Spacer()
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .gesture(
                DragGesture()
                    .onChanged { value in
                        if !isTerminalFullScreen {
                            let newHeight = terminalHeight - value.translation.height
                            if newHeight > 100 && newHeight < 800 {
                                terminalHeight = newHeight
                            }
                        }
                    }
            )
            .onHover { hovering in
                if hovering && !isTerminalFullScreen {
                    NSCursor.resizeUpDown.push()
                } else {
                    NSCursor.pop()
                }
            }
            
            HStack {
                Text("TERMINAL OUTPUT // SYSTEM_LOG")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(neonCyan)
                Spacer()
                
                Button(action: {
                    withAnimation { viewModel.logs.removeAll() }
                }) {
                    Image(systemName: "trash")
                        .foregroundColor(neonCyan)
                        .padding(4)
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    withAnimation {
                        isTerminalFullScreen.toggle()
                    }
                }) {
                    Image(systemName: isTerminalFullScreen ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                        .foregroundColor(neonCyan)
                        .padding(4)
                }
                .buttonStyle(.plain)
                
                Button(action: {
                    withAnimation { showLogs = false }
                }) {
                    Image(systemName: "xmark")
                        .foregroundColor(neonCyan)
                        .padding(4)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal)
            .padding(.bottom, 8)
            
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(viewModel.logs.enumerated()), id: \.offset) { index, log in
                            Text(log)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(neonCyan.opacity(0.8))
                                .textSelection(.enabled)
                                .id(index)
                        }
                    }
                }
                .onChange(of: viewModel.logs.count) { _, _ in
                    withAnimation {
                        proxy.scrollTo(max(0, viewModel.logs.count - 1), anchor: .bottom)
                    }
                }
            }
        }
        .padding(.horizontal)
        .padding(.bottom)
        .frame(height: isTerminalFullScreen ? nil : terminalHeight)
        .frame(maxHeight: isTerminalFullScreen ? .infinity : terminalHeight)
        .background(Color.black.opacity(0.95))
        .border(width: 1, edges: [.top], color: neonCyan)
    }
}

func formatBytes(_ bytes: Int64) -> String {
    let formatter = ByteCountFormatter()
    formatter.allowedUnits = [.useGB, .useMB]
    formatter.countStyle = .file
    return formatter.string(fromByteCount: bytes)
}
