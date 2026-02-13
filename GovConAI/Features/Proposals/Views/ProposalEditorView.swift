import SwiftUI

struct ProposalEditorView: View {
    @Bindable var viewModel: ProposalViewModel
    @State private var selectedSection: ProposalContent?
    
    var body: some View {
        NavigationSplitView {
            List(viewModel.contents, selection: $selectedSection) { section in
                NavigationLink(value: section) {
                    Text(section.sectionId)
                }
            }
            .navigationTitle("Sections")
            .toolbar {
                Button(action: { /* Add section */ }) {
                    Image(systemName: "plus")
                }
            }
        } detail: {
            if let section = selectedSection {
                EditorArea(viewModel: viewModel, section: section)
            } else {
                ContentUnavailableView("Select a Section", systemImage: "pencil.line", description: Text("Choose a section from the sidebar to start drafting."))
            }
        }
    }
}

struct EditorArea: View {
    @Bindable var viewModel: ProposalViewModel
    let section: ProposalContent
    @State private var text = ""
    
    var body: some View {
        VStack {
            TextEditor(text: $text)
                .font(.body)
                .padding()
            
            Divider()
            
            HStack {
                Button(action: { /* AI Draft */ }) {
                    Label("AI Draft", systemImage: "sparkles")
                }
                .buttonStyle(.borderedProminent)
                
                Spacer()
                
                Button("Save") {
                    // Save logic
                }
            }
            .padding()
        }
        .onAppear {
            text = section.content
        }
        .navigationTitle(section.sectionId)
    }
}

#Preview {
    // ProposalEditorView needs a real ViewModel instance
    Text("Preview not available")
}
