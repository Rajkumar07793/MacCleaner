import SwiftUI

struct SystemPurgeView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Binding var showLogs: Bool
    
    @State private var showSystemPurgeWarning = false
    @State private var selectedSystemPurges: Set<DashboardViewModel.PurgeProtocol> = []
    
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
                        NSSound(named: NSSound.Name("Tink"))?.play()
                        if selectedSystemPurges.count == DashboardViewModel.PurgeProtocol.allCases.count {
                            selectedSystemPurges.removeAll()
                        } else {
                            selectedSystemPurges = Set(DashboardViewModel.PurgeProtocol.allCases)
                        }
                    }) {
                        Text(selectedSystemPurges.count == DashboardViewModel.PurgeProtocol.allCases.count ? "DESELECT ALL" : "SELECT ALL")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(neonCyan)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(Color.black.opacity(0.5))
                            .overlay(Rectangle().stroke(neonCyan, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250), spacing: 20)], spacing: 20) {
                        ForEach(DashboardViewModel.PurgeProtocol.allCases, id: \.self) { purge in
                            Button(action: {
                                NSSound(named: NSSound.Name("Hero"))?.play()
                                if selectedSystemPurges.contains(purge) {
                                    selectedSystemPurges.remove(purge)
                                } else {
                                    selectedSystemPurges.insert(purge)
                                }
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
                                .background(selectedSystemPurges.contains(purge) ? neonCyan.opacity(0.2) : Color.black.opacity(0.5))
                                .overlay(Rectangle().stroke(selectedSystemPurges.contains(purge) ? neonOrange : neonCyan, lineWidth: 1))
                                .shadow(color: neonOrange.opacity(0.3), radius: 10)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 40)
                }
                
                Spacer()
                
                HStack {
                    VortexButton(title: "TERMINAL", color: neonCyan) {
                        NSSound(named: NSSound.Name("Tink"))?.play()
                        withAnimation { showLogs.toggle() }
                    }
                    Spacer()
                    if !selectedSystemPurges.isEmpty {
                        VortexButton(title: "EXECUTE SELECTED (\(selectedSystemPurges.count))", color: .red) {
                            NSSound(named: NSSound.Name("Hero"))?.play()
                            withAnimation {
                                showSystemPurgeWarning = true
                            }
                        }
                    }
                }
                .padding()
                .background(Color.black.opacity(0.8))
                .border(width: 1, edges: [.top], color: neonCyan)
            }
            
            if showSystemPurgeWarning && !selectedSystemPurges.isEmpty {
                warningOverlay(
                    title: "WARNING: SYSTEM PURGE AUTHORIZED",
                    message: "Executing \(selectedSystemPurges.count) protocol(s). This will permanently clear developer caches.",
                    confirmAction: {
                        NSSound(named: NSSound.Name("Submarine"))?.play()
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
                        NSSound(named: NSSound.Name("Tink"))?.play()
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
        case .antigravityLeftovers: return "sparkles"
        case .flutterProjects: return "swift"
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
