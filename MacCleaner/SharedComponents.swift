import SwiftUI
import Combine

struct GridBackground: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        let step: CGFloat = 40
        
        for x in stride(from: 0, to: rect.width, by: step) {
            path.move(to: CGPoint(x: x, y: 0))
            path.addLine(to: CGPoint(x: x, y: rect.height))
        }
        
        for y in stride(from: 0, to: rect.height, by: step) {
            path.move(to: CGPoint(x: 0, y: y))
            path.addLine(to: CGPoint(x: rect.width, y: y))
        }
        
        return path
    }
}

struct VortexButton: View {
    let title: String
    let color: Color
    var isFocused: Bool = false
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(color)
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(isFocused ? Color.white.opacity(0.15) : Color.black)
                .overlay(Rectangle().stroke(isFocused ? .white : color, lineWidth: isFocused ? 3 : 2))
                .shadow(color: isFocused ? .white.opacity(0.8) : color.opacity(0.5), radius: isFocused ? 8 : 5)
                .scaleEffect(isFocused ? 1.05 : 1.0)
                .animation(.spring(), value: isFocused)
        }
        .buttonStyle(.plain)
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
                SoundManager.shared.playSound("Tink")
                NSWorkspace.shared.open(item.path)
            }) {
                Image(systemName: "eye")
                    .foregroundColor(isSelected ? neonOrange : neonCyan)
                    .font(.system(size: 14))
                    .padding(8)
                    .background(Color.black.opacity(0.4))
                    .clipShape(Circle())
            }
            .buttonStyle(.plain)
            
            Text(formatBytes(item.size))
                .font(.system(size: 12, weight: .bold, design: .monospaced))
                .foregroundColor(isSelected ? neonOrange : neonCyan)
                .frame(width: 80, alignment: .trailing)
        }
        .padding()
        .background(Color.black.opacity(0.5))
        .overlay(Rectangle().stroke(isSelected ? neonOrange : neonCyan.opacity(0.3), lineWidth: 1))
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

struct VortexScannerAnimation: View {
    let color: Color
    let text: String
    
    @State private var isPulsing = false
    @State private var rotation: Double = 0.0
    
    var body: some View {
        VStack {
            Spacer()
            ZStack {
                // Outer ring
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: 2)
                    .frame(width: 120, height: 120)
                
                // Pulsing rings
                Circle()
                    .stroke(color, lineWidth: 2)
                    .frame(width: 120, height: 120)
                    .scaleEffect(isPulsing ? 1.8 : 0.5)
                    .opacity(isPulsing ? 0 : 0.8)
                    .animation(.easeOut(duration: 2).repeatForever(autoreverses: false), value: isPulsing)
                
                Circle()
                    .stroke(color, lineWidth: 2)
                    .frame(width: 120, height: 120)
                    .scaleEffect(isPulsing ? 1.4 : 0.2)
                    .opacity(isPulsing ? 0 : 1)
                    .animation(.easeOut(duration: 2).delay(0.6).repeatForever(autoreverses: false), value: isPulsing)
                
                // Radar sweep
                Circle()
                    .trim(from: 0, to: 0.25)
                    .stroke(color, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                    .frame(width: 100, height: 100)
                    .rotationEffect(.degrees(rotation))
                    .animation(.linear(duration: 1.5).repeatForever(autoreverses: false), value: rotation)
                
                // Center dot
                Circle()
                    .fill(color)
                    .frame(width: 12, height: 12)
                    .shadow(color: color, radius: 10)
            }
            .onAppear {
                isPulsing = true
                rotation = 360
            }
            .padding(.bottom, 20)
            
            Text(text)
                .font(.system(size: 14, weight: .bold, design: .monospaced))
                .foregroundColor(color)
                .shadow(color: color.opacity(0.8), radius: 5)
            Spacer()
        }
    }
}
