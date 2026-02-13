import SwiftUI

struct AnalysisSidePanel: View {
    let opportunity: Opportunity
    @State private var selectedTier: AnalysisReport.ReportType = .base
    @State private var baseReport: AnalysisReport?
    @State private var deepReport: AnalysisReport?
    @State private var isAnalyzingBase = false
    @State private var isAnalyzingDeep = false
    
    let onClose: () -> Void
    
    var body: some View {
        HStack(spacing: 0) {
            Color.black.opacity(0.3)
                .onTapGesture { withAnimation { onClose() } }
            
            VStack(spacing: 0) {
                header
                
                // Tier Selection
                Picker("Analysis Tier", selection: $selectedTier) {
                    Text("Base (5Ws)").tag(AnalysisReport.ReportType.base)
                    Text("Deep (Solicitation)").tag(AnalysisReport.ReportType.deep)
                }
                .pickerStyle(.segmented)
                .padding()
                .background(Theme.Colors.surface)
                
                content
                
                footer
            }
            .frame(width: 550)
            .background(Theme.Colors.background)
            .shadow(radius: 10)
        }
        .transition(.move(edge: .trailing))
        .zIndex(100)
        .task {
            await loadReports()
        }
    }
    
    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Label("Strategic Analysis", systemImage: "sparkles")
                    .font(.headline)
                    .foregroundStyle(Theme.Colors.primary)
                
                Text(opportunity.title)
                    .font(.caption)
                    .foregroundStyle(Theme.Colors.secondary)
                    .lineLimit(1)
            }
            Spacer()
            
            Button(action: { withAnimation { onClose() } }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.title2)
                    .foregroundStyle(Theme.Colors.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding()
        .background(Theme.Colors.surface)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Theme.Colors.SAM.border), alignment: .bottom)
    }
    
    @ViewBuilder
    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                let currentReport = selectedTier == .base ? baseReport : deepReport
                let isAnalyzing = selectedTier == .base ? isAnalyzingBase : isAnalyzingDeep
                
                if isAnalyzing {
                    VStack(alignment: .leading, spacing: 12) {
                        ThinkingIndicator()
                        Text("GovCon AI is processing...")
                            .font(.caption)
                            .foregroundStyle(Theme.Colors.secondary)
                    }
                    .padding()
                } else if let report = currentReport {
                    Text(report.reportData)
                        .font(Theme.Typography.bodyFont(size: 15))
                        .foregroundStyle(Theme.Colors.text)
                        .lineSpacing(4)
                        .textSelection(.enabled)
                        .padding()
                } else {
                    ContentUnavailableView(
                        "No \(selectedTier.rawValue.capitalized) Analysis",
                        systemImage: selectedTier == .base ? "chart.bar.doc.horizontal" : "doc.text.magnifyingglass",
                        description: Text("Generate a professional \(selectedTier.rawValue) report for this opportunity.")
                    )
                    
                    Button(action: { runAnalysis() }) {
                        Label("Run \(selectedTier.rawValue.capitalized) Analysis", systemImage: "play.fill")
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Theme.Colors.primary.opacity(0.1))
                            .foregroundStyle(Theme.Colors.primary)
                            .cornerRadius(8)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.Colors.primary.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .padding()
                }
            }
        }
    }
    
    private var footer: some View {
        VStack(spacing: 0) {
            Divider()
            HStack(spacing: 16) {
                let currentReport = selectedTier == .base ? baseReport : deepReport
                
                if let report = currentReport {
                    Button(action: { exportAndShare() }) {
                        Label("Email Report", systemImage: "envelope.fill")
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Theme.Colors.success)
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }
                    .buttonStyle(.plain)
                    
                    Menu {
                        Button("Export PDF") { export(as: .pdf) }
                        Button("Export Word (RTF)") { export(as: .rtf) }
                    } label: {
                        Label("Export", systemImage: "square.and.arrow.up")
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Theme.Colors.cta)
                            .foregroundStyle(.white)
                            .cornerRadius(8)
                    }
                    .menuStyle(.borderlessButton)
                    
                    Spacer()
                    
                    Button("Re-run") { runAnalysis() }
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.secondary)
                }
            }
            .padding()
            .background(Theme.Colors.surface)
        }
    }
    
    // MARK: - Actions
    
    private func loadReports() async {
        do {
            baseReport = try await OpportunityAnalysisService.shared.fetchLatestReport(for: opportunity.id, type: .base)
            deepReport = try await OpportunityAnalysisService.shared.fetchLatestReport(for: opportunity.id, type: .deep)
        } catch {
            print("Failed to load reports: \(error)")
        }
    }
    
    private func runAnalysis() {
        if selectedTier == .base { isAnalyzingBase = true } else { isAnalyzingDeep = true }
        
        Task {
            do {
                if selectedTier == .base {
                    baseReport = try await OpportunityAnalysisService.shared.runBaseAnalysis(for: opportunity)
                } else {
                    deepReport = try await OpportunityAnalysisService.shared.runDeepAnalysis(for: opportunity)
                }
            } catch {
                print("Analysis failed: \(error)")
            }
            isAnalyzingBase = false
            isAnalyzingDeep = false
        }
    }
    
    private func export(as format: ExportFormat) {
        let report = selectedTier == .base ? baseReport : deepReport
        guard let report = report else { return }
        
        do {
            let url: URL
            if format == .pdf {
                url = try ReportExportService.generatePDF(report: report, title: opportunity.title)
            } else {
                url = try ReportExportService.generateRTF(report: report, title: opportunity.title)
            }
            NSWorkspace.shared.activateFileViewerSelecting([url])
        } catch {
            print("Export failed: \(error)")
        }
    }
    
    private func exportAndShare() {
        let report = selectedTier == .base ? baseReport : deepReport
        guard let report = report else { return }
        
        Task {
            do {
                let pdfURL = try ReportExportService.generatePDF(report: report, title: opportunity.title)
                let rtfURL = try ReportExportService.generateRTF(report: report, title: opportunity.title)
                
                SharingService.emailReport(
                    pdfURL: pdfURL,
                    rtfURL: rtfURL,
                    subject: "GovCon AI Analysis: \(opportunity.title)"
                )
            } catch {
                print("Share failed: \(error)")
            }
        }
    }
    
    enum ExportFormat {
        case pdf
        case rtf
    }
}
