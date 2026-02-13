import SwiftUI

/// A visual graph of teaming relationships between partners.
struct EntityGraphView: View {
    let partnerId: UUID
    @State private var nodes: [RelationshipNode] = []
    @State private var edges: [RelationshipEdge] = []
    @State private var isGraphMode = true
    @State private var isLoading = true
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Relationship Intelligence")
                        .font(.title2)
                        .bold()
                    Text("Visualizing teaming networks and award linkages.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                
                Picker("View Mode", selection: $isGraphMode) {
                    Label("Graph", systemImage: "circle.grid.3x3.fill").tag(true)
                    Label("Hierarchy", systemImage: "list.bullet.indent").tag(false)
                }
                .pickerStyle(.segmented)
                .frame(width: 200)
            }
            .padding()
            .background(Color(.controlBackgroundColor))
            
            if isLoading {
                ProgressView("Mapping Network...")
                    .frame(maxHeight: .infinity)
            } else {
                ZStack {
                    if isGraphMode {
                        GraphContainerView(nodes: nodes, edges: edges)
                    } else {
                        HierarchyListView(nodes: nodes, edges: edges)
                    }
                }
                .frame(maxHeight: .infinity)
            }
        }
        .onAppear {
            loadGraphData()
        }
    }
    
    private func loadGraphData() {
        Task {
            do {
                let (fetchedNodes, fetchedEdges) = try await PartnerIntelService.shared.fetchEntityRelationships(id: partnerId)
                await MainActor.run {
                    self.nodes = fetchedNodes
                    self.edges = fetchedEdges
                    self.isLoading = false
                }
            } catch {
                print("Failed to load graph: \(error)")
                self.isLoading = false
            }
        }
    }
}

/// A simplified force-directed style graph using SwiftUI
struct GraphContainerView: View {
    let nodes: [RelationshipNode]
    let edges: [RelationshipEdge]
    
    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Draw Edges
                ForEach(edges) { edge in
                    EdgeView(from: position(for: edge.fromId, in: geo.size),
                             to: position(for: edge.toId, in: geo.size))
                }
                
                // Draw Nodes
                ForEach(nodes) { node in
                    NodeView(node: node)
                        .position(position(for: node.id, in: geo.size))
                }
            }
        }
        .background(Color(.windowBackgroundColor))
    }
    
    // Simplified positioning logic for MVP
    private func position(for id: UUID, in size: CGSize) -> CGPoint {
        let index = nodes.firstIndex(where: { $0.id == id }) ?? 0
        let angle = (Double(index) / Double(max(1, nodes.count))) * 2 * .pi
        let radius = min(size.width, size.height) * 0.35
        
        if index == 0 { // Center node
            return CGPoint(x: size.width / 2, y: size.height / 2)
        }
        
        return CGPoint(
            x: size.width / 2 + CGFloat(cos(angle) * radius),
            y: size.height / 2 + CGFloat(sin(angle) * radius)
        )
    }
}

struct NodeView: View {
    let node: RelationshipNode
    
    var body: some View {
        VStack(spacing: 8) {
            Circle()
                .fill(node.type == "Self" ? Color.blue : Color.purple)
                .frame(width: 40, height: 40)
                .overlay(
                    Text("\(node.rank)")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                )
                .shadow(radius: 4)
            
            Text(node.name)
                .font(.caption2.bold())
                .frame(width: 80)
                .multilineTextAlignment(.center)
        }
    }
}

struct EdgeView: View {
    let from: CGPoint
    let to: CGPoint
    
    var body: some View {
        Path { path in
            path.move(to: from)
            path.addLine(to: to)
        }
        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
    }
}

struct HierarchyListView: View {
    let nodes: [RelationshipNode]
    let edges: [RelationshipEdge]
    
    var body: some View {
        List {
            Section("Prime Entity") {
                if let prime = nodes.first(where: { $0.type == "Self" }) {
                    Label(prime.name, systemImage: "building.2.fill")
                        .bold()
                }
            }
            
            Section("Teaming Partners") {
                ForEach(nodes.filter { $0.type != "Self" }) { partner in
                    HStack {
                        Label(partner.name, systemImage: "person.2.fill")
                        Spacer()
                        Text("Teaming Score: \(partner.rank)/10")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }
}
