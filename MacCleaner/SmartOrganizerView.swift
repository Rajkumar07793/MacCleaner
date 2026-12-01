import SwiftUI
import AppKit

struct SmartOrganizerView: View {
    @StateObject private var viewModel = SmartOrganizerViewModel()
    @EnvironmentObject var themeManager: ThemeManager

    var neonCyan: Color { themeManager.primary }
    var neonOrange: Color { themeManager.secondary }

    var body: some View {
        VStack(spacing: 0) {
            // Top Controls
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SMART FILE ORGANIZER")
                        .font(.system(size: 16, weight: .bold, design: .monospaced))
                        .foregroundColor(neonOrange)
                    Text("TARGET: \(viewModel.targetFolder.path)")
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundColor(.gray)
                        .lineLimit(1)
                        .truncationMode(.middle)
                }

                Spacer()

                VortexButton(title: "CHOOSE FOLDER", color: neonCyan) {
                    SoundManager.shared.playSound("Tink")
                    let panel = NSOpenPanel()
                    panel.canChooseDirectories = true
                    panel.canChooseFiles = false
                    panel.allowsMultipleSelection = false
                    if panel.runModal() == .OK, let url = panel.url {
                        viewModel.targetFolder = url
                        Task { await viewModel.scanFolder() }
                    }
                }

                VortexButton(title: viewModel.isScanning ? "SCANNING..." : "PREVIEW PLAN", color: neonCyan) {
                    SoundManager.shared.playSound("Hero")
                    Task { await viewModel.scanFolder() }
                }
                .disabled(viewModel.isScanning)
            }
            .padding()
            .background(Color.black.opacity(0.6))
            .border(width: 1, edges: [.bottom], color: neonCyan)

            // File Plan List
            if viewModel.plans.isEmpty {
                VStack(spacing: 14) {
                    Spacer()
                    Image(systemName: "folder.badge.gearshape")
                        .font(.system(size: 48))
                        .foregroundColor(neonCyan.opacity(0.5))
                    Text(viewModel.statusMessage ?? "CLICK 'PREVIEW PLAN' TO CATEGORIZE LOOSE FILES")
                        .font(.system(size: 13, design: .monospaced))
                        .foregroundColor(.gray)
                    Spacer()
                }
            } else {
                ScrollView {
                    LazyVStack(spacing: 10) {
                        ForEach(viewModel.plans) { plan in
                            let isSelected = viewModel.selection.contains(plan.id)
                            HStack(spacing: 12) {
                                Image(systemName: isSelected ? "checkmark.square.fill" : "square")
                                    .foregroundColor(isSelected ? neonOrange : neonCyan)
                                    .font(.system(size: 18))

                                VStack(alignment: .leading, spacing: 3) {
                                    Text(plan.fileName)
                                        .font(.system(size: 13, weight: .bold, design: .monospaced))
                                        .foregroundColor(.white)
                                        .lineLimit(1)
                                    Text("→ \(plan.category.rawValue)/\(plan.fileName)")
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(neonCyan.opacity(0.8))
                                        .lineLimit(1)
                                }

                                Spacer()

                                Text(plan.category.rawValue.uppercased())
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundColor(neonOrange)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 4)
                                    .background(neonOrange.opacity(0.12))
                                    .overlay(Rectangle().stroke(neonOrange.opacity(0.5), lineWidth: 1))

                                Text(formatBytes(plan.size))
                                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                                    .foregroundColor(neonCyan)
                                    .frame(width: 80, alignment: .trailing)
                            }
                            .padding(12)
                            .background(Color.black.opacity(0.5))
                            .overlay(Rectangle().stroke(isSelected ? neonOrange : neonCyan.opacity(0.3), lineWidth: 1))
                            .contentShape(Rectangle())
                            .onTapGesture {
                                if isSelected {
                                    viewModel.selection.remove(plan.id)
                                } else {
                                    viewModel.selection.insert(plan.id)
                                }
                            }
                        }
                    }
                    .padding()
                }
            }

            // Bottom Action Bar
            HStack {
                if let msg = viewModel.statusMessage {
                    Text(msg)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(.gray)
                }

                Spacer()

                VortexButton(
                    title: viewModel.isOrganizing ? "ORGANIZING..." : "ORGANIZE SELECTED (\(viewModel.selection.count))",
                    color: neonOrange
                ) {
                    SoundManager.shared.playSound("Hero")
                    Task { await viewModel.organizeSelected() }
                }
                .disabled(viewModel.selection.isEmpty || viewModel.isOrganizing)
                .opacity(viewModel.selection.isEmpty ? 0.3 : 1.0)
            }
            .padding()
            .background(Color.black.opacity(0.8))
            .border(width: 1, edges: [.top], color: neonCyan)
        }
    }
}
