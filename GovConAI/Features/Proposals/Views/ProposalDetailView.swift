import SwiftUI

struct ProposalDetailView: View {
    let proposal: Proposal
    @State private var viewModel = ProposalViewModel()
    
    @State private var showingShredder = false
    @State private var rfpText = ""
    
    @State private var showingTheaterMode = false
    @State private var theaterContent = ""
    @State private var theaterTitle = ""
    
    var body: some View {
        ZStack {
            VStack {
                if viewModel.isLoading {
                    ProgressView("Analyzing Bid Documents...")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    TabView {
                        RequirementListView(requirements: viewModel.requirements)
                            .tabItem { Label("Shredder", systemImage: "scissors") }
                        
                        ProposalEditorView(viewModel: viewModel)
                            .tabItem { Label("Editor", systemImage: "pencil.and.outline") }
                    }
                }
            }
            .navigationTitle(proposal.title)
            .toolbar {
                ToolbarItem {
                    Button(action: { showingShredder = true }) {
                        Label("Shred RFP", systemImage: "scissors")
                    }
                }
            }
            .sheet(isPresented: $showingShredder) {
                ShredderImportView(isPresented: $showingShredder, rfpText: $rfpText) {
                    Task {
                        await viewModel.shredRFP(rfpText: rfpText)
                    }
                }
            }
            .task {
                await viewModel.selectProposal(proposal)
            }
            
            if showingTheaterMode {
                HUDTheaterView(isPresented: $showingTheaterMode, title: theaterTitle, content: theaterContent)
            }
        }
    }
}

struct ShredderImportView: View {
    @Binding var isPresented: Bool
    @Binding var rfpText: String
    let onShred: () -> Void
    
    var body: some View {
        NavigationStack {
            VStack(alignment: .leading) {
                Text("Paste RFP Text")
                    .font(.headline)
                TextEditor(text: $rfpText)
                    .font(.body)
                    .border(Color.secondary.opacity(0.3))
                    .frame(minHeight: 300)
            }
            .padding()
            .navigationTitle("RFP Shredder")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { isPresented = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Start Shredding") {
                        onShred()
                        isPresented = false
                    }
                    .disabled(rfpText.isEmpty)
                }
            }
        }
        .frame(minWidth: 500, minHeight: 400)
    }
}

struct RequirementListView: View {
    let requirements: [ProposalRequirement]
    
    var body: some View {
        List(requirements) { req in
            VStack(alignment: .leading) {
                Text(req.section)
                    .font(.caption)
                    .bold()
                Text(req.text)
                    .font(.body)
            }
        }
        .overlay {
            if requirements.isEmpty {
                ContentUnavailableView("No Requirements", systemImage: "doc.text.magnifyingglass", description: Text("Import an RFP to shred and extract requirements."))
            }
        }
    }
}
