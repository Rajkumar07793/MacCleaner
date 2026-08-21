import SwiftUI

struct SectorScannerView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Binding var showLogs: Bool
    @Binding var focusRightPanel: Bool
    @Binding var focusLeftPanel: Bool
    
    @State private var isPulsing = false
    @State private var showPurgeWarning = false
    @FocusState private var focusedItemId: UUID?
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Filters Row
                HStack {
                    ForEach(DashboardViewModel.FilterType.allCases, id: \.self) { filter in
                        Button(action: {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.currentFilter = filter }
                        }) {
                            Text(filter.rawValue)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundColor(viewModel.currentFilter == filter ? .black : neonCyan)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(viewModel.currentFilter == filter ? neonCyan : Color.clear)
                                .overlay(Rectangle().stroke(neonCyan, lineWidth: 1))
                                .shadow(color: viewModel.currentFilter == filter ? neonCyan : .clear, radius: 5)
                        }
                        .buttonStyle(.plain)
                    }

                    
                    Text("|").foregroundColor(neonCyan.opacity(0.5)).padding(.horizontal, 4)
                    
                    Text("SORT:")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(neonCyan.opacity(0.7))
                    
                    Menu {
                        ForEach(DashboardViewModel.SortType.allCases, id: \.self) { sort in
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
                    
                    Text("|").foregroundColor(neonCyan.opacity(0.5)).padding(.horizontal, 4)
                    
                    Toggle(isOn: $viewModel.includeHiddenFiles) {
                        Text("SHOW HIDDEN")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.7))
                    }
                    .toggleStyle(CheckboxToggleStyle())
                    .onChange(of: viewModel.includeHiddenFiles) { _, _ in
                        Task { await viewModel.startScan() }
                    }
                    
                    Spacer()
                    
                    if !viewModel.filteredItems.isEmpty {
                        Button("SELECT ALL") {
                            SoundManager.shared.playSound("Tink")
                            let ids = viewModel.filteredItems.map { $0.id }
                            viewModel.selection.formUnion(ids)
                        }
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(neonCyan)
                        .buttonStyle(.plain)
                        
                        Text("|").foregroundColor(neonCyan.opacity(0.5))
                        
                        Button("DESELECT ALL") {
                            SoundManager.shared.playSound("Tink")
                            let ids = viewModel.filteredItems.map { $0.id }
                            viewModel.selection.subtract(ids)
                        }
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundColor(neonOrange)
                        .buttonStyle(.plain)
                        
                        Spacer()
                    }
                    
                    // Target Lock Readout
                    if !viewModel.targetFolders.isEmpty {
                        Text("TARGETED SECTORS: \(viewModel.targetFolders.count)")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(neonOrange)
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.3))
                
                // Content
                if viewModel.isScanning {
                    VortexScannerAnimation(color: neonCyan, text: "SCANNING... [\(viewModel.scannedItemCount) ITEMS | \(formatBytes(viewModel.scannedDataSize)) TRAVERSED]")
                } else if viewModel.items.isEmpty {
                    VStack {
                        Spacer()
                        Text("SYSTEM IDLE. AWAITING DIRECTIVES.")
                            .font(.system(.body, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.5))
                        Spacer()
                    }
                } else {
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(viewModel.filteredItems) { item in
                                Button(action: {
                                    SoundManager.shared.playSound("Pop")
                                    if viewModel.selection.contains(item.id) {
                                        viewModel.selection.remove(item.id)
                                    } else {
                                        viewModel.selection.insert(item.id)
                                    }
                                    focusedItemId = item.id
                                }) {
                                    DataNodeView(
                                        item: item,
                                        isSelected: viewModel.selection.contains(item.id),
                                        neonCyan: neonCyan,
                                        neonOrange: neonOrange
                                    )
                                    .background(focusedItemId == item.id ? Color.white.opacity(0.15) : Color.clear)
                                    .overlay(Rectangle().stroke(viewModel.selection.contains(item.id) ? neonOrange : (focusedItemId == item.id ? .white : neonCyan.opacity(0.3)), lineWidth: focusedItemId == item.id ? 3 : 1))
                                    .shadow(color: focusedItemId == item.id ? .white.opacity(0.8) : .clear, radius: focusedItemId == item.id ? 8 : 0)
                                    .scaleEffect(focusedItemId == item.id ? 1.03 : 1.0)
                                    .animation(.spring(), value: focusedItemId)
                                }
                                .buttonStyle(.plain)
                                .focused($focusedItemId, equals: item.id)
                            }
                        }
                        .padding()
                    }
                    .onMoveCommand { direction in
                        guard let currentFocus = focusedItemId,
                              let currentIndex = viewModel.filteredItems.firstIndex(where: { $0.id == currentFocus }) else {
                            if let first = viewModel.filteredItems.first {
                                focusedItemId = first.id
                            }
                            return
                        }
                        
                        switch direction {
                        case .up:
                            if currentIndex > 0 {
                                focusedItemId = viewModel.filteredItems[currentIndex - 1].id
                            }
                        case .down:
                            if currentIndex < viewModel.filteredItems.count - 1 {
                                focusedItemId = viewModel.filteredItems[currentIndex + 1].id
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
                            if focusedItemId == nil {
                                focusedItemId = viewModel.filteredItems.first?.id
                            }
                        }
                    }
                }
                
                // Footer / Control Panel
                HStack(spacing: 20) {
                    VortexButton(title: "SELECT DIRECTORIES", color: neonCyan) {
                        Task {
                            let urls = await openFolderPanel()
                            if !urls.isEmpty {
                                viewModel.addFolders(urls)
                            }
                        }
                    }
                    
                    VortexButton(title: "INITIATE SCAN", color: neonCyan) {
                        SoundManager.shared.playSound("Hero")
                        Task {
                            await viewModel.startScan()
                        }
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "TERMINAL", color: neonCyan) {
                        SoundManager.shared.playSound("Tink")
                        withAnimation { showLogs.toggle() }
                    }
                    
                    VortexButton(title: "PURGE SELECTED", color: neonOrange) {
                        SoundManager.shared.playSound("Basso")
                        withAnimation {
                            showPurgeWarning = true
                        }
                    }
                    .disabled(viewModel.selection.isEmpty)
                    .opacity(viewModel.selection.isEmpty ? 0.3 : 1.0)
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .border(width: 1, edges: [.top], color: neonCyan)
            }
            
            // Dramatic Purge Sequence Overlay
            if showPurgeWarning {
                warningOverlay(
                    title: "WARNING: DATA DESTRUCTION IMMINENT",
                    message: "You are about to permanently delete \(viewModel.selection.count) item(s).",
                    confirmAction: {
                        SoundManager.shared.playSound("Submarine")
                        withAnimation { showPurgeWarning = false }
                        Task {
                            await viewModel.cleanSelected()
                        }
                    },
                    cancelAction: {
                        SoundManager.shared.playSound("Tink")
                        withAnimation { showPurgeWarning = false }
                    }
                )
            }
            
            if viewModel.isDeleting {
                ZStack {
                    Color.black.opacity(0.9).edgesIgnoringSafeArea(.all)
                    VortexScannerAnimation(color: .red, text: "PURGING SECTORS...")
                }
                .zIndex(3)
            }
        }
    }
    
    @MainActor
    private func openFolderPanel() async -> [URL] {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = true
        panel.canCreateDirectories = false
        panel.title = "Select Folder(s)"
        let response = panel.runModal()
        if response == .OK {
            return panel.urls
        }
        return []
    }
    
    private func warningOverlay(title: String, message: String, confirmAction: @escaping () -> Void, cancelAction: @escaping () -> Void) -> some View {
        ZStack {
            Color.black.opacity(0.9)
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 30) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 80))
                    .foregroundColor(.red)
                    .shadow(color: .red, radius: 20)
                
                Text(title)
                    .font(.system(size: 24, weight: .heavy, design: .monospaced))
                    .foregroundColor(.red)
                
                Text(message)
                    .font(.system(size: 14, design: .monospaced))
                    .foregroundColor(.white)
                
                HStack(spacing: 40) {
                    VortexButton(title: "ABORT DIRECTIVE", color: neonCyan, action: cancelAction)
                    VortexButton(title: "CONFIRM DELETION", color: .red, action: confirmAction)
                }
            }
            .padding(40)
            .background(Color.black)
            .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: .red)
            .shadow(color: .red.opacity(0.5), radius: 20)
        }
        .zIndex(2)
    }
}
