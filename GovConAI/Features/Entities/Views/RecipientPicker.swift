import SwiftUI

struct EntitySearchResultRow: View {
    let details: SAMEntityDetails
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                // Header: Name & Status
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(details.entityName ?? "Unknown Name")
                            .font(.headline)
                            .foregroundStyle(.primary)
                        
                        HStack(spacing: 8) {
                            if let uei = details.uei {
                                BadgeView(text: "UEI: \(uei)", color: .secondary)
                            }
                            if let cage = details.cageCode {
                                BadgeView(text: "CAGE: \(cage)", color: .secondary)
                            }
                            if let status = details.registrationStatus {
                                BadgeView(text: status, color: status.lowercased().contains("active") ? .green : .red)
                            }
                        }
                    }
                    
                    Spacer()
                    
                    if let exclusion = details.entityRegistration?.exclusionStatusFlag, exclusion == "Y" {
                        BadgeView(text: "EXCLUSION", color: .red)
                    }
                }
                
                // Detailed Info Grid
                Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 8) {
                    GridRow {
                        InfoLabel(title: "Location", value: "\(details.coreData?.physicalAddress?.city ?? "N/A"), \(details.coreData?.physicalAddress?.stateOrProvinceCode ?? "")")
                        InfoLabel(title: "Primary NAICS", value: details.primaryNaics ?? "N/A")
                    }
                    
                    GridRow {
                        InfoLabel(title: "Cong. District", value: details.coreData?.congressionalDistrict ?? "N/A")
                        InfoLabel(title: "Expiration", value: details.expirationDate ?? "N/A")
                    }
                    
                    if let website = details.coreData?.entityInformation?.entityURL {
                        GridRow {
                            InfoLabel(title: "Website", value: website)
                        }
                    }
                    
                    if let businessTypes = details.businessTypes {
                        GridRow {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Business Types")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                Text(businessTypes.prefix(3).compactMap { $0.businessTypeDescription }.joined(separator: ", "))
                                    .font(.caption)
                                    .lineLimit(1)
                            }
                        }
                    }
                }
                .padding(.top, 4)
            }
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct RecipientRow: View {
    let result: USASpendingRecipientSearchResult
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 4) {
                Text(result.name ?? "Unknown Name")
                    .font(.headline)
                
                HStack(spacing: 12) {
                    if let uei = result.uei {
                        Text("UEI: \(uei)")
                    }
                    if let cage = result.cageCode {
                        Text("CAGE: \(cage)")
                    }
                }
                .font(.caption)
                .foregroundStyle(.secondary)
                
                if let state = result.stateCode {
                    Text("Location: \(state)")
                        .font(.caption2)
                        .foregroundStyle(.tertiary)
                }
            }
            .padding(.vertical, 4)
        }
        .buttonStyle(.plain)
    }
}

struct RecipientDisambiguationView: View {
    @Environment(\.dismiss) var dismiss
    let entityName: String
    let matches: [USASpendingRecipientSearchResult]
    let onSelect: (USASpendingRecipientSearchResult) -> Void
    
    var body: some View {
        NavigationStack {
            List(matches) { match in
                RecipientRow(result: match) {
                    onSelect(match)
                    dismiss()
                }
            }
            .navigationTitle("Select Correct Entity")
            .subtitle("Multiple matches found for \"\(entityName)\"")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .frame(minWidth: 400, minHeight: 300)
    }
}

extension View {
    func subtitle(_ text: String) -> some View {
        VStack(alignment: .leading) {
            self
            Text(text)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .padding(.horizontal)
        }
    }
}
