import SwiftUI

struct DuplicateHunterView: View {
    @StateObject private var viewModel = DuplicateHunterViewModel()
    @State private var showWarning = false
    @State private var isPulsing = false
    
    enum FocusElement: Hashable {
        case selectTargets
        case selectAll
        case gridItem(URL)
        case terminal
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
                    ScrollViewReader { proxy in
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
                                            Button(action: {
                                                SoundManager.shared.playSound("Pop")
                                                if viewModel.selection.contains(url) {
                                                    viewModel.selection.remove(url)
                                                } else {
                                                    viewModel.selection.insert(url)
                                                }
                                                focusedElement = .gridItem(url)
                                            }) {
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
                                                .background(focusedElement == .gridItem(url) ? Color.white.opacity(0.15) : Color.black.opacity(0.5))
                                                .overlay(Rectangle().stroke(focusedElement == .gridItem(url) ? .white : .clear, lineWidth: focusedElement == .gridItem(url) ? 3 : 0))
                                                .shadow(color: focusedElement == .gridItem(url) ? .white.opacity(0.8) : .clear, radius: focusedElement == .gridItem(url) ? 8 : 0)
                                                .scaleEffect(focusedElement == .gridItem(url) ? 1.03 : 1.0)
                                                .animation(.spring(), value: focusedElement)
                                            }
                                            .buttonStyle(.plain)
                                            .focused($focusedElement, equals: .gridItem(url))
                                            .id(FocusElement.gridItem(url))
                                        }
                                    }
                                    .padding(.bottom, 4)
                                    .background(Color.black.opacity(0.3))
                                    .border(width: 1, edges: [.leading, .trailing, .bottom], color: neonOrange.opacity(0.5))
                                }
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
                    VortexButton(title: "SELECT TARGETS", color: neonCyan, isFocused: focusedElement == .selectTargets) {
                        SoundManager.shared.playSound("Tink")
                        Task {
                            let urls = await openFolderPanel()
                            if !urls.isEmpty {
                                viewModel.addFolders(urls)
                                await viewModel.scanForDuplicates()
                            }
                        }
                        focusedElement = .selectTargets
                    }
                    .focused($focusedElement, equals: .selectTargets)
                    
                    if !viewModel.duplicateGroups.isEmpty {
                        VortexButton(title: "SMART SELECT", color: neonCyan, isFocused: focusedElement == .selectAll) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation {
                                viewModel.smartSelect()
                            }
                            focusedElement = .selectAll
                        }
                        .padding(.leading, 10)
                        .focused($focusedElement, equals: .selectAll)
                        
                        VortexButton(title: "DESELECT ALL", color: neonOrange) {
                            SoundManager.shared.playSound("Tink")
                            withAnimation {
                                viewModel.selection.removeAll()
                            }
                        }
                        .padding(.leading, 10)
                    }
                    
                    Spacer()
                    
                    VortexButton(title: "PURGE SELECTED (\(viewModel.selection.count))", color: neonOrange, isFocused: focusedElement == .execute) {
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
                let flatUrls = viewModel.sortedGroups.flatMap { $0.files }
                guard !flatUrls.isEmpty else {
                    if direction == .left { 
                        focusLeftPanel = true
                        focusedElement = nil
                    }
                    return
                }
                
                guard let currentFocus = focusedElement else {
                    focusedElement = .selectTargets
                    return
                }
                
                switch currentFocus {
                case .selectTargets:
                    switch direction {
                    case .right: focusedElement = .selectAll
                    case .up: focusedElement = .gridItem(flatUrls.last!)
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    default: break
                    }
                case .selectAll:
                    switch direction {
                    case .left: focusedElement = .selectTargets
                    case .right: focusedElement = .execute
                    case .up: focusedElement = .gridItem(flatUrls.last!)
                    default: break
                    }
                case .terminal:
                    // We don't have a terminal button on this screen, but if we did
                    break
                case .execute:
                    switch direction {
                    case .up: focusedElement = .gridItem(flatUrls.last!)
                    case .left: focusedElement = .selectAll
                    default: break
                    }
                case .gridItem(let urlId):
                    let currentIndex = flatUrls.firstIndex(of: urlId) ?? 0
                    switch direction {
                    case .up:
                        if currentIndex > 0 {
                            focusedElement = .gridItem(flatUrls[currentIndex - 1])
                        }
                    case .down:
                        if currentIndex < flatUrls.count - 1 {
                            focusedElement = .gridItem(flatUrls[currentIndex + 1])
                        } else {
                            focusedElement = .selectTargets
                        }
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    case .right:
                        break // List is 1 column
                    default:
                        break
                    }
                }
            }
            .onChange(of: focusRightPanel) { _, newValue in
                if newValue {
                    focusRightPanel = false
                    if focusedElement == nil {
                        focusedElement = .selectTargets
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
