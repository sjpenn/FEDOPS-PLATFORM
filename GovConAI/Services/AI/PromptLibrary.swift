import Foundation

/// A centralized library for generating AI prompts with type safety.
/// This enum ensures that all required context is provided when requesting a prompt.
enum PromptTemplate {
    
    /// Drafts a section of a proposal based on requirements and context.
    case draftProposalSection(sectionName: String, requirements: String, context: String)
    
    /// Summarizes a complex solicitation document with optional attachments.
    case summarizeSolicitation(text: String, attachments: [String: String] = [:])
    
    /// Checks a text against a list of compliance regulations.
    case complianceCheck(text: String, regulations: [String])
    
    /// Extracts key requirements from a solicitation text.
    case extractRequirements(text: String)
    
    /// General purpose refinement.
    case refineText(text: String, instructions: String)
    
    /// Compares an entity baseline against an opportunity to generate a fit score and insight.
    case matchOpportunity(baseline: EntityBaseline, opportunity: Opportunity, preferredNAICS: [String] = [])
    
    /// Tier 1: Base Analysis (5Ws + SOW Summary)
    case enhancedBaseAnalysis(title: String, agency: String, description: String)
    
    /// Tier 2: Deep Analysis (Attachments + Full Solicitation)
    case deepSolicitationAnalysis(title: String, fullText: String)
    
