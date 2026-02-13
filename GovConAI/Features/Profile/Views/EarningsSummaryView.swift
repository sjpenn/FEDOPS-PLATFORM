import SwiftUI

struct EarningsSummaryView: View {
    @Bindable var viewModel: ProfileViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("TOTAL OBLIGATED REVENUE")
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    
                    Text(viewModel.aggregatedEarnings, format: .currency(code: "USD"))
                        .font(.system(size: 32, weight: .black, design: .monospaced))
                        .foregroundStyle(.white)
                }
                
                Spacer()
                
                CircularProgressView(progress: 0.7) // Mocking a "Market Health" or similar stat
                    .frame(width: 60, height: 60)
            }
            
            HStack(spacing: 20) {
                StatItem(label: "ACTIVE CONTRACTS", value: "\(viewModel.contracts.count)", icon: "doc.text.fill", color: .blue)
                StatItem(label: "SOWS RETRIEVED", value: "\(viewModel.artifacts.count)", icon: "text.magnifyingglass", color: .orange)
            }
        }
        .padding()
        .background(
            ZStack {
                Color.blue.opacity(0.05)
                LinearGradient(colors: [.blue.opacity(0.1), .clear], startPoint: .topLeading, endPoint: .bottomTrailing)
            }
        )
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.blue.opacity(0.2), lineWidth: 1))
    }
}

struct StatItem: View {
    let label: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.1))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 0) {
                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .monospaced))
                    .foregroundStyle(.white)
                Text(label)
                    .font(.system(size: 8, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct CircularProgressView: View {
    let progress: Double
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.white.opacity(0.1), lineWidth: 4)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(Color.orange, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            
            VStack(spacing: 0) {
                Text("\(Int(progress * 100))%")
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                Text("HEALTH")
                    .font(.system(size: 6, weight: .bold, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
    }
}
