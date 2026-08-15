//
//  ContentView.swift
//  MacCleaner
//
//  Created by RAJKUMAR on 12/08/26.
//

import SwiftUI
import AppKit

enum DashboardMode {
    case scanner
    case systemPurge
}

struct ContentView: View {
    @StateObject private var viewModel = DashboardViewModel()
    @State private var isPulsing = false
    @State private var showPurgeWarning = false
    @State private var showSystemPurgeWarning = false
    @State private var selectedSystemPurge: DashboardViewModel.PurgeProtocol? = nil
    @State private var currentMode: DashboardMode = .scanner
    @State private var showLogs = false
    
    // Theme colors
    let neonCyan = Color(red: 0.0, green: 1.0, blue: 1.0)
    let neonOrange = Color.orange
    let darkBackground = Color(white: 0.05)
    
    var body: some View {
        ZStack {
            // Background
            darkBackground.edgesIgnoringSafeArea(.all)
            
            // Grid Overlay
            GridBackground()
                .stroke(neonCyan.opacity(0.1), lineWidth: 0.5)
            
            VStack(spacing: 0) {
                // Header & HUD
                VStack(spacing: 0) {
                    HStack {
                        Text("J.A.R.V.I.S. PROTOCOL // MAC_CLEANER")
                            .font(.system(size: 20, weight: .bold, design: .monospaced))
                            .foregroundColor(neonCyan)
                            .shadow(color: neonCyan, radius: 5)
                        Spacer()
                        
                        // Mode Toggle
                        HStack(spacing: 0) {
                            Button(action: {
                                NSSound(named: NSSound.Name("Tink"))?.play()
                                withAnimation { currentMode = .scanner }
                            }) {
                                Text("SCANNER")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(currentMode == .scanner ? .black : neonCyan)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(currentMode == .scanner ? neonCyan : Color.clear)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: {
                                NSSound(named: NSSound.Name("Tink"))?.play()
                                withAnimation { currentMode = .systemPurge }
                            }) {
                                Text("SYS-PURGE")
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(currentMode == .systemPurge ? .black : neonOrange)
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, 8)
                                    .background(currentMode == .systemPurge ? neonOrange : Color.clear)
                            }
                            .buttonStyle(.plain)
                        }
                        .overlay(Rectangle().stroke(currentMode == .systemPurge ? neonOrange : neonCyan, lineWidth: 1))
                        .shadow(color: currentMode == .systemPurge ? neonOrange : neonCyan, radius: 5)
                    }
                    
                    // HUD Disk Stats
                    if viewModel.totalVolumeCapacity > 0 {
                        HStack {
                            Text("MAINFRAME STORAGE:")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(.gray)
                            
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Rectangle().fill(Color.gray.opacity(0.3))
                                    
                                    let used = Double(viewModel.totalVolumeCapacity - viewModel.availableVolumeCapacity)
                                    let total = Double(viewModel.totalVolumeCapacity)
                                    let ratio = used / total
                                    
                                    Rectangle()
                                        .fill(neonCyan)
                                        .frame(width: max(0, geo.size.width * CGFloat(ratio)))
                                        .shadow(color: neonCyan, radius: 2)
                                }
                            }
                            .frame(height: 6)
                            
                            Text(String(format: "%.1f GB FREE", Double(viewModel.availableVolumeCapacity) / 1024/1024/1024))
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(neonCyan)
                        }
                        .padding(.top, 8)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.5))
                .border(width: 1, edges: [.bottom], color: currentMode == .systemPurge ? neonOrange : neonCyan)
                
