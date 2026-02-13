import SwiftUI

struct PricingProfileSetupView: View {
    @Environment(\.dismiss) private var dismiss
    var parentViewModel: PricingViewModel
    
    @State private var name = ""
    @State private var region = "Washington, DC"
    @State private var vehicle = "GSA-MAS"
    
    let regions = ["Washington, DC", "San Diego, CA", "Huntsville, AL", "Norfolk, VA"]
    let vehicles = ["GSA-MAS", "eFAST", "SEWP-V", "OASIS", "SCA-Wage-Determination"]
    
    var body: some View {
        NavigationStack {
            Form {
                Section("Profile Details") {
                    TextField("Profile Name", text: $name)
                    Text("This name will identify this pricing model in the dashboard.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                
                Section("Constraints") {
                    Picker("Region", selection: $region) {
                        ForEach(regions, id: \.self) { r in
                            Text(r).tag(r)
                        }
                    }
                    
                    Picker("Contract Vehicle", selection: $vehicle) {
                        ForEach(vehicles, id: \.self) { v in
                            Text(v).tag(v)
                        }
                    }
                }
                
                Section {
                    if parentViewModel.isLoading {
                        ProgressView("Ingesting Rates...")
                    }
                }
            }
            .formStyle(.grouped)
            .navigationTitle("New Pricing Profile")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create & Ingest") {
                        Task {
                            await parentViewModel.createProfile(name: name, region: region, vehicle: vehicle)
                            dismiss()
                        }
                    }
                    .disabled(name.isEmpty || parentViewModel.isLoading)
                }
            }
        }
        .frame(minWidth: 400, minHeight: 400)
    }
}
