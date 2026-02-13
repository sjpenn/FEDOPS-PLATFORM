import GRDB
import SwiftUI

struct EntityOverviewTab: View {
    let entity: Entity
    
    @State private var baseline: EntityBaseline?
    @State private var preferredNAICS: [EntityPreferredNAICS] = []
    @State private var isBuilding = false
    @State private var buildError: String?
    private let db = DatabaseManager.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Status & Key Identifiers
                VStack(alignment: .leading, spacing: 16) {
                    HStack(spacing: 12) {
                        StatusCard(
                            title: "Registration",
                            value: entity.registrationStatus ?? "Unknown",
                            color: (entity.registrationStatus?.lowercased().contains("active") ?? false) ? .green : .red,
                            icon: "checkmark.seal.fill"
                        )
                        
                        StatusCard(
                            title: "UEI",
                            value: entity.ueid ?? "Missing",
                            color: .blue,
                            icon: "number.square.fill"
                        )
                        
                        StatusCard(
                            title: "CAGE",
                            value: entity.cageCode ?? "Missing",
                            color: .purple,
                            icon: "building.fill"
                        )
                    }
                }
                
                // Digital Twin Baseline
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "sparkles")
                            .foregroundStyle(.purple)
                        Text("Digital Twin Baseline")
                            .font(.headline)
                        Spacer()
                        if isBuilding {
                            ProgressView()
                                .controlSize(.small)
                        } else {
                            Button {
                                buildProfile()
                            } label: {
                                Image(systemName: "arrow.clockwise")
                                    .font(.caption)
                            }
                            .buttonStyle(.borderless)
                            .help("Re-build profile from SAM, Web, and Docs")
                            .disabled(isBuilding) // Added .disabled(isBuilding) here
                        }
                    }
                    
                    if let error = buildError {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                            .padding(.horizontal)
                    }
                    
                    if let baseline = baseline {
                        VStack(alignment: .leading, spacing: 16) {
                            // Summary
                            if let summary = baseline.generatedSummary {
                                Text(summary)
                                    .font(.body)
                                    .lineSpacing(4)
                            }
                            
                            Divider()
                            
                            // Differentiators
                            if let diffs = baseline.differentiators, !diffs.isEmpty {
                                Text("Differentiators")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.secondary)
                                Text(diffs)
                                    .font(.body)
                            }
                            
                            // Capabilities
                            if let caps = baseline.coreCapabilities, !caps.isEmpty {
                                Text("Core Capabilities")
                                    .font(.subheadline.bold())
                                    .foregroundStyle(.secondary)
                                Text(caps)
                                    .font(.body)
                            }
                            
                            // Metadata
                            HStack {
                                Text("Last Updated:")
                                Text(baseline.lastUpdated.formatted(date: .abbreviated, time: .shortened))
                                Spacer()
                                if let web = baseline.scrapedContent, !web.isEmpty {
                                    Label("Website Scraped", systemImage: "globe")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .padding(.top, 8)
                        }
                        .padding()
                        .background(Color.purple.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.purple.opacity(0.1), lineWidth: 1)
                        )
                    } else {
                        // Empty State
                        Button {
                            buildProfile()
                        } label: {
                            HStack {
                                if isBuilding {
                                    ProgressView()
                                        .controlSize(.small)
                                        .padding(.trailing, 8)
                                    Text("Aggregating & Analyzing...")
                                } else {
                                    Text("Build Digital Twin Profile")
                                    Image(systemName: "wand.and.stars")
                                }
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.purple.opacity(0.1))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                        }
                        .buttonStyle(.plain)
                        .disabled(isBuilding)
                    }
                }
                
                // NAICS Management
                VStack(alignment: .leading, spacing: 16) {
                    HStack {
                        Text("NAICS Management")
                            .font(.headline)
                        Spacer()
                        Text("\(preferredNAICS.filter { $0.isPreferred }.count) Preferred")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    
                    if preferredNAICS.isEmpty {
                        Text("No NAICS codes found. Build profile to sync from SAM.gov.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(Color.secondary.opacity(0.05))
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    } else {
                        VStack(spacing: 0) {
                            ForEach(preferredNAICS) { naics in
                                HStack {
                                    VStack(alignment: .leading) {
                                        Text(naics.naicsCode)
                                            .font(.system(.body, design: .monospaced))
                                            .bold()
                                    }
                                    
                                    Spacer()
                                    
                                    Toggle("", isOn: Binding(
                                        get: { naics.isPreferred },
                                        set: { newValue in
                                            toggleNAICSPreference(naics, isPreferred: newValue)
                                        }
                                    ))
                                    .toggleStyle(.switch)
                                    .labelsHidden()
                                    .controlSize(.small)
                                }
                                .padding(.vertical, 8)
                                .padding(.horizontal)
                                
                                if naics.id != preferredNAICS.last?.id {
                                    Divider()
                                        .padding(.horizontal)
                                }
                            }
                        }
                        .background(Color.secondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                }
                
                // Basic Info
                VStack(alignment: .leading, spacing: 16) {
                    Text("Business Information")
                        .font(.headline)
                    
                    Grid(alignment: .leading, horizontalSpacing: 24, verticalSpacing: 12) {
                        GridRow {
                            InfoLabel(title: "Primary NAICS", value: entity.primaryNAICS ?? "Not Set")
                            InfoLabel(title: "Expiration", value: entity.expirationDate?.formatted(date: .abbreviated, time: .omitted) ?? "N/A")
                        }
                        
                        Divider()
                        
                        GridRow {
                            InfoLabel(title: "Type", value: entity.type.rawValue.capitalized)
                            InfoLabel(title: "Website", value: entity.website ?? "None")
                        }
                        
                        Divider()
                        
                        GridRow {
                            InfoLabel(title: "Business Types", value: entity.businessTypes ?? "None Listed")
                        }
                    }
                    .padding()
                    .background(Color.secondary.opacity(0.05))
                    .clipShape(RoundedRectangle(cornerRadius: 12))
                }
                
                // Capabilities
                VStack(alignment: .leading, spacing: 12) {
                    Text("Core Capabilities")
                        .font(.headline)
                    
                    Text(entity.capabilities.isEmpty ? "No internal capability notes found." : entity.capabilities)
                        .font(.body)
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color.secondary.opacity(0.05))
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                }
            }
            .padding()
        }
        .task {
            loadBaseline()
        }
    }
    
    private func loadBaseline() {
        Task {
            do {
                baseline = try await db.dbQueue.read { db in
                    try EntityBaseline.fetchOne(db, key: entity.id)
                }
                await loadNAICS()
            } catch {
                print("Error loading baseline: \(error)")
            }
        }
    }
    
    private func loadNAICS() async {
        do {
            let records = try await db.dbQueue.read { db in
                try EntityPreferredNAICS
                    .filter(Column("entityId") == entity.id)
                    .order(Column("naicsCode").asc)
                    .fetchAll(db)
            }
            await MainActor.run {
                self.preferredNAICS = records
            }
        } catch {
            print("Error loading NAICS: \(error)")
        }
    }
    
    private func toggleNAICSPreference(_ naics: EntityPreferredNAICS, isPreferred: Bool) {
        var updated = naics
        updated.isPreferred = isPreferred
        
        Task { [updated] in
            do {
                try await db.dbQueue.write { db in
                    try updated.update(db)
                }
                await loadNAICS()
            } catch {
                print("Error updating NAICS: \(error)")
            }
        }
    }
    
    private func buildProfile() {
        isBuilding = true
        buildError = nil
        Task {
            do {
                let newBaseline = try await ProfileBuilderService.shared.buildBaseline(for: entity)
                await MainActor.run {
                    self.baseline = newBaseline
                    Task { await loadNAICS() }
                    self.isBuilding = false
                }
            } catch {
                await MainActor.run {
                    print("Error building profile: \(error)")
                    self.buildError = error.localizedDescription
                    self.isBuilding = false
                }
            }
        }
    }
}

