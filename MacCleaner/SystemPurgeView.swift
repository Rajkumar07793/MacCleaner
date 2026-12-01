import SwiftUI

struct SystemPurgeView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Binding var showLogs: Bool
    @Binding var focusRightPanel: Bool
    @Binding var focusLeftPanel: Bool
    
    @State private var showSystemPurgeWarning = false
    @State private var selectedSystemPurges: Set<DashboardViewModel.PurgeProtocol> = []
    @State private var availableWidth: CGFloat = 800
    enum FocusElement: Hashable {
        case selectAll
        case gridItem(DashboardViewModel.PurgeProtocol)
        case terminal
        case execute
    }
    
    @FocusState private var focusedElement: FocusElement?
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    var body: some View {
        ZStack {
            VStack {
                HStack {
                    Text("DEVELOPER SYSTEM PURGE")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(neonOrange)
                    
                    Spacer()
                    
                    Button(action: {
                        SoundManager.shared.playSound("Tink")
                        if selectedSystemPurges.count == DashboardViewModel.PurgeProtocol.allCases.count {
                            selectedSystemPurges.removeAll()
                        } else {
                            selectedSystemPurges = Set(DashboardViewModel.PurgeProtocol.allCases)
                        }
                        focusedElement = .selectAll
                    }) {
                        Text(selectedSystemPurges.count == DashboardViewModel.PurgeProtocol.allCases.count ? "DESELECT ALL" : "SELECT ALL")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(neonCyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(focusedElement == .selectAll ? Color.white.opacity(0.15) : Color.black.opacity(0.5))
                            .overlay(Rectangle().stroke(focusedElement == .selectAll ? .white : neonCyan, lineWidth: focusedElement == .selectAll ? 2 : 1))
                            .shadow(color: focusedElement == .selectAll ? .white.opacity(0.8) : .clear, radius: focusedElement == .selectAll ? 8 : 0)
                            .scaleEffect(focusedElement == .selectAll ? 1.05 : 1.0)
                            .animation(.spring(), value: focusedElement)
                    }
                    .buttonStyle(.plain)
                    .focused($focusedElement, equals: .selectAll)
                }
                .padding()
                
                GeometryReader { geometry in
                    ScrollViewReader { proxy in
                        ScrollView {
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 20)], spacing: 20) {
                            ForEach(DashboardViewModel.PurgeProtocol.allCases, id: \.self) { purge in
                                Button(action: {
                                    SoundManager.shared.playSound("Hero")
                                    if selectedSystemPurges.contains(purge) {
                                        selectedSystemPurges.remove(purge)
                                    } else {
                                        selectedSystemPurges.insert(purge)
                                    }
                                    focusedElement = .gridItem(purge)
                                }) {
                                    VStack(spacing: 12) {
                                        Image(systemName: iconForPurge(purge))
                                            .font(.system(size: 30))
                                            .foregroundColor(neonOrange)
                                        
                                        Text(purge.rawValue)
                                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                                            .foregroundColor(neonCyan)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 30)
                                    .background(selectedSystemPurges.contains(purge) ? neonCyan.opacity(0.2) : (focusedElement == .gridItem(purge) ? Color.white.opacity(0.15) : Color.black.opacity(0.5)))
                                    .overlay(Rectangle().stroke(selectedSystemPurges.contains(purge) ? neonOrange : (focusedElement == .gridItem(purge) ? .white : neonCyan), lineWidth: focusedElement == .gridItem(purge) ? 3 : 1))
                                    .shadow(color: focusedElement == .gridItem(purge) ? .white.opacity(0.8) : neonOrange.opacity(0.3), radius: focusedElement == .gridItem(purge) ? 12 : 10)
                                    .scaleEffect(focusedElement == .gridItem(purge) ? 1.05 : 1.0)
                                    .animation(.spring(), value: focusedElement)
                                }
                                .buttonStyle(.plain)
                                .focused($focusedElement, equals: .gridItem(purge))
                                .id(FocusElement.gridItem(purge))
                            }
                        }
                        }
                        .padding(.horizontal, 40)
                        .onChange(of: focusedElement) { _, newValue in
                            if let newValue {
                                withAnimation { proxy.scrollTo(newValue, anchor: .center) }
                            }
                        }
                    }
                    .onAppear { availableWidth = geometry.size.width }
                    .onChange(of: geometry.size.width) { _, w in availableWidth = w }
                }
                
                Spacer()
                
                HStack {
                    VortexButton(title: "TERMINAL", color: neonCyan, isFocused: focusedElement == .terminal) {
                        SoundManager.shared.playSound("Tink")
                        withAnimation { showLogs.toggle() }
                        focusedElement = .terminal
                    }
                    .focused($focusedElement, equals: .terminal)
                    Spacer()
                    if !selectedSystemPurges.isEmpty {
                        VortexButton(title: "EXECUTE SELECTED (\(selectedSystemPurges.count))", color: .red, isFocused: focusedElement == .execute) {
                            SoundManager.shared.playSound("Hero")
                            withAnimation {
                                showSystemPurgeWarning = true
                            }
                            focusedElement = .execute
                        }
                        .focused($focusedElement, equals: .execute)
                    }
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .border(width: 1, edges: [.top], color: neonCyan)
            }
            .onMoveCommand { direction in
                let purges = DashboardViewModel.PurgeProtocol.allCases
                let contentWidth = availableWidth - 80
                let columnCount = max(1, Int((contentWidth + 20) / 270))
                
                guard let currentFocus = focusedElement else {
                    focusedElement = .gridItem(purges.first!)
                    return
                }
                
                switch currentFocus {
                case .selectAll:
                    switch direction {
                    case .down: focusedElement = .gridItem(purges.first!)
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    default: break
                    }
                case .terminal:
                    switch direction {
                    case .up: focusedElement = .gridItem(purges.last!)
                    case .right: if !selectedSystemPurges.isEmpty { focusedElement = .execute }
                    case .left:
                        focusLeftPanel = true
                        focusedElement = nil
                    default: break
                    }
                case .execute:
                    switch direction {
                    case .up: focusedElement = .gridItem(purges.last!)
                    case .left: focusedElement = .terminal
                    default: break
                    }
                case .gridItem(let purge):
                    let currentIndex = purges.firstIndex(of: purge) ?? 0
                    switch direction {
                    case .up:
                        if currentIndex >= columnCount {
                            focusedElement = .gridItem(purges[currentIndex - columnCount])
                        } else {
                            focusedElement = .selectAll
                        }
                    case .down:
                        if currentIndex + columnCount < purges.count {
                            focusedElement = .gridItem(purges[currentIndex + columnCount])
                        } else {
                            focusedElement = .terminal
                        }
                    case .left:
                        if currentIndex > 0 {
                            focusedElement = .gridItem(purges[currentIndex - 1])
                        } else {
                            focusLeftPanel = true
                            focusedElement = nil
                        }
                    case .right:
                        if currentIndex < purges.count - 1 {
                            focusedElement = .gridItem(purges[currentIndex + 1])
                        }
                    default:
                        break
                    }
                }
            }
            .onChange(of: focusRightPanel) { _, newValue in
                if newValue {
                    focusRightPanel = false
                    if focusedElement == nil {
                        focusedElement = .gridItem(DashboardViewModel.PurgeProtocol.allCases.first!)
                    }
                }
            }
            
            if showSystemPurgeWarning && !selectedSystemPurges.isEmpty {
                warningOverlay(
                    title: "WARNING: SYSTEM PURGE AUTHORIZED",
                    message: "Executing \(selectedSystemPurges.count) protocol(s). This will permanently clear developer caches.",
                    confirmAction: {
                        SoundManager.shared.playSound("Submarine")
                        withAnimation { showSystemPurgeWarning = false }
                        let purgesToRun = selectedSystemPurges
                        selectedSystemPurges.removeAll()
                        Task {
                            for purge in purgesToRun {
                                await viewModel.runSystemPurge(purge)
                            }
                        }
                    },
                    cancelAction: {
                        SoundManager.shared.playSound("Tink")
                        withAnimation { showSystemPurgeWarning = false }
                    }
                )
            }
        }
    }
    
    private func iconForPurge(_ purge: DashboardViewModel.PurgeProtocol) -> String {
        switch purge {
        case .xcodeDerivedData: return "hammer.fill"
        case .xcodeSimulators: return "iphone"
        case .iosDeviceSupport: return "cable.connector"
        case .gradleCache: return "cup.and.saucer.fill"
        case .npmCache: return "shippingbox.fill"
        case .cocoapodsCache: return "leaf.fill"
        case .flutterProjects: return "swift"
        case .dockerPrune: return "shippingbox.and.arrow.backward.fill"
        case .nodeModules: return "folder.badge.minus"
        case .homebrewCache: return "mug.fill"
        case .userCaches: return "memorychip"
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
                    VortexButton(title: "ABORT DIRECTIVE", color: neonCyan, action: cancelAction)
                    VortexButton(title: "CONFIRM PURGE", color: .red, action: confirmAction)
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
