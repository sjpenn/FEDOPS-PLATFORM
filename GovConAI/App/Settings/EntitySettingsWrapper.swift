import SwiftUI

struct EntitySettingsWrapper: View {
    @State private var manager = EntityManager.shared
    @State private var primaryEntityId: String?
    
    var body: some View {
        Group {
            if let id = primaryEntityId {
                EntityProfileView(entityId: id, selectedEntityId: .constant(id))
                    .toolbar {
                        ToolbarItem(placement: .secondaryAction) {
                            Button("Change Organization") {
                                primaryEntityId = nil
                            }
                        }
                    }
            } else {
                EntityPickerView(selectedEntityId: $primaryEntityId)
            }
        }
        .task {
            // Check for existing primary
            if let primary = manager.entities.first(where: { $0.isPrimary }) {
                primaryEntityId = primary.id
            }
        }
        }
    }

