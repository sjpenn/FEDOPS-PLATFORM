import SwiftUI

struct IntelligenceDepthView: View {
    let contracts: [Contract]
    let artifacts: [Artifact]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("INTELLIGENCE DEPTH")
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.blue)
            
            VStack(spacing: 8) {
                if contracts.isEmpty {
                    Text("NO CONTRACT DATA FOUND")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .padding()
                } else {
                    ForEach(contracts) { contract in
                        let related = artifacts.filter { $0.relatedContractId == contract.id || $0.relatedContractId == contract.awardID }
                        ContractAccordionRow(contract: contract, relatedArtifacts: related)
                    }
                }
            }
        }
    }
}

struct ContractAccordionRow: View {
    let contract: Contract
    let relatedArtifacts: [Artifact]
    @State private var isExpanded = false
    
    var body: some View {
        VStack(spacing: 0) {
            Button(action: { withAnimation(.spring(duration: 0.3)) { isExpanded.toggle() } }) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(contract.awardID)
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(.blue)
                        Text(contract.title ?? "UNTITLED CONTRACT")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                    }
                    
                    Spacer()
                    
                    Text(contract.obligationAmount ?? 0, format: .currency(code: "USD"))
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundStyle(.secondary)
                    
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .bold))
                        .rotationEffect(.degrees(isExpanded ? 180 : 0))
                        .foregroundStyle(.blue)
                }
                .padding()
                .background(Color.white.opacity(0.03))
            }
            .buttonStyle(.plain)
            
            if isExpanded {
                ContractDetailExpandedView(contract: contract, relatedArtifacts: relatedArtifacts)
                    .transition(.asymmetric(insertion: .move(edge: .top).combined(with: .opacity), removal: .opacity))
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.white.opacity(0.1), lineWidth: 1))
    }
}

struct ContractDetailExpandedView: View {
    let contract: Contract
    let relatedArtifacts: [Artifact]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if let desc = contract.description {
                Text(desc)
                    .font(.system(size: 11, design: .monospaced))
                    .foregroundStyle(.white.opacity(0.7))
            }
            
            HStack(spacing: 12) {
                InfoCapsule(label: "NAICS", value: contract.naicsCode ?? "N/A")
                InfoCapsule(label: "AGENCY", value: contract.agency)
            }
            
            if !relatedArtifacts.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("RETRIEVED DOCUMENTS (SOW/PWS)")
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(.orange)
                    
                    ForEach(relatedArtifacts) { artifact in
                        HStack {
                            Image(systemName: "doc.text")
                            Text(artifact.title)
                            Spacer()
                            Image(systemName: "arrow.down.circle")
                        }
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.9))
                        .padding(8)
                        .background(Color.orange.opacity(0.1))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                }
            }
        }
        .padding()
        .background(Color.black.opacity(0.3))
    }
}

struct InfoCapsule: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 7, weight: .bold, design: .monospaced))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 9, weight: .bold, design: .monospaced))
                .foregroundStyle(.white)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 4))
    }
}
