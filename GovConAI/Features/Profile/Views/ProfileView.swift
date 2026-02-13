import SwiftUI

struct ProfileView: View {
    @Environment(\.dismiss) var dismiss
    @State private var viewModel = ProfileViewModel()
    
    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                // Header
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("FEDOPS INTEL PROFILE")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(.blue)
                        Text(viewModel.userName.uppercased())
                            .font(.system(size: 24, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                    }
                    
                    Spacer()
                    
                    Button(action: { dismiss() }) {
                        Image(systemName: "xmark.circle.fill")
                            .font(.title2)
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 40)
                
                // User Account Section
                UserAccountSection(viewModel: viewModel)
                
                Divider().background(Color.white.opacity(0.1))
                
                // Entity Intelligence Section
                VStack(spacing: 24) {
                    EntitySwitcher(viewModel: viewModel)
                    
                    EarningsSummaryView(viewModel: viewModel)
                    
                    HStack {
                        Button(action: {
                            Task {
                                await viewModel.refreshIntelligence()
                            }
                        }) {
                            HStack {
                                if viewModel.isRefreshing {
                                    ProgressView().tint(.white).scaleEffect(0.5)
                                } else {
                                    Image(systemName: "arrow.clockwise.intelligence")
                                }
                                Text(viewModel.isRefreshing ? "REFRESHING..." : "REFRESH ENTITY INTELLIGENCE")
                            }
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(Color.blue)
                            .foregroundStyle(.white)
                            .clipShape(Capsule())
                        }
                        .disabled(viewModel.isRefreshing)
                        .buttonStyle(.plain)
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.system(size: 8, design: .monospaced))
                                .foregroundStyle(.red)
                        }
                    }
                    
                    APIConfigurationView()
                        .padding(.top, 16)
                    
                    IntelligenceDepthView(contracts: viewModel.contracts, artifacts: viewModel.artifacts)
                }
                .opacity(viewModel.currentEntity == nil ? 0.5 : 1.0)
                .overlay(Group {
                    if viewModel.currentEntity == nil {
                        Text("NO PRIMARY ENTITY LINKED")
                            .font(.system(size: 12, weight: .black, design: .monospaced))
                            .foregroundStyle(.secondary)
                    }
                })
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 60)
        }
        .background(Color.black.ignoresSafeArea())
        .onAppear {
            viewModel.loadData()
        }
    }
}

#Preview {
    ProfileView()
        .preferredColorScheme(.dark)
}
