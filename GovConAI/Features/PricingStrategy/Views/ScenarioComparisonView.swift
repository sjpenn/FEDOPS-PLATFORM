import SwiftUI

struct ScenarioComparisonView: View {
    let summaries: [ScenarioSummary]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading) {
                    Text("PRICING SCENARIO ARCHITECT")
                        .font(.system(size: 16, weight: .black, design: .monospaced))
                        .foregroundStyle(.green)
                    Text("Side-by-side Scenario Analysis")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            
            ScrollView(.horizontal, showsIndicators: true) {
                HStack(alignment: .top, spacing: 16) {
                    ForEach(summaries) { summary in
                        VStack(alignment: .leading, spacing: 12) {
                            Text(summary.name.uppercased())
                                .font(.system(size: 14, weight: .bold))
                                .padding(.bottom, 4)
                                .border(width: 1, edges: [.bottom], color: .green.opacity(0.3))
                            
                            VStack(alignment: .leading, spacing: 8) {
                                ComparisonRow(label: "Grand Total", value: summary.grandTotal.formatted(.currency(code: "USD")), isBold: true, color: .green)
                                Divider()
                                ComparisonRow(label: "Fringe", value: summary.fringe.formatted(.percent))
                                ComparisonRow(label: "Overhead", value: summary.overhead.formatted(.percent))
                                ComparisonRow(label: "G&A", value: summary.ga.formatted(.percent))
                                ComparisonRow(label: "Fee", value: summary.fee.formatted(.percent))
                                ComparisonRow(label: "Escalation", value: summary.escalation.formatted(.percent))
                            }
                        }
                        .padding()
                        .frame(width: 200)
                        .background(Color.white.opacity(0.05))
                        .cornerRadius(12)
                        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
                    }
                }
                .padding(.bottom, 20)
            }
            
            // Delta Analysis (if at least 2)
            if summaries.count >= 2 {
                let base = summaries[0]
                let compare = summaries[1]
                let delta = compare.grandTotal - base.grandTotal
                let percent = (delta / base.grandTotal) * 100
                
                HStack {
                    Image(systemName: "info.circle.fill")
                        .foregroundStyle(.blue)
                    Text("Comparison: '\(compare.name)' is \(abs(percent), specifier: "%.1f")% \(delta > 0 ? "higher" : "lower") than '\(base.name)'")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                }
                .padding()
                .background(Color.blue.opacity(0.1))
                .cornerRadius(8)
            }
        }
        .padding(24)
        .background(Color(white: 0.08))
        .frame(width: 700, height: 450)
    }
}

struct ComparisonRow: View {
    let label: String
    let value: String
    var isBold: Bool = false
    var color: Color = .primary
    
    var body: some View {
        HStack {
            Text(label)
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(.secondary)
            Spacer()
            Text(value)
                .font(.system(size: 13, weight: isBold ? .bold : .regular))
                .foregroundStyle(color)
        }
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