                if currentMode == .scanner {
                    scannerView
                } else {
                    systemPurgeView
                }
            }
            
            // Dramatic Purge Sequence Overlay (Scanner)
            if showPurgeWarning {
                warningOverlay(
                    title: "WARNING: DATA DESTRUCTION IMMINENT",
                    message: "You are about to permanently delete \(viewModel.selection.count) item(s).",
                    confirmAction: {
                        NSSound(named: NSSound.Name("Submarine"))?.play()
                        withAnimation { showPurgeWarning = false }
                        Task {
                            await viewModel.cleanSelected()
                        }
                    },
                    cancelAction: {
                        NSSound(named: NSSound.Name("Tink"))?.play()
                        withAnimation { showPurgeWarning = false }
                    }
                )
            }
            
            // Dramatic Purge Sequence Overlay (System Purge)
            if showSystemPurgeWarning, let protocolToRun = selectedSystemPurge {
                warningOverlay(
                    title: "WARNING: SYSTEM PURGE AUTHORIZED",
                    message: "Executing \(protocolToRun.rawValue) protocol. This will permanently clear developer caches.",
                    confirmAction: {
                        NSSound(named: NSSound.Name("Submarine"))?.play()
                        withAnimation { showSystemPurgeWarning = false }
                        Task {
                            await viewModel.runSystemPurge(protocolToRun)
                        }
                    },
                    cancelAction: {
                        NSSound(named: NSSound.Name("Tink"))?.play()
                        withAnimation { showSystemPurgeWarning = false }
                    }
                )
            }
            
            // Terminal Log Drawer
            if showLogs {
                VStack {
                    Spacer()
                    terminalLogView
                        .transition(.move(edge: .bottom))
                }
                .zIndex(1)
            }
        }
        .frame(minWidth: 800, minHeight: 600)
        .alert("SYSTEM ERROR", isPresented: Binding<Bool>(
            get: { viewModel.errorMessage != nil },
            set: { if !$0 { viewModel.errorMessage = nil } }
        )) {
            Button("ACKNOWLEDGE", role: .cancel) { }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
    }
    
    private var scannerView: some View {
        VStack(spacing: 0) {
            // Filters Row
            HStack {
                ForEach(DashboardViewModel.FilterType.allCases, id: \.self) { filter in
                    Button(action: {
                        NSSound(named: NSSound.Name("Tink"))?.play()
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
                Spacer()
                
                if !viewModel.filteredItems.isEmpty {
                    Button("SELECT ALL") {
                        NSSound(named: NSSound.Name("Tink"))?.play()
                        let ids = viewModel.filteredItems.map { $0.id }
                        viewModel.selection.formUnion(ids)
                    }
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundColor(neonCyan)
                    .buttonStyle(.plain)
                    
                    Text("|").foregroundColor(neonCyan.opacity(0.5))
                    
                    Button("DESELECT ALL") {
                        NSSound(named: NSSound.Name("Tink"))?.play()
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
                VStack {
                    Spacer()
                    Circle()
                        .strokeBorder(neonCyan, lineWidth: 2)
                        .frame(width: 100, height: 100)
                        .scaleEffect(isPulsing ? 1.2 : 0.8)
                        .opacity(isPulsing ? 0 : 1)
                        .animation(.easeOut(duration: 1.5).repeatForever(autoreverses: false), value: isPulsing)
                        .onAppear { isPulsing = true }
                        .onDisappear { isPulsing = false }
                    
                    Text("SCANNING SYSTEM SECTORS...")
                        .font(.system(.body, design: .monospaced))
                        .foregroundColor(neonCyan)
                        .padding(.top)
                    Spacer()
                }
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
                            DataNodeView(
                                item: item,
                                isSelected: viewModel.selection.contains(item.id),
                                neonCyan: neonCyan,
                                neonOrange: neonOrange
                            )
                            .onTapGesture {
                                NSSound(named: NSSound.Name("Pop"))?.play()
                                if viewModel.selection.contains(item.id) {
                                    viewModel.selection.remove(item.id)
                                } else {
                                    viewModel.selection.insert(item.id)
                                }
                            }
                        }
                    }
                    .padding()
                }
            }
            
            // Footer / Control Panel
            HStack(spacing: 20) {
                JarvisButton(title: "SELECT DIRECTORIES", color: neonCyan) {
                    Task {
                        let urls = await openFolderPanel()
                        if !urls.isEmpty {
                            viewModel.addFolders(urls)
                        }
                    }
                }
                
                JarvisButton(title: "INITIATE SCAN", color: neonCyan) {
                    NSSound(named: NSSound.Name("Hero"))?.play()
                    Task {
                        await viewModel.startScan()
                    }
                }
                
                Spacer()
                
                JarvisButton(title: "TERMINAL", color: neonCyan) {
                    NSSound(named: NSSound.Name("Tink"))?.play()
                    withAnimation { showLogs.toggle() }
                }
                
                JarvisButton(title: "PURGE SELECTED", color: neonOrange) {
                    NSSound(named: NSSound.Name("Basso"))?.play()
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
    }
    
    private var systemPurgeView: some View {
        VStack {
            Spacer()
            
            Text("SELECT PURGE PROTOCOL")
                .font(.system(size: 24, weight: .bold, design: .monospaced))
                .foregroundColor(neonOrange)
                .shadow(color: neonOrange, radius: 10)
                .padding(.bottom, 30)
            
            let columns = [GridItem(.flexible()), GridItem(.flexible())]
            
            LazyVGrid(columns: columns, spacing: 20) {
                ForEach(DashboardViewModel.PurgeProtocol.allCases) { purge in
                    Button(action: {
                        NSSound(named: NSSound.Name("Basso"))?.play()
                        selectedSystemPurge = purge
                        withAnimation {
                            showSystemPurgeWarning = true
                        }
                    }) {
                        VStack(spacing: 12) {
                            Image(systemName: "cpu")
                                .font(.system(size: 30))
                                .foregroundColor(neonOrange)
                            
                            Text(purge.rawValue)
                                .font(.system(size: 14, weight: .bold, design: .monospaced))
                                .foregroundColor(neonOrange)
                                .multilineTextAlignment(.center)
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.black.opacity(0.6))
                        .overlay(Rectangle().stroke(neonOrange, lineWidth: 2))
                        .shadow(color: neonOrange.opacity(0.5), radius: 5)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 40)
            
            Spacer()
            
            HStack {
                JarvisButton(title: "TERMINAL", color: neonCyan) {
                    NSSound(named: NSSound.Name("Tink"))?.play()
                    withAnimation { showLogs.toggle() }
                }
                Spacer()
            }
            .padding()
            .background(Color.black.opacity(0.8))
            .border(width: 1, edges: [.top], color: neonCyan)
        }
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
                    JarvisButton(title: "ABORT DIRECTIVE", color: neonCyan, action: cancelAction)
                    
                    JarvisButton(title: "CONFIRM DELETION", color: .red, action: confirmAction)
                }
            }
            .padding(40)
            .background(Color.black)
            .border(width: 2, edges: [.top, .bottom, .leading, .trailing], color: .red)
            .shadow(color: .red.opacity(0.5), radius: 20)
        }
        .zIndex(2)
    }
    
    private var terminalLogView: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text("TERMINAL OUTPUT // SYSTEM_LOG")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(neonCyan)
                Spacer()
                Button(action: {
                    withAnimation { showLogs = false }
                }) {
                    Image(systemName: "xmark")
                        .foregroundColor(neonCyan)
                        .padding(4)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 8)
            
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 4) {
                        ForEach(Array(viewModel.logs.enumerated()), id: \.offset) { index, log in
                            Text(log)
                                .font(.system(size: 11, design: .monospaced))
                                .foregroundColor(neonCyan.opacity(0.8))
                                .id(index)
                        }
                    }
                }
                .onChange(of: viewModel.logs.count) { _ in
                    withAnimation {
                        proxy.scrollTo(max(0, viewModel.logs.count - 1), anchor: .bottom)
                    }
                }
            }
        }
        .padding()
        .frame(height: 250)
        .background(Color.black.opacity(0.95))
        .border(width: 1, edges: [.top], color: neonCyan)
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
}

