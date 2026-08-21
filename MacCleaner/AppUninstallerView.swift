import SwiftUI

struct AppUninstallerView: View {
    @StateObject private var viewModel = AppUninstallerViewModel()
    @State private var showWarning = false
    @State private var isPulsing = false
    enum FocusElement: Hashable {
        case rescan
        case selectAll
        case deselectAll
        case gridItem(UUID)
        case execute
    }
    
    @FocusState private var focusedElement: FocusElement?
    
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
                    ScrollViewReader { proxy in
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
                                    focusedElement = .gridItem(app.id)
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
                                    .background(focusedElement == .gridItem(app.id) ? Color.white.opacity(0.15) : Color.black.opacity(0.5))
                                    .overlay(Rectangle().stroke(viewModel.selection.contains(app.id) ? neonOrange : (focusedElement == .gridItem(app.id) ? .white : neonCyan.opacity(0.3)), lineWidth: focusedElement == .gridItem(app.id) ? 3 : 1))
                                    .shadow(color: focusedElement == .gridItem(app.id) ? .white.opacity(0.8) : .clear, radius: focusedElement == .gridItem(app.id) ? 8 : 0)
                                    .scaleEffect(focusedElement == .gridItem(app.id) ? 1.03 : 1.0)
                                    .animation(.spring(), value: focusedElement)
                                }
                                .buttonStyle(.plain)
                                .focused($focusedElement, equals: .gridItem(app.id))
                                .id(FocusElement.gridItem(app.id))
                            }
                        }
                        }
                        .padding()
                        .onChange(of: focusedElement) { _, newValue in
                            if let newValue {
                                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
                            }
                        }
                    }

                }
                
                // Footer
                HStack {
                    VortexButton(title: "RESCAN", color: neonCyan, isFocused: focusedElement == .rescan) {
                        Task { await viewModel.scanApps() }
                        focusedElement = .rescan
                    }
                    .focused($focusedElement, equals: .rescan)
                    
                    if !viewModel.apps.isEmpty {
                        VortexButton(title: "SELECT ALL", color: neonCyan, isFocused: focusedElement == .selectAll) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection = Set(viewModel.apps.map { $0.id }) }
                            focusedElement = .selectAll
                        }
                        .padding(.leading, 10)
                        .focused($focusedElement, equals: .selectAll)
                        
                        VortexButton(title: "DESELECT ALL", color: neonOrange, isFocused: focusedElement == .deselectAll) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection.removeAll() }
                            focusedElement = .deselectAll
                        }
                        .padding(.leading, 10)
                        .focused($focusedElement, equals: .deselectAll)
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "UNINSTALL SELECTED", color: neonOrange, isFocused: focusedElement == .execute) {
                        SoundManager.shared.playSound("Basso")
                        withAnimation { showWarning = true }
                        focusedElement = .execute
                    }
                    .disabled(viewModel.selection.isEmpty)
                    .opacity(viewModel.selection.isEmpty ? 0.3 : 1.0)
                    .focused($focusedElement, equals: .execute)
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .border(width: 1, edges: [.top], color: neonCyan)
            }
            .onMoveCommand { direction in
                guard !viewModel.sortedApps.isEmpty else {
                    if direction == .left { 
                        focusLeftPanel = true
                        focusedElement = nil
                    }
                    return
                }
                
                guard let currentFocus = focusedElement else {
                    focusedElement = .rescan
                    return
                }
                
                switch currentFocus {
                case .rescan:
                    switch direction {
                    case .right: focusedElement = viewModel.apps.isEmpty ? .execute : .selectAll
                    case .up: focusedElement = .gridItem(viewModel.sortedApps.last!.id)
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    default: break
                    }
                case .selectAll:
                    switch direction {
                    case .left: focusedElement = .rescan
                    case .right: focusedElement = .deselectAll
                    case .up: focusedElement = .gridItem(viewModel.sortedApps.last!.id)
                    default: break
                    }
                case .deselectAll:
                    switch direction {
                    case .left: focusedElement = .selectAll
                    case .right: focusedElement = .execute
                    case .up: focusedElement = .gridItem(viewModel.sortedApps.last!.id)
                    default: break
                    }
                case .execute:
                    switch direction {
                    case .left: focusedElement = viewModel.apps.isEmpty ? .rescan : .deselectAll
                    case .up: focusedElement = .gridItem(viewModel.sortedApps.last!.id)
                    default: break
                    }
                case .gridItem(let appId):
                    let currentIndex = viewModel.sortedApps.firstIndex(where: { $0.id == appId }) ?? 0
                    switch direction {
                    case .up:
                        if currentIndex > 0 {
                            focusedElement = .gridItem(viewModel.sortedApps[currentIndex - 1].id)
                        }
                    case .down:
                        if currentIndex < viewModel.sortedApps.count - 1 {
                            focusedElement = .gridItem(viewModel.sortedApps[currentIndex + 1].id)
                        } else {
                            focusedElement = .rescan
                        }
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    default:
                        break
                    }
                }
            }
            .onChange(of: focusRightPanel) { _, newValue in
                if newValue {
                    focusRightPanel = false
                    if focusedElement == nil {
                        focusedElement = .rescan
                    }
                }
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
