import SwiftUI

struct ComplianceMatrixView: View {
    let opportunityId: UUID
    @State private var rows: [ComplianceRow] = []
    @State private var isLoading = true
    @State private var isShredding = false
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Compliance Matrix")
                        .font(.title2)
                        .bold()
                    Text("Row-by-row requirement tracking for Sections L & M.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                Button(action: runForceShred) {
                    if isShredding {
                        ProgressView().controlSize(.small)
                    } else {
                        Label("Re-Shred Solicitation", systemImage: "scissors")
                    }
                }
                .buttonStyle(.bordered)
                .disabled(isShredding)
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            
            if isLoading {
                ProgressView("Loading Matrix...")
                    .frame(maxHeight: .infinity)
            } else {
                Table(rows) {
                    TableColumn("ID", value: { $0.requirementNumber ?? "N/A" })
                        .width(60)
                    TableColumn("Section", value: \.section)
                        .width(100)
                    TableColumn("Requirement", value: \.requirementText)
                    TableColumn("Status") { row in
                        HStack(spacing: 8) {
                            StatusBadge(status: row.status)
                            if row.isAmended {
                                Text("⚡ Updated")
                                    .font(.system(size: 9, weight: .bold))
                                    .padding(.horizontal, 4)
                                    .padding(.vertical, 1)
                                    .background(Color.yellow.opacity(0.2))
                                    .foregroundStyle(.orange)
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                        }
                    }
                    .width(150)
                    TableColumn("Actions") { row in
                        HStack {
                            NavigationLink {
                                ProposalEditorView(opportunityId: opportunityId, initialRequirement: row)
                            } label: {
                                Image(systemName: "pencil.and.outline")
                                    .help("Draft Section")
                            }
                            .buttonStyle(.plain)
                            .foregroundStyle(.blue)
                        }
                    }
                    .width(60)
                }
            }
        }
        .onAppear {
            loadMatrix()
        }
    }
    
    private func loadMatrix() {
        Task {
            do {
                let fetched = try await ComplianceMatrixService.shared.fetchMatrix(for: opportunityId)
                await MainActor.run {
                    self.rows = fetched
                    self.isLoading = false
                }
            } catch {
                print("Failed to load matrix: \(error)")
                self.isLoading = false
            }
        }
    }
    
    private func runForceShred() {
        isShredding = true
        Task {
            // Mocking selection of a document for shredding
            try? await ComplianceMatrixService.shared.shredSolicitation(opportunityId: opportunityId, documentId: UUID())
            loadMatrix()
            await MainActor.run { isShredding = false }
        }
    }
}

struct StatusBadge: View {
    let status: ComplianceRow.ComplianceStatus
    
    var body: some View {
        Text(status.rawValue)
            .font(.system(size: 10, weight: .bold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(backgroundColor.opacity(0.1))
            .foregroundStyle(backgroundColor)
            .clipShape(Capsule())
    }
    
    private var backgroundColor: Color {
        switch status {
        case .pending: return .gray
        case .inProgress: return .orange
        case .drafted: return .blue
        case .reviewed: return .purple
        case .compliant: return .green
        }
    }
}

#Preview {
    ComplianceMatrixView(opportunityId: UUID())
        .frame(width: 800, height: 400)
}