struct DataNodeView: View {
    let item: CleanerItem
    let isSelected: Bool
    let neonCyan: Color
    let neonOrange: Color
    
    var body: some View {
        HStack {
            Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                .foregroundColor(isSelected ? neonOrange : neonCyan)
                .font(.system(size: 20))
            
            VStack(alignment: .leading, spacing: 4) {
                Text(item.name.uppercased())
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(isSelected ? neonOrange : .white)
                
                Text(item.path.path)
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundColor(.gray)
                    .lineLimit(1)
                    .truncationMode(.middle)
            }
            
            Spacer()
            
            Button(action: {
                NSSound(named: NSSound.Name("Tink"))?.play()
                NSWorkspace.shared.open(item.path)
            }) {
                Image(systemName: "eye")
                    .foregroundColor(isSelected ? neonOrange : neonCyan)
                    .font(.system(size: 14))
                    .padding(8)
                    .background(Color.black.opacity(0.4))
                    .clipShape(Circle())
                    .overlay(Circle().stroke(isSelected ? neonOrange : neonCyan, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .padding(.trailing, 8)
            
            Text(String(format: "%.2f MB", Double(item.size) / 1024 / 1024))
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(isSelected ? neonOrange : neonCyan)
        }
        .padding(12)
        .background(Color.black.opacity(0.6))
        .overlay(
            Rectangle()
                .stroke(isSelected ? neonOrange : neonCyan.opacity(0.3), lineWidth: isSelected ? 2 : 1)
        )
        .shadow(color: isSelected ? neonOrange.opacity(0.5) : Color.clear, radius: 5)
    }
}

struct JarvisButton: View {
    let title: String
    let color: Color
    let action: () -> Void
    
    @State private var isHovering = false
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(isHovering ? .black : color)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isHovering ? color : Color.clear)
                .overlay(
                    Rectangle()
                        .stroke(color, lineWidth: 2)
                )
                .shadow(color: isHovering ? color : Color.clear, radius: 8)
        }
        .buttonStyle(.plain)
        .onHover { hovering in
            withAnimation(.easeInOut(duration: 0.2)) {
                isHovering = hovering
            }
        }
        .onChange(of: isHovering) { newValue in
            if newValue {
                NSSound(named: NSSound.Name("Tink"))?.play()
            }
        }
    }
}

struct GridBackground: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 40
        
        for x in stride(from: 0, through: rect.width, by: step) {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        
        for y in stride(from: 0, through: rect.height, by: step) {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        
        return path
    }
}

extension View {
    func border(width: CGFloat, edges: [Edge], color: Color) -> some View {
        overlay(EdgeBorder(width: width, edges: edges).foregroundColor(color))
    }
}

struct EdgeBorder: Shape {
    var width: CGFloat
    var edges: [Edge]
    
    func path(in rect: CGRect) -> Path {
        var path = Path()
        for edge in edges {
            var x: CGFloat {
                switch edge {
                case .top, .bottom, .leading: return rect.minX
                case .trailing: return rect.maxX - width
                }
            }
            
            var y: CGFloat {
                switch edge {
                case .top, .leading, .trailing: return rect.minY
                case .bottom: return rect.maxY - width
                }
            }
            
            var w: CGFloat {
                switch edge {
                case .top, .bottom: return rect.width
                case .leading, .trailing: return width
                }
            }
            
            var h: CGFloat {
                switch edge {
                case .top, .bottom: return width
                case .leading, .trailing: return rect.height
                }
            }
            path.addRect(CGRect(x: x, y: y, width: w, height: h))
        }
        return path
    }
}

#Preview {
    ContentView()
}
