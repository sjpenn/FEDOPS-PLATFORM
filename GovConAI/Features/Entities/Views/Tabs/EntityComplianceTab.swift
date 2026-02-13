import SwiftUI

struct EntityComplianceTab: View {
    let entity: Entity
    let samDetails: SAMEntityDetails?
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Registration Info
                VStack(alignment: .leading, spacing: 16) {
                    Text("Registration & Integrity")
                        .font(.headline)
                    
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                        GridRow {
                            InfoLabel(title: "Status", value: entity.registrationStatus ?? "Unknown")
                            InfoLabel(title: "Debt to Offset", value: samDetails?.coreData?.financialInformation?.debtSubjectToOffset ?? "N/A")
                        }
                        
                        GridRow {
                            InfoLabel(title: "Exclusion Status", value: samDetails?.entityRegistration?.exclusionStatusFlag ?? "None")
                            InfoLabel(title: "Congressional Dist.", value: samDetails?.coreData?.congressionalDistrict ?? "N/A")
                        }
                        
                        Divider()
                        
                        GridRow {
                            InfoLabel(title: "Structure", value: samDetails?.coreData?.generalInformation?.entityStructureDescription ?? "Unknown")
                            InfoLabel(title: "Type", value: samDetails?.coreData?.generalInformation?.entityTypeDesc ?? "Unknown")
                        }
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                // Integrity & Responsibility
                VStack(alignment: .leading, spacing: 16) {
                    Text("Integrity & Proceedings")
                        .font(.headline)
                    
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                        GridRow {
                            InfoLabel(title: "Responsibility Records", value: "\(samDetails?.integrityInformation?.responsibilityInformationCount ?? 0)")
                            InfoLabel(title: "Proceedings Records", value: "\(samDetails?.integrityInformation?.proceedingsData?.proceedingsRecordCount ?? 0)")
                        }
                        
                        if let q1 = samDetails?.integrityInformation?.proceedingsData?.proceedingsQuestion1 {
                            GridRow {
                                InfoLabel(title: "Proceedings Q1", value: q1)
                            }
                        }
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                // Disaster Relief
                if let disaster = samDetails?.assertions?.disasterReliefData {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Disaster Relief Data")
                            .font(.headline)
                        
                        Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                            GridRow {
                                InfoLabel(title: "Disaster Registry", value: disaster.disasterRegistryFlag ?? "N/A")
                                InfoLabel(title: "Bonding Flag", value: disaster.bondingFlag ?? "N/A")
                            }
                        }
                        .padding()
                        .background(Color.secondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                
                // Assertions
                VStack(alignment: .leading, spacing: 16) {
                    Text("Assertions & Industry Codes")
                        .font(.headline)
                    
                    if let naics = samDetails?.assertions?.goodsAndServices?.naicsList {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("NAICS Codes").font(.subheadline.bold())
                            TagWrapLayout(spacing: 8) {
                                ForEach(naics, id: \.naicsCode) { item in
                                    BadgeView(text: "\(item.naicsCode ?? ""): \(item.naicsDescription ?? "")", color: .green)
                                }
                            }
                        }
                    }
                }
                
                // Reps and Certs
                if let certStatus = samDetails?.repsAndCerts?.certifications?.grantsCertificationStatus {
                    VStack(alignment: .leading, spacing: 16) {
                        Text("Representations & Certifications")
                            .font(.headline)
                        
                        HStack {
                            Image(systemName: certStatus.lowercased() == "true" ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                                .foregroundStyle(certStatus.lowercased() == "true" ? .green : .orange)
                            Text("Grants Certification Status: \(certStatus)")
                                .font(.body)
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
            .padding()
        }
    }
}

// Simple tag wrap layout using SwiftUI's Layout protocol (avoids Sendable/data race warnings)
struct TagWrapLayout: Layout {
    var spacing: CGFloat = 8

    init(spacing: CGFloat = 8) {
        self.spacing = spacing
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var lines: [[CGSize]] = []
        var currentLine: [CGSize] = []
        var currentLineWidth: CGFloat = 0
        var maxLineWidth: CGFloat = 0

        for subview in subviews {
            let size = subview.sizeThatFits(.unspecified)
            let itemWidth = size.width

            if currentLine.isEmpty || currentLineWidth + itemWidth + spacing <= maxWidth {
                currentLine.append(size)
                currentLineWidth += (currentLine.count == 1 ? itemWidth : itemWidth + spacing)
            } else {
                lines.append(currentLine)
                maxLineWidth = max(maxLineWidth, currentLineWidth)
                currentLine = [size]
                currentLineWidth = itemWidth
            }
        }
        if !currentLine.isEmpty {
            lines.append(currentLine)
            maxLineWidth = max(maxLineWidth, currentLineWidth)
        }

        let totalHeight: CGFloat = lines.reduce(CGFloat(0)) { partial, line in
            let lineHeight: CGFloat = line.map(\.height).max() ?? 0
            return partial + (partial == 0 ? lineHeight : lineHeight + spacing)
        }

        let finalWidth: CGFloat = maxLineWidth
        return CGSize(width: finalWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let maxWidth = bounds.width
        var y = bounds.minY
        var lineHeights: [CGFloat] = []
        var currentLineSubviews: [Int] = []
        var currentLineWidth: CGFloat = 0

        func flushLine() {
            guard !currentLineSubviews.isEmpty else { return }
            let lineHeight = lineHeights.last ?? 0
            var cursorX = bounds.minX
            for idx in currentLineSubviews {
                let size = subviews[idx].sizeThatFits(.unspecified)
                subviews[idx].place(at: CGPoint(x: cursorX, y: y), proposal: ProposedViewSize(size))
                cursorX += size.width + spacing
            }
            y += lineHeight + spacing
            currentLineSubviews.removeAll()
            lineHeights.removeAll()
            currentLineWidth = 0
        }

        for (index, subview) in subviews.enumerated() {
            let size = subview.sizeThatFits(.unspecified)
            if currentLineSubviews.isEmpty || currentLineWidth + size.width + spacing <= maxWidth {
                currentLineSubviews.append(index)
                currentLineWidth += (currentLineSubviews.count == 1 ? size.width : size.width + spacing)
                if let maxH = lineHeights.last {
                    lineHeights[lineHeights.count - 1] = max(maxH, size.height)
                } else {
                    lineHeights.append(size.height)
                }
            } else {
                flushLine()
                currentLineSubviews.append(index)
                currentLineWidth = size.width
                lineHeights.append(size.height)
            }
        }
        flushLine()
    }
}

