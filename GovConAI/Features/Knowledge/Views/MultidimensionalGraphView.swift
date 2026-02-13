import SwiftUI

struct MultidimensionalGraphView: View {
    let graphData: GraphData
    
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                // Connections
                ForEach(graphData.edges, id: \.self) { edge in
                    if let fromNode = graphData.nodes.first(where: { $0.id == edge.fromNodeId }),
                       let toNode = graphData.nodes.first(where: { $0.id == edge.toNodeId }) {
                        
                        let fromPos = position(for: fromNode, in: geometry.size)
                        let toPos = position(for: toNode, in: geometry.size)
                        
                        Path { path in
                            path.move(to: fromPos)
                            path.addLine(to: toPos)
                        }
                        .stroke(color(for: fromNode.type).opacity(0.2), lineWidth: 1)
                    }
                }
                
                // Nodes
                ForEach(graphData.nodes) { node in
                    GraphNodeView(node: node)
                        .position(position(for: node, in: geometry.size))
                }
            }
        }
    }
    
    private func position(for node: GraphNode, in size: CGSize) -> CGPoint {
        // Simple radial layout based on node type
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let types = GraphNodeType.allCases
        let typeIndex = types.firstIndex(of: node.type) ?? 0
        let radius = min(size.width, size.height) * 0.3
        
        // Offset nodes by type to create clusters
        let angle = Angle.degrees(Double(typeIndex) * (360.0 / Double(types.count)))
        let clusterCenter = CGPoint(
            x: center.x + radius * cos(angle.radians),
            y: center.y + radius * sin(angle.radians)
        )
        
        // Add some jitter for nodes within same type
        let jitterRadius = radius * 0.2
        let hash = abs(node.id.hashValue) % 360
        let nodeAngle = Angle.degrees(Double(hash))
        
        return CGPoint(
            x: clusterCenter.x + jitterRadius * cos(nodeAngle.radians),
            y: clusterCenter.y + jitterRadius * sin(nodeAngle.radians)
        )
    }
    
    private func color(for type: GraphNodeType) -> Color {
        switch type {
        case .who: return .blue
        case .what: return .green
        case .when: return .orange
        case .whereLocation: return .purple
        case .source: return .secondary
        }
    }
}

struct GraphNodeView: View {
    let node: GraphNode
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(color.opacity(0.2)) // Increased opacity
                    .frame(width: 36, height: 36)
                
                Circle()
                    .stroke(color.opacity(0.5), lineWidth: 1) // Added border
                    .frame(width: 36, height: 36)
                
                Image(systemName: iconName)
                    .foregroundStyle(color)
                    .font(.system(size: 14, weight: .bold)) // Bolder icon
            }
            
            Text(node.label)
                .font(.system(size: 10, weight: .semibold)) // Larger, bolder text
                .lineLimit(1)
                .frame(width: 60) // Fixed width for labels
        }
    }
    
    private var iconName: String {
        switch node.type {
        case .who: return "person.2.fill"
        case .what: return "lightbulb.fill"
        case .when: return "calendar"
        case .whereLocation: return "mappin.and.ellipse"
        case .source: return "folder.fill"
        }
    }
    
    private var color: Color {
        switch node.type {
        case .who: return .blue
        case .what: return .green
        case .when: return .orange
        case .whereLocation: return .purple
        case .source: return .gray
        }
    }
}
