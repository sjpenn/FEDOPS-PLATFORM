import SwiftUI
import Charts

struct CMMCDashboardView: View {
    let requirements: [CMMCRequirement]
    var onUpdate: (CMMCRequirement, CMMCRequirement.CMMCStatus) -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("CMMC COMPLIANCE POSTURE")
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(.blue)
                
                // Summary Chart
                HStack(spacing: 24) {
                    VStack(alignment: .leading) {
                        Text("Status Overview")
                            .font(.headline)
                        
                        Chart(statusCounts) { item in
                            BarMark(
                                x: .value("Status", item.status.rawValue),
                                y: .value("Count", item.count)
                            )
                            .foregroundStyle(item.status.color.gradient)
                        }
                        .frame(height: 200)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        Text("Compliance Rate")
                            .font(.headline)
                        
                        ZStack {
                            Circle()
                                .stroke(Color.white.opacity(0.1), lineWidth: 20)
                            Circle()
                                .trim(from: 0, to: CGFloat(complianceRate))
                                .stroke(Color.green.gradient, style: StrokeStyle(lineWidth: 20, lineCap: .round))
                                .rotationEffect(.degrees(-90))
                            
                            VStack {
                                Text("\(Int(complianceRate * 100))%")
                                    .font(.title)
                                    .bold()
                                Text("Compliant")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        .frame(height: 150)
                    }
                    .padding()
                    .background(Color.white.opacity(0.05))
                    .cornerRadius(12)
                }
                
                // Domain Breakdown
                Text("Requirement Details")
                    .font(.title2)
                    .bold()
                
                VStack(spacing: 12) {
                    ForEach(requirements) { req in
                        HStack(spacing: 16) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text(req.practiceId)
                                    .font(.caption.monospaced())
                                    .foregroundStyle(.blue)
                                Text(req.title)
                                    .font(.headline)
                                Text(req.description)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                            
                            Spacer()
                            
                            Picker("Status", selection: Binding(
                                get: { req.status },
                                set: { onUpdate(req, $0) }
                            )) {
                                ForEach(CMMCRequirement.CMMCStatus.allCases, id: \.self) { s in
                                    Text(s.rawValue).tag(s)
                                }
                            }
                            .frame(width: 150)
                        }
                        .padding()
                        .background(Color.white.opacity(0.03))
                        .cornerRadius(8)
                    }
                }
            }
            .padding(24)
        }
    }
    
    private var statusCounts: [StatusCount] {
        let groups = Dictionary(grouping: requirements, by: { $0.status })
        return CMMCRequirement.CMMCStatus.allCases.map { status in
            StatusCount(status: status, count: groups[status]?.count ?? 0)
        }
    }
    
    private var complianceRate: Double {
        guard !requirements.isEmpty else { return 0 }
        let compliant = requirements.filter { $0.status == .compliant }.count
        return Double(compliant) / Double(requirements.count)
    }
    
    struct StatusCount: Identifiable {
        var id: String { status.rawValue }
        let status: CMMCRequirement.CMMCStatus
        let count: Int
    }
}

extension CMMCRequirement.CMMCStatus {
    var color: Color {
        switch self {
        case .compliant: return .green
        case .partial: return .orange
        case .nonCompliant: return .red
        case .notApplicable: return .gray
        }
    }
}
