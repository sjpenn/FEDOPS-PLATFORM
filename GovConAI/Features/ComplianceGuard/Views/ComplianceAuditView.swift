import SwiftUI

struct ComplianceAuditView: View {
    @State private var viewModel = ComplianceViewModel()
    @State private var showingAddAudit = false
    
    // Form state
    @State private var newName = ""
    @State private var newType = "Security"
    @State private var newDate = Date()
    
    var body: some View {
        NavigationSplitView {
            List {
                ForEach(viewModel.audits) { (audit: ComplianceAudit) in
                    VStack(alignment: .leading) {
                        Text(audit.name)
                            .font(.headline)
                        Text("\(audit.type.rawValue) • \(audit.scheduledDate.formatted(date: .abbreviated, time: .omitted))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text(audit.status.rawValue.capitalized)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(audit.status == .scheduled ? Color.blue.opacity(0.1) : Color.green.opacity(0.1))
                            .foregroundStyle(audit.status == .scheduled ? .blue : .green)
                            .clipShape(Capsule())
                    }
                    .contentShape(Rectangle()) // Ensure tap works on whole row
                    .onTapGesture {
                        Task { await viewModel.selectAudit(audit) }
                    }
                }
            }
            .navigationTitle("Compliance Audits")
            .toolbar {
                Button(action: { showingAddAudit = true }) {
                    Label("Schedule Audit", systemImage: "calendar.badge.plus")
                }
            }
        } detail: {
            if let audit = viewModel.selectedAudit {
                VStack(alignment: .leading, spacing: 20) {
                    Text(audit.name)
                        .font(.largeTitle).bold()
                    
                    Text("Findings")
                        .font(.title2)
                    
                    if viewModel.findings.isEmpty {
                        ContentUnavailableView("No Findings", systemImage: "checkmark.shield", description: Text("This audit has no recorded findings."))
                    } else {
                        List(viewModel.findings, id: \.id) { finding in
                            HStack {
                                Image(systemName: "exclamationmark.triangle.fill")
                                    .foregroundStyle(.orange)
                                VStack(alignment: .leading) {
                                    Text(finding.description)
                                        .font(.headline)
                                    Text("Severity: \(finding.severity)")
                                        .font(.caption)
                                }
                            }
                        }
                    }
                }
                .padding()
            } else {
                ContentUnavailableView("Select an Audit", systemImage: "shield.check")
            }
        }
        .task {
            await viewModel.fetchAudits()
        }
        .sheet(isPresented: $showingAddAudit) {
            NavigationStack {
                Form {
                    TextField("Audit Name", text: $newName)
                    Picker("Type", selection: $newType) {
                        Text("Security").tag("Security")
                        Text("Financial").tag("Financial")
                        Text("Process").tag("Process")
                        Text("Environmental").tag("Environmental")
                    }
                    DatePicker("Scheduled Date", selection: $newDate, displayedComponents: .date)
                }
                .navigationTitle("Schedule Audit")
                .toolbar {
                    Button("Schedule") {
                        Task {
                            await viewModel.addAudit(name: newName, type: newType, date: newDate)
                            showingAddAudit = false
                        }
                    }
                }
            }
            .presentationDetents([.medium])
        }
    }
}
