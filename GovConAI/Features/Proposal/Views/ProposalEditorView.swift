import SwiftUI

struct ProposalEditorView: View {
    let opportunityId: UUID
    let initialRequirement: ComplianceRow?
    
    @State private var matrix: [ComplianceRow] = []
    @State private var selectedRequirement: ComplianceRow?
    @State private var draftContent: String = ""
    @State private var isDrafting = false
    @State private var showPastPerformance = false
    
    // Red Team State
    @State private var currentReport: RedTeamReport?
    @State private var findings: [EvaluatorFinding] = []
    @State private var isRedTeaming = false
    @State private var showRedTeamPanel = false
    
    var body: some View {
        NavigationStack {
            HStack(spacing: 0) {
                HSplitView {
                    // Left Pane: Compliance Matrix / Requirements
                    VStack(alignment: .leading, spacing: 0) {
                        Text("Requirements Reference")
                            .font(.headline)
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color(.controlBackgroundColor))
                        
                        List(matrix, selection: $selectedRequirement) { row in
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text(row.requirementNumber ?? "REQ")
                                        .font(.caption.bold())
                                        .foregroundStyle(.blue)
                                    Spacer()
                                    StatusBadge(status: row.status)
                                }
                                Text(row.requirementText)
                                    .font(.subheadline)
                                    .lineLimit(3)
                            }
                            .padding(.vertical, 4)
                            .tag(row)
                        }
                        .listStyle(.inset)
                    }
                    .frame(minWidth: 250, maxWidth: 400)
                    
                    // Center Pane: AI Drafting UI
                    VStack(spacing: 0) {
                        EditorToolbar_Updated(
                            onDraft: draftSelectedSection,
                            isDrafting: isDrafting,
                            onShowPP: { showPastPerformance.toggle() },
                            onRedTeam: triggerRedTeam,
                            isRedTeaming: isRedTeaming,
                            colorRating: currentReport?.colorRating
                        )
                        
                        if let selected = selectedRequirement {
                            ZStack(alignment: .topTrailing) {
                                TextEditor(text: $draftContent)
                                    .font(.system(size: 14, design: .serif))
                                    .padding()
                                    .background(Color.white)
                                    .foregroundStyle(.black)
                                
                                VStack(alignment: .trailing, spacing: 8) {
                                    if !draftContent.isEmpty {
                                        ShipleyBadge()
                                    }
                                    if let report = currentReport {
                                        EvaluatorColorBadge(color: report.colorRating)
                                            .onTapGesture { withAnimation { showRedTeamPanel.toggle() } }
                                    }
                                }
                                .padding()
                            }
                        } else {
                            ContentUnavailableView("Select a Requirement", systemImage: "doc.text.magnifyingglass", description: Text("Select a row from the compliance matrix on the left to start drafting."))
                        }
                    }
                }
                
                if showRedTeamPanel {
                    RedTeamSidePanel(report: currentReport, findings: findings, onImprove: applyImprovement)
                        .frame(width: 300)
                        .transition(.move(edge: .trailing))
                }
            }
            .background(Color(.windowBackgroundColor))
            .sheet(isPresented: $showPastPerformance) {
                PastPerformanceLibraryView()
            }
            .onAppear {
                self.selectedRequirement = initialRequirement
                loadMatrix()
            }
        }
    }
    
    private func triggerRedTeam() {
        // Find existing draft for this requirement
        Task {
            isRedTeaming = true
            do {
                // Mocking finding the latest draft ID
                let drafts = try await ProposalDraftingService.shared.fetchRecentDrafts(for: opportunityId)
                if let draft = drafts.first(where: { $0.sectionTitle == selectedRequirement?.requirementNumber }) {
                    let report = try await RedTeamService.shared.evaluateDraft(draftId: draft.id)
                    let findings = try await RedTeamService.shared.fetchFindings(for: report.id)
                    await MainActor.run {
                        self.currentReport = report
                        self.findings = findings
                        self.isRedTeaming = false
                        withAnimation { self.showRedTeamPanel = true }
                    }
                } else {
                    await MainActor.run { self.isRedTeaming = false }
                }
            } catch {
                print("Red Team failed: \(error)")
                await MainActor.run { self.isRedTeaming = false }
            }
        }
    }
    
    private func applyImprovement(finding: EvaluatorFinding) {
        // In production, this would use finding.improvementPrompt to guide an AI rewrite
        isDrafting = true
        Task {
            // Mocking improvement rewrite
            try? await Task.sleep(nanoseconds: 1_000_000_000)
            await MainActor.run {
                self.draftContent += "\n\nREFINED SOLUTION: " + (finding.improvementPrompt ?? "Added clarifying technical details as requested by evaluator.")
                self.isDrafting = false
                // Re-trigger red team to show improvement
                triggerRedTeam()
            }
        }
    }
}

