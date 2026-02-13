import Foundation
import SwiftUI
import Observation

@Observable
@MainActor
final class ProposalViewModel {
    var proposals: [Proposal] = []
    var currentProposal: Proposal?
    var requirements: [ProposalRequirement] = []
    var contents: [ProposalContent] = []
    
    var isLoading = false
    var errorMessage: String?
    
    nonisolated(unsafe) private let proposalRepo: any ProposalRepository
    nonisolated(unsafe) private let requirementRepo: any ProposalRequirementRepository
    nonisolated(unsafe) private let contentRepo: any ProposalContentRepository
    nonisolated(unsafe) private let proposalService: ProposalService
    
    init(
        proposalRepo: any ProposalRepository = GRDBProposalRepository(),
        requirementRepo: any ProposalRequirementRepository = GRDBProposalRequirementRepository(),
        contentRepo: any ProposalContentRepository = GRDBProposalContentRepository(),
        proposalService: ProposalService = ProposalService()
    ) {
        self.proposalRepo = proposalRepo
        self.requirementRepo = requirementRepo
        self.contentRepo = contentRepo
        self.proposalService = proposalService
    }
    
    func shredRFP(rfpText: String) async {
        guard let proposal = currentProposal else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            try await proposalService.shredRFP(proposalId: proposal.id, rfpText: rfpText)
            await selectProposal(proposal)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func fetchProposals() async {
        isLoading = true
        defer { isLoading = false }
        do {
            proposals = try await proposalRepo.fetchAll()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func selectProposal(_ proposal: Proposal) async {
        self.currentProposal = proposal
        isLoading = true
        defer { isLoading = false }
        do {
            requirements = try await requirementRepo.fetchByProposal(id: proposal.id)
            contents = try await contentRepo.fetchByProposal(id: proposal.id)
        } catch {
            errorMessage = error.localizedDescription
        }
    }
    
    func createProposal(opportunity: Opportunity) async {
        var proposal = Proposal(
            id: UUID(),
            opportunityId: opportunity.id,
            title: "New Proposal for \(opportunity.title)",
            status: .draft,
            createdAt: Date(),
            updatedAt: Date()
        )
        do {
            try await proposalRepo.save(&proposal)
            await fetchProposals()
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
