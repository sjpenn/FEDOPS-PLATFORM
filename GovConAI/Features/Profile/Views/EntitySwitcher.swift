import SwiftUI

struct EntitySwitcher: View {
    @Bindable var viewModel: ProfileViewModel
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("PRIMARY ENTITIES")
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(.blue)
            
            HStack(spacing: 8) {
                ForEach(0..<viewModel.primaryEntities.count, id: \.self) { index in
                    let entity = viewModel.primaryEntities[index]
                    Button(action: {
                        withAnimation(.spring(duration: 0.3)) {
                            viewModel.selectEntity(at: index)
                        }
                    }) {
                        Text(entity.name.uppercased())
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(viewModel.selectedEntityIndex == index ? Color.blue : Color.white.opacity(0.05))
                            .foregroundStyle(viewModel.selectedEntityIndex == index ? .white : .secondary)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            
            if let entity = viewModel.currentEntity {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Label(entity.ueid ?? "NO UEI", systemImage: "number.square")
                        Spacer()
                        if let lastSync = entity.lastSyncDate {
                            Text("SYNCED: \(lastSync, style: .date)")
                        }
                    }
                    .font(.system(size: 8, design: .monospaced))
                    .foregroundStyle(.secondary)
                    
                    Text(entity.capabilities)
                        .font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(2)
                }
                .padding()
                .background(Color.blue.opacity(0.05))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
        }
    }
}
