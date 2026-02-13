import SwiftUI

struct RelationshipGraphView: View {
    let entity: Entity
    var dynamicRelationships: [RelationshipPreview] = []
    var onSelect: ((String) -> Void)? = nil
    @State private var manager = EntityManager.shared
    @State private var relationships: [RelationshipPreview] = []
    
    init(entity: Entity, dynamicRelationships: [RelationshipPreview] = [], onSelect: ((String) -> Void)? = nil) {
        self.entity = entity
        self.dynamicRelationships = dynamicRelationships
        self.onSelect = onSelect
        
        // Merge persistent and dynamic relationships
        let persistent = EntityManager.shared.getRelationships(for: entity.id)
        _relationships = State(initialValue: persistent + dynamicRelationships)
    }
    
    var body: some View {
        GeometryReader { geometry in
            let size = geometry.size
            let centerX = size.width / 2
            let centerY = size.height / 2
            let center = CGPoint(x: centerX, y: centerY)
            let diameterBase = min(size.width, size.height)
            let radius = diameterBase * 0.35
            let count = max(1, relationships.count)
            let step = 360.0 / Double(count)
            
            ZStack {
                // Background Glow
                Circle()
                    .fill(Color.blue.opacity(0.05))
                    .frame(width: radius * 3, height: radius * 3)
                    .position(x: centerX, y: centerY)
                
                // Precompute angles and points
                ForEach(Array(relationships.indices), id: \.self) { index in
                    let rel = relationships[index]
                    let angleDegrees = Double(index) * step
                    let radians = Angle.degrees(angleDegrees).radians
                    let cosVal = cos(radians)
                    let sinVal = sin(radians)
                    let targetX = centerX + radius * cosVal
                    let targetY = centerY + radius * sinVal
                    let midX = centerX + (radius * 0.5) * cosVal
                    let midY = centerY + (radius * 0.5) * sinVal
                    
                    // Connection Line
                    Path { path in
                        path.move(to: center)
                        path.addLine(to: CGPoint(x: targetX, y: targetY))
                    }
                    .stroke(Color.blue.opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [5]))
                    
                    // Relationship Label
                    Text(rel.type.rawValue)
                        .font(.system(size: 10, weight: .medium))
                        .padding(4)
                        .background(Color.white.opacity(0.8))
                        .clipShape(Capsule())
                        .position(x: midX, y: midY)
                }
                
                // Related Entity Nodes
                ForEach(Array(relationships.indices), id: \.self) { index in
                    let rel = relationships[index]
                    let angleDegrees = Double(index) * step
                    let radians = Angle.degrees(angleDegrees).radians
                    let targetX = centerX + radius * cos(radians)
                    let targetY = centerY + radius * sin(radians)
                    
                    EntityNode(name: rel.toName, isSelected: false)
                        .position(x: targetX, y: targetY)
                        .onTapGesture {
                            onSelect?(rel.toId)
                        }
                }
                
                // Center Node (Highlighted)
                EntityNode(name: entity.name, isSelected: true)
                    .position(x: centerX, y: centerY)
            }
        }
    }
}

struct EntityNode: View {
    let name: String
    let isSelected: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .fill(isSelected ? Color.blue : Color.white)
                    .frame(width: isSelected ? 48 : 40, height: isSelected ? 48 : 40)
                    .shadow(color: .black.opacity(0.1), radius: 4)
                
                if isSelected {
                    Circle()
                        .stroke(Color.blue.opacity(0.2), lineWidth: 4)
                        .frame(width: 56, height: 56)
                }
                
                Image(systemName: isSelected ? "building.2.fill" : "building.2")
                    .foregroundStyle(isSelected ? .white : .blue)
            }
            
            Text(name)
                .font(.system(size: 10, weight: .bold))
                .lineLimit(1)
                .frame(width: 80)
        }
    }
}
