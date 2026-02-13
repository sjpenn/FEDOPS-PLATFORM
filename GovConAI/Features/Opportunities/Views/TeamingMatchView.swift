import SwiftUI

struct TeamingMatchView: View {
    let matches: [TeamingMatch]
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("AI TEAMING MATCHES")
                    .font(.system(size: 16, weight: .black, design: .monospaced))
                    .foregroundStyle(.blue)
                
                Spacer()
                
                Button(action: { dismiss() }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
            }
            .padding(.bottom, 8)
            
            if matches.isEmpty {
                ContentUnavailableView("No matches found", systemImage: "person.2.slash", description: Text("Ensure your employees have skills listed in their profiles."))
            } else {
                ScrollView {
                    VStack(spacing: 12) {
                        ForEach(matches) { match in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(match.employee.name)
                                        .font(.headline)
                                    
                                    Spacer()
                                    
                                    Text("\(Int(match.score * 100))% Match")
                                        .font(.caption)
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 4)
                                        .background(match.score > 0.8 ? Color.green.opacity(0.2) : Color.blue.opacity(0.2))
                                        .cornerRadius(8)
                                }
                                
                                Text(match.employee.role)
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                
                                Text(match.matchReason)
                                    .font(.system(size: 13))
                                    .padding(8)
                                    .background(Color.white.opacity(0.05))
                                    .cornerRadius(6)
                                    .italic()
                                
                                if !match.employee.skills.isEmpty {
                                    FlowLayout(items: match.employee.skills) { skill in
                                        Text(skill)
                                            .font(.system(size: 10, weight: .bold))
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.blue.opacity(0.1))
                                            .cornerRadius(4)
                                    }
                                }
                            }
                            .padding()
                            .background(Color.white.opacity(0.03))
                            .cornerRadius(10)
                            .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color.white.opacity(0.1), lineWidth: 1))
                        }
                    }
                }
            }
        }
        .padding()
        .background(Color(white: 0.1))
        .cornerRadius(16)
        .frame(width: 450, height: 600)
    }
}

// Simple FlowLayout for skills
struct FlowLayout<Content: View, Item: Hashable>: View {
    let items: [Item]
    let content: (Item) -> Content
    
    var body: some View {
        HStack(spacing: 4) {
            ForEach(items, id: \.self) { item in
                content(item)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
