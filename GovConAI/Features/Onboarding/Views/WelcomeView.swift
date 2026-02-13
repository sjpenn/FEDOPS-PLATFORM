import SwiftUI

struct WelcomeView: View {
    let onContinue: () -> Void
    
    @State private var isAnimating = false
    @State private var showText = false
    
    var body: some View {
        VStack(spacing: 40) {
            Spacer()
            
            // Pulsing Entity Animation
            ZStack {
                // Outer Glow
                Circle()
                    .fill(Color.blue.opacity(0.15))
                    .frame(width: 280, height: 280)
                    .scaleEffect(isAnimating ? 1.2 : 0.9)
                    .blur(radius: isAnimating ? 40 : 20)
                
                // Secondary Pulse
                Circle()
                    .stroke(Color.blue.opacity(0.3), lineWidth: 1)
                    .frame(width: 240, height: 240)
                    .scaleEffect(isAnimating ? 1.1 : 0.95)
                    .opacity(isAnimating ? 0.2 : 0.8)
                
                // Core Entity
                ZStack {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [.blue, .black],
                                center: .center,
                                startRadius: 0,
                                endRadius: 100
                            )
                        )
                        .frame(width: 200, height: 200)
                        .shadow(color: .blue.opacity(0.5), radius: 20)
                    
                    // Stylized Intelligence Grid
                    ForEach(0..<8) { i in
                        Circle()
                            .stroke(Color.white.opacity(0.2), lineWidth: 0.5)
                            .frame(width: CGFloat(i * 25))
                    }
                    
                    Image(systemName: "cpu.fill")
                        .font(.system(size: 60))
                        .foregroundStyle(.white)
                        .symbolEffect(.pulse, options: .repeating, isActive: true)
                }
                .scaleEffect(isAnimating ? 1.05 : 1.0)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                    isAnimating = true
                }
            }
            
            VStack(spacing: 12) {
                Text("FEDOPS AI")
                    .font(.system(size: 42, weight: .black, design: .monospaced))
                    .foregroundStyle(.white)
                    .tracking(8)
                    .opacity(showText ? 1 : 0)
                    .offset(y: showText ? 0 : 20)
                
                Text("ENTITY INTELLIGENCE MODULE")
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundStyle(.blue.opacity(0.8))
                    .tracking(3)
                    .opacity(showText ? 1 : 0)
                    .offset(y: showText ? 0 : 20)
            }
            
            Spacer()
            
            Button(action: onContinue) {
                HStack {
                    Text("INITIALIZE PROTOCOL")
                    Image(systemName: "chevron.right")
                }
                .font(.system(size: 16, weight: .black, design: .monospaced))
                .padding(.horizontal, 40)
                .padding(.vertical, 16)
                .background {
                    Capsule()
                        .stroke(Color.blue, lineWidth: 2)
                        .background(Color.blue.opacity(0.1))
                }
                .foregroundStyle(.white)
                .shadow(color: .blue.opacity(0.4), radius: 10)
            }
            .buttonStyle(.plain)
            .opacity(showText ? 1 : 0)
            .padding(.bottom, 60)
        }
        .onAppear {
            withAnimation(.easeOut(duration: 1).delay(0.5)) {
                showText = true
            }
        }
    }
}

#Preview {
    ZStack {
        Color.black.ignoresSafeArea()
        WelcomeView(onContinue: {})
    }
}
