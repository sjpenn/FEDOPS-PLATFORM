import SwiftUI

struct EntityImportView: View {
    @Environment(\.dismiss) var dismiss
    @State private var searchText = ""
    @State private var selectedState = ""
    @State private var results: [SAMEntityDetails] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    
    // Selection state for auto-fetch
    @State private var selectedResultID: String?
    @State private var selectedResult: SAMEntityDetails?
    @State private var awards: [MarketResearchItem] = []
    @State private var subAwards: [MarketResearchItem] = []
    @State private var isLoadingFinancials = false
    @State private var showingJSON = false
    
    let states = ["", "AL", "AK", "AZ", "AR", "CA", "CO", "CT", "DE", "FL", "GA", "HI", "ID", "IL", "IN", "IA", "KS", "KY", "LA", "ME", "MD", "MA", "MI", "MN", "MS", "MO", "MT", "NE", "NV", "NH", "NJ", "NM", "NY", "NC", "ND", "OH", "OK", "OR", "PA", "RI", "SC", "SD", "TN", "TX", "UT", "VT", "VA", "WA", "WV", "WI", "WY"]
    
    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search Bar
                HStack {
                    TextField("Company Name...", text: $searchText)
                        .textFieldStyle(.roundedBorder)
                        .onSubmit { performSearch() }
                    
                    Picker("State", selection: $selectedState) {
                        ForEach(states, id: \.self) { state in
                            Text(state.isEmpty ? "All States" : state).tag(state)
                        }
                    }
                    .pickerStyle(.menu)
                    .frame(width: 120)
                    
                    Button("Search") {
                        performSearch()
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(searchText.count < 3 || isSearching)
                }
                .padding()
                
                Divider()
                
                HSplitView {
                    // Results List
                    VStack {
                        if isSearching {
                            ProgressView("Searching SAM.gov...")
                                .padding()
                            Spacer()
                        } else if let error = errorMessage {
                            ContentUnavailableView("Search Failed", systemImage: "exclamationmark.triangle", description: Text(error))
                        } else if results.isEmpty && !searchText.isEmpty {
                            ContentUnavailableView("No Results", systemImage: "magnifyingglass", description: Text("Try a different name or state filter."))
                            Spacer()
                        } else {
                            List(results, id: \.id, selection: $selectedResultID) { detail in
                                EntitySearchResultRow(details: detail) {
                                    selectResult(detail)
                                }
                                .listRowBackground(selectedResult?.id == detail.id ? Color.accentColor.opacity(0.1) : nil)
                            }
                            .onChange(of: selectedResultID) { _, newValue in
                                if let id = newValue {
                                    if let match = results.first(where: { $0.id == id }) {
                                        selectResult(match)
                                    }
                                } else {
                                    selectedResult = nil
                                }
                            }
                        }
                    }
                    .frame(minWidth: 350)
                    
                    // Detail Preview Panel
                    VStack {
                        if let selected = selectedResult {
                            SearchResultDetailsView(
                                details: selected,
                                awards: awards,
                                subAwards: subAwards,
                                isLoadingFinancials: isLoadingFinancials,
                                showingJSON: $showingJSON,
                                onImport: { importEntity(selected) }
                            )
                        } else {
                            ContentUnavailableView("Select a Result", systemImage: "arrow.left.circle", description: Text("Click a company to view deep discovery details."))
                        }
                    }
                    .frame(minWidth: 400)
                }
            }
            .navigationTitle("Import Entity")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
        }
        .frame(minWidth: 800, minHeight: 600)
    }
    
    private func performSearch() {
        isSearching = true
        errorMessage = nil
        selectedResult = nil
        selectedResultID = nil
        
        Task {
            do {
                let samClient = SAMClient(apiKey: SettingsManager.shared.samApiKey)
                self.results = try await samClient.searchEntities(query: searchText)
            } catch {
                errorMessage = error.localizedDescription
            }
            isSearching = false
        }
    }
    
    private func selectResult(_ detail: SAMEntityDetails) {
        selectedResult = detail
        selectedResultID = detail.id
        loadFinancials(for: detail)
    }
    
    private func loadFinancials(for detail: SAMEntityDetails) {
        guard let uei = detail.uei else { return }
        isLoadingFinancials = true
        awards = []
        subAwards = []
        
        Task {
            let client = USASpendingClient()
            do {
                awards = try await client.fetchAwardsByUEI(uei)
                subAwards = try await client.fetchSubAwardsByUEI(uei)
            } catch {
                print("Failed to fetch financials for search preview: \(error)")
            }
            isLoadingFinancials = false
        }
    }
    
    private func importEntity(_ detail: SAMEntityDetails) {
        var expirationDate: Date? = nil
        if let expStr = detail.expirationDate {
            let formatter = ISO8601DateFormatter()
            expirationDate = formatter.date(from: expStr)
        }
        
        let newEntity = Entity(
            name: detail.entityName ?? "Imported Entity",
            type: .partner,
            ueid: detail.uei,
            cageCode: detail.cageCode,
            primaryNAICS: detail.primaryNaics,
            capabilities: "Focuses on \(detail.primaryNaics ?? "various industries").",
            website: detail.coreData?.entityInformation?.entityURL,
            isPrimary: false,
            registrationStatus: detail.registrationStatus,
            expirationDate: expirationDate,
            businessTypes: detail.businessTypes?.compactMap { $0.businessTypeDescription }.joined(separator: ", "),
            congressionalDistrict: detail.coreData?.congressionalDistrict,
            debtSubjectToOffset: detail.coreData?.financialInformation?.debtSubjectToOffset
        )
        
        Task {
            await EntityManager.shared.upsertEntity(newEntity)
            dismiss()
        }
    }
}