    /// Returns the fully constructed prompt string ready for the AI model.
    var rendered: String {
        switch self {
        case .draftProposalSection(let sectionName, let requirements, let context):
            return """
            You are an expert Government Contracting Proposal Writer.
            Your task is to draft the "\(sectionName)" section of a proposal.
            
            ### Instructions
            - Write a compliant, persuasive, and professional draft.
            - **TRACEABILITY**: Where you use specific facts or requirements from the provided context, cite the source in brackets (e.g., [Solicitation Pg 4], [SOW Section 3.1]).
            
            ### Requirements
            \(requirements)
            
            ### Context & Background
            \(context)
            """
            
        case .summarizeSolicitation(let text, let attachments):
            var prompt = """
            You are an expert Capture Manager.
            Summarize the following solicitation document.
            
            ### Output Format
            Provide the summary in the following structured format:
            
            0. **Title**: The title of the solicitation.
            1. **Notice ID**: The notice ID of the solicitation.
            2. **Type**: The type of the solicitation.
            3. **NAICS**: The NAICS code of the solicitation.
            4. **Published Date**: The published date of the solicitation.
            5. **Offers Due**: The offers due date of the solicitation.
            6. **Department/Ind. Agency**: The department/ind. agency of the solicitation.
            7. **Set Aside**: The set aside of the solicitation.
            8. **Description**: The description of the solicitation.
            9. **Contact Information**: The contact information of the solicitation.
            10. **Executive Summary**: High-level overview of 1 page.
            11. **Scope**: The scope of the solicitation.   
            12. **Evaluation Criteria**: The evaluation criteria of the solicitation.
            13. **Requirements**: Detail all mandatory requirements (Shall/Must/Will) of the solicitation.
            14. **Key Deliverables**: List of all required deliverables with submission dates. **[Trace: Cite Section/Page]**
            15. **Win Themes**: Potential themes based on the requirements.
            16. **Evaluation Factors**: Exact criteria for award. **[Trace: Cite Section/Page from 'Evaluation Criteria' section]**
            17. **Risks**: Potential risks or blockers. **[Trace: Cite specific restrictive clauses]**
            
            ### Solicitation Text
            \(text)
            """
            
            if !attachments.isEmpty {
                prompt += "\n\n### Attachments\n"
                for (name, content) in attachments {
                    prompt += "\n#### File: \(name)\n\(content)\n"
                }
            }
            
            return prompt
            
        case .complianceCheck(let text, let regulations):
            let regsList = regulations.map { "- \($0)" }.joined(separator: "\n")
            return """
            You are a Compliance Officer.
            Review the following text against these specific regulations:
            
            \(regsList)
            
            ### Text to Review
            \(text)
            
            ### Output Instructions
            For EACH regulation, state:
            - **Status**: COMPLIANT or NON-COMPLIANT
            - **Evidence**: Quote the specific sentence in the text that supports this judgment.
            - **Gap**: If non-compliant, explain exactly what is missing.
            """
            
        case .extractRequirements(let text):
            return """
            Extract a comprehensive list of mandatory requirements (Shall/Must/Will) from the text below.
            
            ### Output Format
            Present the output as a table or structured list with the following columns:
            1. **ID**: Sequential number (R1, R2, etc.)
            2. **Requirement Text**: The exact requirement text.
            3. **Criticality**: High (Pass/Fail) / Medium (Scored) / Low (Informational).
            4. **Source Trace**: EXACT section number and page number where found (e.g., "Section C.4.1, Pg 12").
            
            ### Text
            \(text)
            """
            
        case .refineText(let text, let instructions):
            return """
            Refine the following text.
            
            ### Instructions
            \(instructions)
            
            ### Refinement Rules
            - Maintain the original meaning.
            - If facts are preserved, keep their original citations if present.
            
            ### Original Text
            \(text)
            """
            
        case .matchOpportunity(let baseline, let opportunity, let preferredNAICS):
            return """
            You are an expert Government Capture Manager.
            Your task is to analyze the "Fit" between a company (the Entity) and a government contract opportunity.
            
            ### Company Profile (The Entity)
            Summary: \(baseline.generatedSummary ?? "N/A")
            Capabilities: \(baseline.coreCapabilities ?? "N/A")
            Differentiators: \(baseline.differentiators ?? "N/A")
            Preferred/Target NAICS Codes: \(preferredNAICS.joined(separator: ", "))
            
            ### Opportunity
            Title: \(opportunity.title)
            Agency: \(opportunity.agency)
            NAICS: \(opportunity.naicsCode ?? "N/A")
            Description: \(opportunity.description)
            
            ### Task (FOCUSSED SCORING)
            1. Provide a concise, 1-2 sentence "Match Insight".
            2. Assign a "Fit Score" from 0.0 to 1.0.
            
            **CRITICAL SCORING RULE**: If the opportunity NAICS (\(opportunity.naicsCode ?? "N/A")) matches or starts with any of the company's Preferred NAICS (\(preferredNAICS.joined(separator: ", ")), apply a significantly higher weight to the score. These are our high-priority growth areas.
            
            ### Output Format
            [INSIGHT] (Your 1-2 sentence explanation)
            [SCORE] (The numeric score, e.g., 0.85)
            """
            
        case .enhancedBaseAnalysis(let title, let agency, let description):
            return """
            # GOVCON AI: STRATEGIC 5W ANALYSIS
            
            Perform a professional, high-level analysis of the following Federal Opportunity.
            
            ## OPPORTUNITY DATA:
            Title: \(title)
            Agency: \(agency)
            Description: \(description)
            
            ## INSTRUCTIONS:
            Generate a "1-Page Summary" reports focusing on:
            1. **WHO**: Targeted agency, stakeholders, and buying office.
            2. **WHAT**: SOW Summary - What is actually being bought? (Short and clear).
            3. **WHEN**: Key dates (Response, Performance start).
            4. **WHERE**: Place of performance.
            5. **WHY**: Strategic intent - What is the problem they are solving?
            6. **VALUE**: Estimated contract value if identifiable.
            7. **INCUMBENT**: Identify the incumbent contractor if mentioned or likely based on context.
            
            Format beautifully in Markdown for a pro-grade report. Use clear headers.
            """
            
        case .deepSolicitationAnalysis(let title, let fullText):
            return """
            # GOVCON AI: DEEP SOLICITATION AUDIT
            
            Perform an exhaustive, deep-dive analysis of the following solicitation documents for the project: \(title).
            
            ## SOLICITATION CONTENT:
            \(fullText.prefix(25000))
            
            ## INSTRUCTIONS:
            Analyze all documents to extract the following critical capture data:
            1. **Executive Summary**: Comprehensive overview of the entire requirement.
            2. **Technical Requirements**: Core SLAs, technical hurdles, and must-haves.
            3. **Section L & M Summary**: Instructions to offerors and Evaluation Criteria.
            4. **Q&A Insight**: Key clarifications from the Q&A documents.
            5. **Pricing Strategy**: How is the agency asking for pricing (LPTA, Best Value, Fixed Price)?
            6. **Compliance Checklist**: Key mandatory certifications or requirements.
            7. **Strategic Risks**: What are the "gotchas" in this solicitation?
            
            Format as a professional professional "Deep Analysis Report" ready for a Proposal Manager.
            """
        }
    }
}

/// Helper extension to easily use the prompt with the service
extension PromptTemplate {
    /// Returns a message array suitable for most chat APIs
    var asChatMessages: [[String: String]] {
        return [
            ["role": "system", "content": "You are a helpful and expert AI assistant for Government Contracting."],
            ["role": "user", "content": self.rendered]
        ]
    }
}
