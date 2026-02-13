import SwiftUI

struct ReportGalleryView: View {
    @State private var recentExports: [ReportExport] = []
    
    struct ReportExport: Identifiable {
        let id = UUID()
        let title: String
        let date: Date
        let fileURL: URL
        let type: String // PDF or Docx
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Report Gallery")
                        .font(.largeTitle)
                        .bold()
                    Text("Professional artifacts generated across your GovCon pipeline.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Image(systemName: "doc.on.doc.fill")
                    .font(.system(size: 40))
                    .foregroundStyle(.orange.opacity(0.8))
            }
            .padding(24)
            .background(Color(.controlBackgroundColor))
            
            if recentExports.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "doc.text.magnifyingglass")
                        .font(.system(size: 60))
                        .foregroundStyle(.secondary.opacity(0.5))
                    Text("No reports generated yet.")
                        .font(.headline)
                        .foregroundStyle(.secondary)
                    Text("Generate strategic briefs from Opportunity or Project views to see them here.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                .frame(maxHeight: .infinity)
            } else {
                ScrollView {
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 250))], spacing: 20) {
                        ForEach(recentExports) { report in
                            ReportCard(report: report)
                        }
                    }
                    .padding(24)
                }
            }
        }
        .background(Color(.windowBackgroundColor))
        .onAppear {
            loadRecentExports()
        }
    }
    
    private func loadRecentExports() {
        // In a real app, this would query a dedicated 'generated_reports' table.
        // For Phase 11 demo, we scan the temporary directory for GovConAI prefixes
        let tempDir = FileManager.default.temporaryDirectory
        do {
            let files = try FileManager.default.contentsOfDirectory(at: tempDir, includingPropertiesForKeys: [.creationDateKey])
            let govConFiles = files.filter { $0.lastPathComponent.contains("GovConAI") }
                .sorted { (try? $0.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()) > (try? $1.resourceValues(forKeys: [.creationDateKey]).creationDate ?? Date()) }
            
            self.recentExports = govConFiles.map { url in
                ReportExport(
                    title: url.lastPathComponent.replacingOccurrences(of: "GovConAI_", with: "").replacingOccurrences(of: ".pdf", with: "").replacingOccurrences(of: ".docx", with: ""),
                    date: (try? url.resourceValues(forKeys: [.creationDateKey]).creationDate) ?? Date(),
                    fileURL: url,
                    type: url.pathExtension.uppercased()
                )
            }
        } catch {
            print("Failed to load gallery: \(error)")
        }
    }
}

struct ReportCard: View {
    let report: ReportGalleryView.ReportExport
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: report.type == "PDF" ? "doc.richtext.fill" : "doc.word.fill")
                    .font(.title)
                    .foregroundStyle(report.type == "PDF" ? .red : .blue)
                
                Spacer()
                
                Text(report.type)
                    .font(.system(size: 10, weight: .bold))
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.gray.opacity(0.1))
                    .clipShape(Capsule())
            }
            
            Text(report.title)
                .font(.headline)
                .lineLimit(2)
            
            Text(report.date.formatted(date: .abbreviated, time: .shortened))
                .font(.caption2)
                .foregroundStyle(.secondary)
            
            HStack {
                Button(action: { NSWorkspace.shared.open(report.fileURL) }) {
                    Label("View", systemImage: "eye")
                        .font(.caption)
                }
                .buttonStyle(.bordered)
                
                Spacer()
                
                Button(action: {
                    let picker = NSSharingServicePicker(items: [report.fileURL])
                    if let window = NSApp.keyWindow, let view = window.contentView {
                        picker.show(relativeTo: .zero, of: view, preferredEdge: .minY)
                    }
                }) {
                    Image(systemName: "square.and.arrow.up")
                        .padding(6)
                }
                .buttonStyle(.plain)
                .foregroundStyle(.blue)
            }
        }
        .padding()
        .background(Color(.controlBackgroundColor))
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.gray.opacity(0.1), lineWidth: 1))
    }
}

#Preview {
    ReportGalleryView()
        .frame(width: 800, height: 600)
}
