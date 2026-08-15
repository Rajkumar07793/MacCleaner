import SwiftUI

struct DashboardOverviewView: View {
    @ObservedObject var viewModel: DashboardViewModel
    @Binding var currentTarget: NavigationTarget
    @State private var animatedRatio: Double = 0.0
    
    @EnvironmentObject var themeManager: ThemeManager
    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }
    
    var body: some View {
        VStack(spacing: 40) {
            Text("MAINFRAME STORAGE DIAGNOSTICS")
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(neonCyan)
                .padding(.top, 40)
            
            // Segmented Progress Bar
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Macintosh HD")
                        .font(.system(size: 14, weight: .bold, design: .monospaced))
                        .foregroundColor(.white)
                    Spacer()
                    Text("\(formatBytes(viewModel.availableVolumeCapacity)) AVAILABLE OF \(formatBytes(viewModel.totalVolumeCapacity))")
                        .font(.system(size: 14, design: .monospaced))
                        .foregroundColor(.gray)
                }
                
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        Rectangle()
                            .fill(Color.black)
                            .frame(height: 20)
                            .border(neonCyan.opacity(0.5), width: 1)
                        
                        if viewModel.totalVolumeCapacity > 0 {
                            // Appx allocations for a cool UI effect
                            let appRatio = animatedRatio * 0.4
                            let docRatio = animatedRatio * 0.2
                            let mediaRatio = animatedRatio * 0.2
                            let otherRatio = animatedRatio * 0.2
                            
                            HStack(spacing: 2) {
                                Rectangle().fill(Color.blue).frame(width: geometry.size.width * CGFloat(appRatio))
                                Rectangle().fill(Color.purple).frame(width: geometry.size.width * CGFloat(docRatio))
                                Rectangle().fill(Color.green).frame(width: geometry.size.width * CGFloat(mediaRatio))
                                Rectangle().fill(neonOrange).frame(width: geometry.size.width * CGFloat(otherRatio))
                            }
                            .frame(height: 20)
                        }
                    }
                }
                .frame(height: 20)
                
                // Legend
                HStack(spacing: 15) {
                    LegendItem(color: .blue, text: "APPLICATIONS")
                    LegendItem(color: .purple, text: "DOCUMENTS")
                    LegendItem(color: .green, text: "MEDIA")
                    LegendItem(color: neonOrange, text: "SYSTEM/OTHER")
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.gray)
                .padding(.top, 4)
            }
            .padding()
            .background(Color.black.opacity(0.5))
            .overlay(Rectangle().stroke(neonCyan, lineWidth: 1))
            .padding(.horizontal, 40)
            
            // Action Cards
            HStack(spacing: 20) {
                ActionCard(
                    title: "PERFORMANCE",
                    description: "User caches and developer remnants.",
                    sizeText: "SYS PURGE",
                    buttonText: "SPEED UP",
                    color: .red
                ) {
                    withAnimation { currentTarget = .systemPurge }
                }
                
                ActionCard(
                    title: "JUNK & DUPLICATES",
                    description: "Identical files wasting space.",
                    sizeText: "DUPLICATES",
                    buttonText: "CLEAN UP",
                    color: .blue
                ) {
                    withAnimation { currentTarget = .duplicates }
                }
                
                ActionCard(
                    title: "USER FILES",
                    description: "Unneeded applications and large sectors.",
                    sizeText: "APPS & SECTORS",
                    buttonText: "MANAGE SPACE",
                    color: .purple
                ) {
                    withAnimation { currentTarget = .scanner }
                }
            }
            .padding(.horizontal, 40)
            
            Spacer()
        }
        .onAppear {
            if viewModel.totalVolumeCapacity > 0 {
                let ratio = 1.0 - (Double(viewModel.availableVolumeCapacity) / Double(viewModel.totalVolumeCapacity))
                withAnimation(.easeOut(duration: 1.5)) {
                    animatedRatio = ratio
                }
            }
        }
    }
}

struct LegendItem: View {
    let color: Color
    let text: String
    
    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(text)
        }
    }
}

struct ActionCard: View {
    let title: String
    let description: String
    let sizeText: String
    let buttonText: String
    let color: Color
    let action: () -> Void
    
    var body: some View {
        VStack(spacing: 15) {
            Image(systemName: "cpu")
                .font(.system(size: 30))
                .foregroundColor(color)
            
            Text(title)
                .font(.system(size: 16, weight: .bold, design: .monospaced))
                .foregroundColor(color)
            
            Text(description)
                .font(.system(size: 10, design: .monospaced))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .frame(height: 30)
            
            Text(sizeText)
                .font(.system(size: 20, weight: .bold, design: .monospaced))
                .foregroundColor(.white)
            
            Button(action: {
                NSSound(named: NSSound.Name("Hero"))?.play()
                action()
            }) {
                Text(buttonText)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundColor(color)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(color.opacity(0.1))
                    .overlay(Rectangle().stroke(color, lineWidth: 1))
            }
            .buttonStyle(.plain)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .background(Color.black.opacity(0.5))
        .overlay(Rectangle().stroke(color.opacity(0.5), lineWidth: 1))
    }
}
