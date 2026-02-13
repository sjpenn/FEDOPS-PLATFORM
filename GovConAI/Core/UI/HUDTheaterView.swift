import SwiftUI

struct HUDTheaterView: View {
    @Binding var isPresented: Bool
    let title: String
    let content: String
    
    var body: some View {
        ZStack {
            Color.black.opacity(0.85)
                .ignoresSafeArea()
                .onTapGesture { isPresented = false }
            
            VStack(spacing: 0) {
                // Header
                HStack {
                    Text(title.uppercased())
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                        .foregroundStyle(.blue)
                    
                    Spacer()
                    
                    Button(action: { isPresented = false }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding()
                .background(Color.white.opacity(0.05))
                
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        Text(content)
                            .font(.system(size: 18, design: .monospaced))
                            .foregroundStyle(.white)
                            .lineSpacing(8)
                    }
                    .padding(32)
                }
                
                // Footer / HUD Decorations
                HStack {
                    Text("SYSTEM: THEATER_MODE_ALPHA_V1")
                    Spacer()
                    Text(Date().formatted())
                }
                .font(.system(size: 10, design: .monospaced))
                .foregroundStyle(.blue.opacity(0.6))
                .padding()
                .background(Color.white.opacity(0.02))
            }
            .frame(maxWidth: 800, maxHeight: 800)
            .background(Color(hex: "0F172A"))
            .clipShape(RoundedRectangle(cornerRadius: 24))
            .overlay(
                RoundedRectangle(cornerRadius: 24)
                    .stroke(LinearGradient(colors: [.blue, .clear, .blue], startPoint: .topLeading, endPoint: .bottomTrailing), lineWidth: 1)
            )
            .shadow(color: .blue.opacity(0.3), radius: 40)
        }
    }
}
