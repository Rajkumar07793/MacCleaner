import SwiftUI

struct ForgottenSectorsView: View {
    @StateObject private var viewModel = ForgottenSectorsViewModel()
    @State private var showWarning = false
    @State private var isPulsing = false
    @FocusState private var focusedSectorId: UUID?
    
    @Binding var focusRightPanel: Bool
    @Binding var focusLeftPanel: Bool
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    let dateFormatter: DateFormatter = {
        let df = DateFormatter()
        df.dateStyle = .medium
        df.timeStyle = .none
        return df
    }()
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("FORGOTTEN SECTORS (>\(viewModel.minimumSizeMB)MB, >\(viewModel.olderThanMonths) MONTHS OLD)")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(neonCyan)
                    
                    Spacer()
                    
                    if !viewModel.targetFolders.isEmpty {
                        Text("TARGETS: \(viewModel.targetFolders.count)")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(neonOrange)
                    }
                }
                .padding(.horizontal)
                .padding(.top, 16)
                .padding(.bottom, 8)
                .background(Color.black.opacity(0.3))
                
                // Config Row
                HStack(spacing: 20) {
                    HStack {
                        Text("MIN SIZE:")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.7))
                        
                        Menu {
                            Button("10 MB") { viewModel.minimumSizeMB = 10 }
                            Button("50 MB") { viewModel.minimumSizeMB = 50 }
                            Button("100 MB") { viewModel.minimumSizeMB = 100 }
                            Button("500 MB") { viewModel.minimumSizeMB = 500 }
                            Button("1 GB") { viewModel.minimumSizeMB = 1024 }
                        } label: {
                            Text(viewModel.minimumSizeMB >= 1024 ? "\(viewModel.minimumSizeMB / 1024) GB" : "\(viewModel.minimumSizeMB) MB")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(neonCyan)
                        }
                        .menuStyle(BorderlessButtonMenuStyle())
                        .frame(width: 80)
                    }
                    
                    Text("|").foregroundColor(neonCyan.opacity(0.3))
                    
                    HStack {
                        Text("OLDER THAN:")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.7))
                        
                        Menu {
                            ForEach([1, 3, 6, 12, 24], id: \.self) { months in
                                Button("\(months) MONTHS") {
                                    SoundManager.shared.playSound("Tink")
                                    viewModel.olderThanMonths = months
                                    Task { await viewModel.scanForForgottenSectors() }
                                }
                            }
                        } label: {
                            Text("\(viewModel.olderThanMonths) MONTHS")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundColor(neonOrange)
                        }
                        .menuStyle(BorderlessButtonMenuStyle())
                        .frame(width: 80, alignment: .leading)
                        
                        Text("|").foregroundColor(neonCyan.opacity(0.5)).padding(.horizontal, 4)
                        
                        Text("SORT:")
                            .font(.system(size: 10, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.7))
                        
                        Menu {
                            ForEach(ForgottenSectorsViewModel.SortType.allCases, id: \.self) { sort in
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
                            Task { await viewModel.scanForForgottenSectors() }
                        }
                        
                        Spacer()
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.2))
                .border(width: 1, edges: [.bottom], color: neonCyan.opacity(0.3))
                
                if viewModel.isScanning {
                    VortexScannerAnimation(color: neonCyan, text: "SCANNING... [\(viewModel.scannedItemCount) ITEMS | \(formatBytes(viewModel.scannedDataSize)) TRAVERSED]")
                } else if viewModel.forgottenFiles.isEmpty && !viewModel.targetFolders.isEmpty {
                    VStack {
                        Spacer()
                        Text("NO FORGOTTEN MASSIVE FILES DETECTED.")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.5))
                        Spacer()
                    }
                } else if viewModel.targetFolders.isEmpty {
                    VStack {
                        Spacer()
                        Text("SELECT TARGET DIRECTORIES TO BEGIN.")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(neonCyan.opacity(0.5))
                        Spacer()
                    }
                } else {
                    ScrollViewReader { proxy in
                        ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(viewModel.sortedFiles) { file in
                                Button(action: {
                                    SoundManager.shared.playSound("Pop")
                                    if viewModel.selection.contains(file.id) {
                                        viewModel.selection.remove(file.id)
                                    } else {
                                        viewModel.selection.insert(file.id)
                                    }
                                    focusedSectorId = file.id
                                }) {
                                    ForgottenFileRow(
                                        file: file,
                                        isSelected: viewModel.selection.contains(file.id),
                                        neonOrange: neonOrange,
                                        neonCyan: neonCyan
                                    )
                                    .overlay(Rectangle().fill(focusedSectorId == file.id ? Color.white.opacity(0.15) : Color.clear))
                                    .overlay(Rectangle().stroke(viewModel.selection.contains(file.id) ? neonOrange : (focusedSectorId == file.id ? .white : neonCyan.opacity(0.3)), lineWidth: focusedSectorId == file.id ? 3 : 1))
                                    .shadow(color: focusedSectorId == file.id ? .white.opacity(0.8) : .clear, radius: focusedSectorId == file.id ? 8 : 0)
                                    .scaleEffect(focusedSectorId == file.id ? 1.03 : 1.0)
                                    .animation(.spring(), value: focusedSectorId)
                                }
                                .buttonStyle(.plain)
                                .focused($focusedSectorId, equals: file.id)
                                .id(file.id)
                            }
                        }
                        }
                        .padding()
                        .onChange(of: focusedSectorId) { _, newValue in
                            if let newValue {
                                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
                            }
                        }
                    }
                    .onMoveCommand { direction in
                        guard let currentFocus = focusedSectorId,
                              let currentIndex = viewModel.sortedFiles.firstIndex(where: { $0.id == currentFocus }) else {
                            if let first = viewModel.sortedFiles.first {
                                focusedSectorId = first.id
                            }
                            return
                        }
                        
                        switch direction {
                        case .up:
                            if currentIndex > 0 {
                                focusedSectorId = viewModel.sortedFiles[currentIndex - 1].id
                            }
                        case .down:
                            if currentIndex < viewModel.sortedFiles.count - 1 {
                                focusedSectorId = viewModel.sortedFiles[currentIndex + 1].id
                            }
                        case .left:
                            focusLeftPanel = true
                            focusedSectorId = nil
                        default:
                            break
                        }
                    }
                    .onChange(of: focusRightPanel) { _, newValue in
                        if newValue {
                            focusRightPanel = false
                            if focusedSectorId == nil {
                                focusedSectorId = viewModel.sortedFiles.first?.id
                            }
                        }
                    }
                }
                
                // Footer
                HStack {
                    VortexButton(title: "SELECT TARGETS", color: neonCyan) {
                        Task {
                            let urls = await openFolderPanel()
                            if !urls.isEmpty {
                                viewModel.addFolders(urls)
                                await viewModel.scanForForgottenSectors()
                            }
                        }
                    }
                    
                    if !viewModel.forgottenFiles.isEmpty {
                        VortexButton(title: "SELECT ALL", color: neonCyan) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection = Set(viewModel.forgottenFiles.map { $0.id }) }
                        }
                        .padding(.leading, 10)
                        
                        VortexButton(title: "DESELECT ALL", color: neonOrange) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation { viewModel.selection.removeAll() }
                        }
                        .padding(.leading, 10)
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "PURGE SELECTED", color: neonOrange) {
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
                        
                        Text("You are about to delete \(viewModel.selection.count) massive file(s).")
                            .font(.system(size: 14, design: .monospaced))
                            .foregroundColor(.white)
                        
                        HStack(spacing: 40) {
                            VortexButton(title: "ABORT", color: neonCyan) {
                                withAnimation { showWarning = false }
                            }
                            VortexButton(title: "CONFIRM PURGE", color: .red) {
                                withAnimation { showWarning = false }
                                Task { await viewModel.deleteSelected() }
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
                    VortexScannerAnimation(color: .red, text: "PURGING SECURED SECTORS...")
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
        panel.title = "Select Folder(s) to Scan"
        let response = panel.runModal()
        if response == .OK {
            return panel.urls
        }
        return []
    }
}

struct ForgottenFileRow: View {
    let file: ForgottenFile
    let isSelected: Bool
    let neonOrange: Color
    let neonCyan: Color
    
    var body: some View {
        HStack {
            Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                .foregroundColor(isSelected ? neonOrange : neonCyan)
                .font(.system(size: 20))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(file.name)
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? neonOrange : .white)
                
                Text(file.url.path)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(formatBytes(file.size))
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? neonOrange : neonCyan)
                Text("MODIFIED: \(file.dateModified.formatted(date: .abbreviated, time: .omitted))")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(neonOrange)
            }
            .frame(width: 140, alignment: .trailing)
        }
        .padding()
        .background(Color.black.opacity(0.5))
        .overlay(Rectangle().stroke(isSelected ? neonOrange : neonCyan.opacity(0.3), lineWidth: 1))
    }
}
