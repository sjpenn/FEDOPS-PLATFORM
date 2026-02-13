import SwiftUI

struct OpportunityRowView: View {
    let opportunity: Opportunity
    
    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            // MARK: Main Content Column
            VStack(alignment: .leading, spacing: 8) {
                // Header Row
                HStack(alignment: .top) {
                    Text(opportunity.title)
                        .font(Theme.Typography.headerFont(size: 18))
                        .foregroundStyle(Theme.Colors.SAM.sectionHeader) // Blue Link Style
                        .underline()
                        .lineLimit(2)
                    
                    Spacer()
                    
                    // Mobile/Compact layout might hide this, but list usually has room
                    
                    if let score = opportunity.matchScore {
                        MatchScoreBadge(score: score)
                    }
                }
                
                // Notice ID
                HStack(spacing: 4) {
                    Text("Notice ID:")
                        .font(.caption)
                        .bold()
                        .foregroundStyle(Theme.Colors.SAM.value)
                    Text(opportunity.id)
                        .font(.caption)
                        .foregroundStyle(Theme.Colors.SAM.value)
                }
                
                // AI Summary / Description
                if let summary = opportunity.aiSummary {
                    VStack(alignment: .leading, spacing: 4) {
                        Label("GovCon AI Summary", systemImage: "sparkles")
                            .font(.caption)
                            .bold()
                            .foregroundStyle(Theme.Colors.cta)
                        Text(summary)
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.Colors.text)
                            .lineLimit(3)
                    }
                    .padding(8)
                    .background(Theme.Colors.SAM.agencyBackground.opacity(0.5))
                    .cornerRadius(4)
                    .padding(.vertical, 4)
                } else {
                    Text(opportunity.description.prefix(200) + "...")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.Colors.SAM.value)
                        .lineLimit(3)
                }
                
                // Org Hierarchy Grid
                HStack(alignment: .top, spacing: 24) {
                    OrgBlock(label: "Department/Ind. Agency", value: opportunity.fullParentPathName?.components(separatedBy: ".").first ?? opportunity.agency)
                    OrgBlock(label: "Sub-tier", value: opportunity.subTier ?? "-")
                    OrgBlock(label: "Office", value: opportunity.office ?? "-")
                    OrgBlock(label: "NAICS Code", value: opportunity.naicsCode ?? "-")
                }
                .padding(.top, 8)
            }
            
            Spacer()
            
            // MARK: Right Sidebar (Dates)
            VStack(alignment: .leading, spacing: 12) {
                // Domain Badge
                Text("Contract Opportunities")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.Colors.SAM.value)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Theme.Colors.surface)
                    .overlay(Rectangle().stroke(Theme.Colors.SAM.border.opacity(0.3), lineWidth: 1))
                
                DateBlock(label: "Current Date Offers Due", value: opportunity.responseDate?.formatted(date: .long, time: .shortened) ?? "TBD")
                
                if let type = opportunity.type {
                   DateBlock(label: "Notice Type", value: type)
                }
                
                if let updated = opportunity.updatedDate {
                    DateBlock(label: "Updated Date", value: updated.formatted(date: .abbreviated, time: .omitted))
                }
                
                DateBlock(label: "Published Date", value: opportunity.postedDate.formatted(date: .abbreviated, time: .omitted))
            }
            .frame(width: 200)
        }
        .padding(16)
        .background(Theme.Colors.background)
        .overlay(Rectangle().frame(height: 1).foregroundColor(Theme.Colors.SAM.border), alignment: .bottom)
    }
}

struct OrgBlock: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.Colors.SAM.label)
                .lineLimit(2)
            Text(value.uppercased())
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(Theme.Colors.SAM.primaryBlue)
                .lineLimit(2)
        }
    }
}

struct DateBlock: View {
    let label: String
    let value: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.Colors.SAM.label)
            Text(value)
                .font(.system(size: 12, weight: .regular))
                .foregroundStyle(Theme.Colors.SAM.value)
        }
    }
}

struct MatchScoreBadge: View {
    let score: Double // 0.0 to 1.0
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "sparkles")
            Text("\(Int(score * 100))% Match")
        }
        .font(.system(size: 11, weight: .bold))
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(badgeColor.opacity(0.1))
        .foregroundStyle(badgeColor)
        .clipShape(Capsule())
        .overlay(Capsule().stroke(badgeColor.opacity(0.3), lineWidth: 1))
    }
    
    private var badgeColor: Color {
        if score >= 0.8 { return Color.yellow } // Gold
        if score >= 0.6 { return Color.blue }   // High
        if score >= 0.4 { return Color.orange } // Low/Medium
        return Color.secondary                  // Review
    }
}

