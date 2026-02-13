import SwiftUI
import UniformTypeIdentifiers

struct ContractIngestionView: View {
    var viewModel: ContractIntelligenceViewModel
    var contractId: String? = nil
    @State private var isTargeted = false
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: "doc.text.viewfinder")
                .font(.system(size: 60))
                .foregroundStyle(isTargeted ? .blue : .secondary)
            
            Text("Drag & Drop Contracts Here")
                .font(.title2)
                .bold()
            
            Text("Supports PDF, Excel (.xlsx), Word")
                .foregroundStyle(.secondary)
            
            if viewModel.isIngesting {
                ProgressView("Analyzing Document...")
                    .controlSize(.large)
            }
        }
        .frame(maxWidth: .infinity, minHeight: 200)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [10]))
                .foregroundStyle(isTargeted ? .blue : .secondary)
                .background(isTargeted ? Color.blue.opacity(0.1) : Color.gray.opacity(0.1))
        )
        .padding()
        .onDrop(of: [.fileURL], isTargeted: $isTargeted) { providers in
            guard let provider = providers.first else { return false }
            _ = provider.loadObject(ofClass: URL.self) { url, _ in
                if let url = url {
                    Task {
                        await viewModel.ingestFile(url: url, for: contractId)
                    }
                }
            }
            return true
        }
    }
}
