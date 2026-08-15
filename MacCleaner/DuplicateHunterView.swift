import SwiftUI

struct DuplicateHunterView: View {
    @StateObject private var viewModel = DuplicateHunterViewModel()
    @State private var showWarning = false
    @State private var isPulsing = false
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    var body: some View {
        ZStack {
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text("DUPLICATE HUNTER")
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
                HStack {
                    Text("SORT BY:")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundColor(neonCyan.opacity(0.7))
                    
                    Menu {
                        ForEach(DuplicateHunterViewModel.SortType.allCases, id: \.self) { sort in
                            Button(sort.rawValue) {
                                NSSound(named: NSSound.Name("Tink"))?.play()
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
                    
                    Spacer()
                }
                .padding(.horizontal)
                .padding(.vertical, 8)
                .background(Color.black.opacity(0.2))
                .border(width: 1, edges: [.bottom], color: neonCyan.opacity(0.3))
                
                if viewModel.isScanning {
                    VortexScannerAnimation(color: neonCyan, text: "SCANNING... [\(viewModel.scannedItemCount) ITEMS | \(formatBytes(viewModel.scannedDataSize)) TRAVERSED]")
                } else if viewModel.duplicateGroups.isEmpty && !viewModel.targetFolders.isEmpty {
                    VStack {
                        Spacer()
                        Text("NO DUPLICATES FOUND IN SECTORS.")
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
                    ScrollView {
                        LazyVStack(spacing: 16) {
                            ForEach(viewModel.sortedGroups) { group in
                                VStack(alignment: .leading, spacing: 0) {
                                    HStack {
                                        Text("\(group.files.count) IDENTICAL FILES FOUND")
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundColor(.black)
                                        Spacer()
                                        Text(formatBytes(group.size))
                                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                                            .foregroundColor(.black)
                                    }
                                    .padding(8)
                                    .background(neonOrange)
                                    
                                    VStack(spacing: 2) {
                                        ForEach(group.files, id: \.self) { url in
                                            HStack {
                                                Image(systemName: viewModel.selection.contains(url) ? "checkmark.square.fill" : "square")
                                                    .foregroundColor(viewModel.selection.contains(url) ? neonOrange : neonCyan)
                                                
                                                VStack(alignment: .leading, spacing: 2) {
                                                    Text(url.lastPathComponent)
                                                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                                                        .foregroundColor(viewModel.selection.contains(url) ? neonOrange : .white)
                                                    
                                                    Text(url.deletingLastPathComponent().path)
                                                        .font(.system(size: 10, design: .monospaced))
                                                        .foregroundColor(.gray)
                                                        .lineLimit(1)
                                                        .truncationMode(.middle)
                                                }
                                                
                                                Spacer()
                                            }
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 6)
                                            .background(Color.black.opacity(0.5))
                                            .onTapGesture {
                                                NSSound(named: NSSound.Name("Pop"))?.play()
                                                if viewModel.selection.contains(url) {
                                                    viewModel.selection.remove(url)
                                                } else {
                                                    viewModel.selection.insert(url)
                                                }
                                            }
                                        }
                                    }
                                    .padding(.bottom, 4)
                                    .background(Color.black.opacity(0.3))
                                    .border(width: 1, edges: [.leading, .trailing, .bottom], color: neonOrange.opacity(0.5))
                                }
                            }
                        }
                        .padding()
                    }
                }
                
                // Footer
                HStack {
                    VortexButton(title: "SELECT TARGETS", color: neonCyan) {
                        Task {
                            let urls = await openFolderPanel()
                            if !urls.isEmpty {
                                viewModel.addFolders(urls)
                                await viewModel.scanForDuplicates()
                            }
                        }
                    }
                    
                    if !viewModel.duplicateGroups.isEmpty {
                        VortexButton(title: "SMART SELECT", color: neonCyan) {
                            NSSound(named: NSSound.Name("Tink"))?.play()
                            withAnimation {
                                viewModel.smartSelect()
                            }
                        }
                        .padding(.leading, 10)
                        
                        VortexButton(title: "DESELECT ALL", color: neonOrange) {
                            NSSound(named: NSSound.Name("Tink"))?.play()
                            withAnimation {
                                viewModel.selection.removeAll()
                            }
                        }
                        .padding(.leading, 10)
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "PURGE SELECTED (\(viewModel.selection.count))", color: neonOrange) {
                        NSSound(named: NSSound.Name("Basso"))?.play()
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
                        
                        Text("WARNING: DELETING \(viewModel.selection.count) CLONES")
                            .font(.system(size: 24, weight: .heavy, design: .monospaced))
                            .foregroundColor(.red)
                        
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
                    VortexScannerAnimation(color: .red, text: "PURGING CLONES...")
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
