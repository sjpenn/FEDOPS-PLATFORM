import SwiftUI

struct EntityOrgTab: View {
    let entity: Entity
    let samDetails: SAMEntityDetails? // We can pass this if we have it, or fetch it
    @Binding var selectedEntityId: String?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Relationship Graph (Existing view)
                VStack(alignment: .leading, spacing: 12) {
                    Text("Relationship Graph")
                        .font(.headline)
                    
                    EntityRelationshipGraph(entity: entity) { targetId in
                        selectedEntityId = targetId
                    }
                    .frame(height: 350)
                    .background(Color.gray.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                // Parent Entity Information
                if let hierarchy = samDetails?.coreData?.entityHierarchyInformation {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Corporate Hierarchy")
                            .font(.headline)
                        
                        if let immediate = hierarchy.immediateParentEntity {
                            HierarchyRow(title: "Immediate Parent", name: immediate.legalBusinessName ?? "Unknown", uei: immediate.ueiSAM)
                        }
                        
                        if let ultimate = hierarchy.ultimateParentEntity {
                            HierarchyRow(title: "Ultimate Parent", name: ultimate.legalBusinessName ?? "Unknown", uei: ultimate.ueiSAM)
                        }
                    }
                }
                
                // Points of Contact
                if let pocs = samDetails?.pointsOfContact {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Points of Contact")
                            .font(.headline)
                        
                        if let gov = pocs.governmentBusinessPOC {
                            POCView(title: "Gov. Business POC", poc: gov)
                        }
                        
                        if let eb = pocs.electronicBusinessPOC {
                            POCView(title: "Electronic Business POC", poc: eb)
                        }
                    }
                }
            }
            .padding()
        }
    }
}

struct HierarchyRow: View {
    let title: String
    let name: String
    let uei: String?
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(name)
                    .font(.body.weight(.medium))
                if let uei = uei {
                    Text("UEI: \(uei)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(Color.secondary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}

struct POCView: View {
    let title: String
    let poc: SAMPOC
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.bold())
                .foregroundStyle(.blue)
            
            VStack(alignment: .leading, spacing: 4) {
                Text("\(poc.firstName ?? "") \(poc.lastName ?? "")")
                    .font(.body)
                if let email = poc.email {
                    Link(email, destination: URL(string: "mailto:\(email)")!)
                        .font(.caption)
                        .foregroundStyle(.blue)
                }
                if let phone = poc.usPhone {
                    Text(phone)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.secondary.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }
}
