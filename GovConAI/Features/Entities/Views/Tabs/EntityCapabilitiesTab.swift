import SwiftUI

struct EntityCapabilitiesTab: View {
    let entity: Entity
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Core Competencies
                VStack(alignment: .leading, spacing: 8) {
                    Text("Core Competencies")
                        .font(.headline)
                    
                    Text(entity.capabilities.isEmpty ? "No capabilities listed." : entity.capabilities)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Theme.Colors.surface)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                }
                
                // NAICS Codes
                VStack(alignment: .leading, spacing: 8) {
                    Text("NAICS Codes")
                        .font(.headline)
                    
                    if let naics = entity.primaryNAICS {
                        FlowLayout(spacing: 8) {
                            BadgeView(text: "Primary: \(naics)", color: .blue)
                            // Parse other codes if stored in entity
                        }
                    } else {
                        Text("No NAICS codes found.")
                            .foregroundStyle(.secondary)
                    }
                }
                
                // PSC Codes
                if let psc = entity.pscCodes {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("PSC Codes")
                            .font(.headline)
                        Text(psc)
                            .font(.body)
                    }
                }
            }
            .padding()
        }
    }
}

// Helper for badges if not visible scope
struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        if rows.isEmpty { return .zero }
        let height = rows.last!.maxY
        return CGSize(width: proposal.width ?? 0, height: height)
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let rows = computeRows(proposal: proposal, subviews: subviews)
        for row in rows {
            for element in row.elements {
                element.subview.place(at: CGPoint(x: bounds.minX + element.x, y: bounds.minY + element.y), proposal: .unspecified)
            }
        }
    }
    
    struct Row {
        var elements: [Element] = []
        var maxY: CGFloat = 0
    }
    
    struct Element {
        var subview: LayoutSubview
        var x: CGFloat
        var y: CGFloat
    }
    
    func computeRows(proposal: ProposedViewSize, subviews: Subviews) -> [Row] {
        var rows: [Row] = []
        var currentRow = Row()
        var x: CGFloat = 0
        var y: CGFloat = 0
        let maxWidth = proposal.width ?? .infinity
        
        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            if x + size.width > maxWidth && !currentRow.elements.isEmpty {
                y += size.height + spacing
                x = 0
                rows.append(currentRow)
                currentRow = Row()
            }
            
            currentRow.elements.append(Element(subview: subview, x: x, y: y))
            currentRow.maxY = max(currentRow.maxY, y + size.height)
            x += size.width + spacing
        }
        if !currentRow.elements.isEmpty {
            rows.append(currentRow)
        }
        return rows
    }
}