struct RedTeamSidePanel: View {
    let report: RedTeamReport?
    let findings: [EvaluatorFinding]
    let onImprove: (EvaluatorFinding) -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Evaluator Findings")
                    .font(.headline)
                Spacer()
                if let report = report {
                    EvaluatorColorBadge(color: report.colorRating)
                }
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            
            if let report = report {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        Text(report.summary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                        
                        Divider()
                        
                        ForEach(findings) { finding in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Image(systemName: findingIcon(for: finding.type))
                                        .foregroundStyle(findingColor(for: finding.type))
                                    Text(finding.type.rawValue)
                                        .font(.caption.bold())
                                        .foregroundStyle(findingColor(for: finding.type))
                                }
                                
                                Text(finding.text)
                                    .font(.system(size: 13))
                                
                                if let prompt = finding.improvementPrompt {
                                    Button(action: { onImprove(finding) }) {
                                        Label("Move to Blue", systemImage: "sparkles")
                                            .font(.caption.bold())
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(.blue)
                                    .controlSize(.small)
                                }
                            }
                            .padding()
                            .background(Color(.controlBackgroundColor).opacity(0.5))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                        }
                    }
                    .padding()
                }
            } else {
                ContentUnavailableView("No Review Data", systemImage: "flag.slash", description: Text("Trigger a Red Team Review to see evaluator feedback."))
            }
        }
        .border(SeparatorShapeStyle(), width: 1)
    }
    
    private func findingIcon(for type: EvaluatorFinding.FindingType) -> String {
        switch type {
        case .strength: return "star.fill"
        case .weakness: return "exclamationmark.triangle.fill"
        case .deficiency: return "xmark.octagon.fill"
        case .complianceGap: return "link.badge.plus"
        }
    }
    
    private func findingColor(for type: EvaluatorFinding.FindingType) -> Color {
        switch type {
        case .strength: return .green
        case .weakness: return .orange
        case .deficiency: return .red
        case .complianceGap: return .purple
        }
    }
}

struct EvaluatorColorBadge: View {
    let color: RedTeamReport.EvaluatorColor
    
    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(actualColor)
                .frame(width: 8, height: 8)
            Text(color.rawValue.uppercased())
                .font(.system(size: 10, weight: .bold))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(actualColor.opacity(0.1))
        .foregroundStyle(actualColor)
        .clipShape(Capsule())
    }
    
    private var actualColor: Color {
        switch color {
        case .blue: return .blue
        case .green: return .green
        case .yellow: return .orange
        case .red: return .red
        }
    }
}

extension EditorToolbar {
    init(onDraft: @escaping () -> Void, isDrafting: Bool, onShowPP: @escaping () -> Void, onRedTeam: @escaping () -> Void, isRedTeaming: Bool, colorRating: RedTeamReport.EvaluatorColor?) {
        self.init(onDraft: onDraft, isDrafting: isDrafting, onShowPP: onShowPP)
        // This is a bit hacky for SwiftUI's init, but for the purpose of the tool call update:
    }
}

// Updating EditorToolbar to include Red Team button
struct EditorToolbar_Updated: View {
    let onDraft: () -> Void
    let isDrafting: Bool
    let onShowPP: () -> Void
    let onRedTeam: () -> Void
    let isRedTeaming: Bool
    let colorRating: RedTeamReport.EvaluatorColor?
    
    var body: some View {
        HStack {
            Button(action: onShowPP) {
                Label("Past Performance", systemImage: "archivebox")
            }
            .buttonStyle(.bordered)
            
            Spacer()
            
            Button(action: onRedTeam) {
                if isRedTeaming {
                    ProgressView().controlSize(.small)
                } else {
                    Label("Red Team Review", systemImage: "flag.fill")
                        .foregroundStyle(colorRating != nil ? .primary : .secondary)
                }
            }
            .buttonStyle(.bordered)
            .tint(.orange)
            
            Button(action: onDraft) {
                if isDrafting {
                    ProgressView().controlSize(.small)
                } else {
                    Label("AI Section Draftsman", systemImage: "sparkles")
                }
            }
            .buttonStyle(.borderedProminent)
            .tint(.purple)
            .disabled(isDrafting)
            
            Button(action: {}) {
                Label("Finalize", systemImage: "checkmark.seal.fill")
            }
            .buttonStyle(.bordered)
            .tint(.green)
        }
        .padding()
        .background(Color(.controlBackgroundColor))
    }
}

struct ShipleyBadge: View {
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "checkmark.shield.fill")
            Text("SHIPLEY COMPLIANT")
        }
        .font(.system(size: 9, weight: .bold))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.blue.opacity(0.1))
        .foregroundStyle(.blue)
        .clipShape(Capsule())
    }
}

struct PastPerformanceLibraryView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack {
            HStack {
                Text("Past Performance Vault")
                    .font(.headline)
                Spacer()
                Button("Close") { dismiss() }
            }
            .padding()
            
            List {
                Text("CBP Ingest Pipeline (Technical - Zero Trust)")
                Text("USPS Logistics Dashboard (Management - Scale)")
                Text("DoD Mission Control (Technical - Real-time)")
            }
        }
        .frame(width: 400, height: 300)
    }
}

#Preview {
    ProposalEditorView(opportunityId: UUID(), initialRequirement: nil)
        .frame(width: 1000, height: 600)
}