struct SearchResultDetailsView: View {
    let details: SAMEntityDetails
    let awards: [MarketResearchItem]
    let subAwards: [MarketResearchItem]
    let isLoadingFinancials: Bool
    @Binding var showingJSON: Bool
    let onImport: () -> Void
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(details.entityName ?? "Unknown")
                            .font(.title2.bold())
                        Text("UEI: \(details.uei ?? "N/A")")
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("Import to Workspace", action: onImport)
                        .buttonStyle(.borderedProminent)
                }
                
                Divider()
                
                // Financials Summary
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Recent Financials", systemImage: "chart.bar.fill")
                            .font(.headline)
                        Spacer()
                        if isLoadingFinancials {
                            ProgressView().controlSize(.small)
                        }
                    }
                    
                    if awards.isEmpty && subAwards.isEmpty && !isLoadingFinancials {
                        Text("No USASpending records found for this UEI.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        VStack(alignment: .leading, spacing: 8) {
                            if !awards.isEmpty {
                                Text("\(awards.count) Prime Awards").font(.caption.bold())
                                Text("Totaling \(awards.map(\.amount).reduce(0, +).formatted(.currency(code: "USD"))) over \(Set(awards.map { Calendar.current.component(.year, from: $0.date) }).count) years")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            
                            if !subAwards.isEmpty {
                                Text("\(subAwards.count) Sub-Awards").font(.caption.bold())
                                    .padding(.top, 4)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.blue.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                }
                
                // Compliance Section
                VStack(alignment: .leading, spacing: 12) {
                    Label("Compliance & Registration", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        ComplianceRow(title: "Status", value: details.registrationStatus ?? "Unknown", color: details.registrationStatus?.lowercased().contains("active") == true ? .green : .red)
                        ComplianceRow(title: "Exclusions", value: details.entityRegistration?.exclusionStatusFlag == "Y" ? "EXCLUSIONS FOUND" : "None Found", color: details.entityRegistration?.exclusionStatusFlag == "Y" ? .red : .green)
                        ComplianceRow(title: "Debt to Offset", value: details.coreData?.financialInformation?.debtSubjectToOffset ?? "N/A")
                        ComplianceRow(title: "Grants Cert", value: details.repsAndCerts?.certifications?.grantsCertificationStatus ?? "Unknown")
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                // Tech/Capabilities
                VStack(alignment: .leading, spacing: 12) {
                    Label("Industry & Classifications", systemImage: "tag.fill")
                        .font(.headline)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        InfoLabel(title: "Primary NAICS", value: details.primaryNaics ?? "Not Listed")
                        if let naics = details.assertions?.goodsAndServices?.naicsList {
                            Text("Other NAICS: \(naics.prefix(5).compactMap { $0.naicsCode }.joined(separator: ", "))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                }
                
                Divider()
                
                // JSON Debug Toggle
                Button {
                    showingJSON.toggle()
                } label: {
                    Label(showingJSON ? "Hide Raw Data" : "Show Full JSON Record", systemImage: "curlybraces")
                        .font(.caption.bold())
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
                
                if showingJSON {
                    JSONPreviewView(data: details)
                        .padding(.top)
                }
            }
            .padding()
        }
    }
}

struct ComplianceRow: View {
    let title: String
    let value: String
    var color: Color = .primary
    
    var body: some View {
        HStack {
            Text(title).font(.caption).foregroundStyle(.secondary)
            Spacer()
            Text(value).font(.caption.bold()).foregroundStyle(color)
        }
    }
}

