import SwiftUI

struct AppUninstallerView: View {
    @StateObject private var viewModel = AppUninstallerViewModel()
    @State private var showWarning = false
    @State private var isPulsing = false
    @FocusState private var focusedAppId: UUID?
    
    @Binding var focusRightPanel: Bool
    @Binding var focusLeftPanel: Bool
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("APP UNINSTALLER")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(neonCyan)
                    
                    if !viewModel.apps.isEmpty {
                        Text("\(viewModel.apps.count) APPS FOUND")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(.gray)
                    }
                    
                    Spacer()
                    
                    Text("SORT BY:")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(neonCyan.opacity(0.7))
                    
                    Menu {
                        ForEach(AppUninstallerViewModel.SortType.allCases, id: \.self) { sort in
                            Button(sort.rawValue) {
                                SoundManager.shared.playSound("Tink")
                                withAnimation { viewModel.currentSort = sort }
                            }
                        }
                    } label: {
                        Text(viewModel.currentSort.rawValue)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundColor(neonOrange)
                    }
                    .menuStyle(BorderlessButtonMenuStyle())
                    .frame(width: 100, alignment: .leading)
                }
                .padding()
                .background(Color.black.opacity(0.3))
                
                if viewModel.isScanning {
                    VortexScannerAnimation(color: neonCyan, text: "SCANNING APPLICATIONS...")
                } else if viewModel.apps.isEmpty {
                    VStack {
                        Spacer()
                        VortexButton(title: "SCAN FOR APPLICATIONS", color: neonCyan) {
                            SoundManager.shared.playSound("Hero")
                            Task { await viewModel.scanApps() }
                        }
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(viewModel.sortedApps) { app in
                                Button(action: {
                                    SoundManager.shared.playSound("Pop")
                                    if viewModel.selection.contains(app.id) {
                                        viewModel.selection.remove(app.id)
                                    } else {
                                        viewModel.selection.insert(app.id)
                                    }
                                    focusedAppId = app.id
                                }) {
                                    HStack {
                                        Image(systemName: viewModel.selection.contains(app.id) ? "checkmark.square.fill" : "square")
                                            .foregroundColor(viewModel.selection.contains(app.id) ? neonOrange : neonCyan)
                                            .font(.system(size: 20))
                                        
                                        Image(nsImage: app.icon)
                                            .resizable()
                                            .frame(width: 32, height: 32)
                                        
                                        VStack(alignment: .leading, spacing: 4) {
                                            Text(app.name.uppercased())
                                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                                .foregroundColor(viewModel.selection.contains(app.id) ? neonOrange : .white)
                                            
                                            Text(app.path.path)
                                                .font(.system(size: 10, design: .monospaced))
                                                .foregroundColor(.gray)
                                                .lineLimit(1)
                                                .truncationMode(.middle)
                                        }
                                        
                                        Spacer()
                                        
                                        Text(formatBytes(app.size))
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundColor(viewModel.selection.contains(app.id) ? neonOrange : neonCyan)
                                            .frame(width: 80, alignment: .trailing)
                                    }
                                    .padding()
                                    .background(focusedAppId == app.id ? Color.white.opacity(0.15) : Color.black.opacity(0.5))
                                    .overlay(Rectangle().stroke(viewModel.selection.contains(app.id) ? neonOrange : (focusedAppId == app.id ? .white : neonCyan.opacity(0.3)), lineWidth: focusedAppId == app.id ? 3 : 1))
                                    .shadow(color: focusedAppId == app.id ? .white.opacity(0.8) : .clear, radius: focusedAppId == app.id ? 8 : 0)
                                    .scaleEffect(focusedAppId == app.id ? 1.03 : 1.0)
                                    .animation(.spring(), value: focusedAppId)
                                }
                                .buttonStyle(.plain)
                                .focused($focusedAppId, equals: app.id)
                            }
                        }
                        .padding()
                    }
                    .onMoveCommand { direction in
                        guard let currentFocus = focusedAppId,
                              let currentIndex = viewModel.sortedApps.firstIndex(where: { $0.id == currentFocus }) else {
                            if let first = viewModel.sortedApps.first {
                                focusedAppId = first.id
                            }
                            return
                        }
                        
                        switch direction {
                        case .up:
                            if currentIndex > 0 {
                                focusedAppId = viewModel.sortedApps[currentIndex - 1].id
                            }
                        case .down:
                            if currentIndex < viewModel.sortedApps.count - 1 {
                                focusedAppId = viewModel.sortedApps[currentIndex + 1].id
                            }
                        case .left:
                            focusLeftPanel = true
                        default:
                            break
                        }
                    }
                    .onChange(of: focusRightPanel) { _, newValue in
                        if newValue {
                            focusRightPanel = false
                            if focusedAppId == nil {
                                focusedAppId = viewModel.sortedApps.first?.id
                            }
                        }
                    }
                }
                
                // Footer
                HStack {
                    VortexButton(title: "RESCAN", color: neonCyan) {
                        Task { await viewModel.scanApps() }
                    }
                    
                    if !viewModel.apps.isEmpty {
                        VortexButton(title: "SELECT ALL", color: neonCyan) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection = Set(viewModel.apps.map { $0.id }) }
                        }
                        .padding(.leading, 10)
                        
                        VortexButton(title: "DESELECT ALL", color: neonOrange) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection.removeAll() }
                        }
                        .padding(.leading, 10)
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "UNINSTALL SELECTED", color: neonOrange) {
                        SoundManager.shared.playSound("Basso")
                        withAnimation { showWarning = true }
                    }
                    .disabled(viewModel.selection.isEmpty)
                    .opacity(viewModel.selection.isEmpty ? 0.3 : 1.0)
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .border(width: 1, edges: [.top], color: neonCyan)
            }
            
            if showWarning {
                ZStack {
                    Color.black.opacity(0.9).edgesIgnoringSafeArea(.all)
                    
                    VStack(spacing: 30) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.system(size: 80))
                            .foregroundColor(.red)
                            .opacity(isPulsing ? 0.3 : 1.0)
                            .onAppear {
                                withAnimation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true)) {
                                    isPulsing = true
                                }
                            }
                        
                        Text("WARNING: PERMANENT DELETION")
                            .font(.system(size: 24, weight: .heavy, design: .monospaced))
                            .foregroundColor(.red)
                        
                        Text("You are about to uninstall \(viewModel.selection.count) application(s) and all related data files.")
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundColor(.white)
                        
                        HStack(spacing: 40) {
                            VortexButton(title: "ABORT", color: neonCyan) {
                                withAnimation { showWarning = false }
                            }
                            VortexButton(title: "CONFIRM PURGE", color: .red) {
                                withAnimation { showWarning = false }
                                Task { await viewModel.uninstallSelected() }
                            }
                        }
                    }
                    .padding(40)
                    .background(Color.black)
                    .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: .red)
                }
                .zIndex(2)
            }
            
            if viewModel.isDeleting {
                ZStack {
                    Color.black.opacity(0.9).edgesIgnoringSafeArea(.all)
                    VortexScannerAnimation(color: .red, text: "PURGING APPLICATIONS...")
                }
                .zIndex(3)
            }
        }
        .onAppear {
            if viewModel.apps.isEmpty && !viewModel.isScanning {
                Task { await viewModel.scanApps() }
            }
        }
    }
}
