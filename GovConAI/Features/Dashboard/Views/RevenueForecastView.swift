import SwiftUI
import Charts

struct RevenueForecastView: View {
    let projections: [RevenueProjection]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("12-MONTH REVENUE FORECAST")
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.blue)
            
            Chart {
                ForEach(projections) { projection in
                    AreaMark(
                        x: .value("Month", projection.month),
                        y: .value("Revenue", projection.projectedRevenue)
                    )
                    .foregroundStyle(LinearGradient(colors: [.blue.opacity(0.3), .blue.opacity(0.1)], startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.catmullRom)
                    
                    LineMark(
                        x: .value("Month", projection.month),
                        y: .value("Revenue", projection.projectedRevenue)
                    )
                    .foregroundStyle(.blue)
                    .lineStyle(StrokeStyle(lineWidth: 3))
                    .interpolationMethod(.catmullRom)
                }
            }
            .frame(height: 200)
            .chartXAxis {
                AxisMarks(values: .stride(by: .month, count: 3)) { value in
                    AxisValueLabel(format: .dateTime.month(.abbreviated))
                }
            }
            .chartYAxis {
                AxisMarks { value in
                    AxisValueLabel(format: .currency(code: "USD").precision(.fractionLength(0)))
                }
            }
            
            HStack {
                Label("Weighted Pipeline + Backlog", systemImage: "chart.line.uptrend.xyaxis")
                    .font(.system(size: 10, design: .monospaced))
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .background(Color.white.opacity(0.05))
        .cornerRadius(12)
    }
}
