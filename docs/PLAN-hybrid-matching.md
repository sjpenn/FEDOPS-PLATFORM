# PLAN: Hybrid Opportunity Matching Engine

This document outlines the engineering approach for implementing the **Hybrid Matching Engine**, which compares government contract opportunities against the **Primary Entity (Digital Twin)** profile.

## 🏗️ Architecture Overview

The system operates as a tiered funnel to balance computational efficiency (battery life) with deep strategic insight.

```mermaid
graph TD
    A[New Opportunity Ingested] --> B[Tier 1: Metadata Filter]
    B --> C{Eligible?}
    C -- No --> D[Flag as 'Low Fit']
    C -- Yes --> E[Tier 2: AI Fit Screening]
    E --> F[Generate Match Score & Insight]
    F --> G[Tier 3: RAG Evidence Finding]
    G --> H[Final Pursuit Dashboard]
```

### 1. Tier 1: Metadata Funnel (Deterministic)
- **NAICS Matching**: Binary match against the Entity's primary and secondary NAICS list.
- **Set-Aside Alignment**: Check if the opportunity's `setAsideCode` matches the Entity's socio-economic certifications.
- **Agency Familiarity**: Check if the primary entity has past performance or documents tagged with the specific agency (e.g., "NAVY").
- **Persistence**: Results are stored immediately in the `matchScore` field (0.0 - 1.0).

### 2. Tier 2: AI Fit Screening (Lazy/On-Demand Batch)
- **Problem**: Running MLX models for hundreds of opportunities drains battery on M4 MacBooks.
- **Solution**: 
    - **Visibility Queue**: Only trigger AI screening for opportunities visible in the current UI viewport or just below it.
    - **Manual Trigger**: Users can click "Score All" to run the full batch when plugged into power.
- **Prompting**: Use `PromptLibrary.swift` to compare the `EntityBaseline` summary with the `Opportunity` description.

### 3. Tier 3: RAG Evidence Pass (Verification)
- When a user views a detail page, run a vector search across the **Entities/Documents** folder.
- **Goal**: Find specific blocks of text in past contracts/proposals that prove capability for the current solicitation's requirements.
- **Output**: "Verification Evidence" shown in the UI to lend credibility to the AI's recommendation.

---

## 🛠️ Implementation Phases

### Phase 1: Model & Schema Update
- [ ] Add `matchScore: Double` to `Opportunity` model.
- [ ] Add `matchInsight: String` to `Opportunity` model.
- [ ] Add `lastScoredDate: Date?` to track when the matching was last run.
- [ ] Create GRDB migration to update the `opportunity` table.

### Phase 2: Core Matching Logic
- [ ] **NEW** `MatchingService.swift`: Main orchestrator.
- [ ] Implement `MetadataMatcher`: Swift logic for Tier 1.
- [ ] Implement `AIModelMatcher`: Swift logic for Tier 2 using `AIRouter`.
- [ ] Update `PromptLibrary.swift` with `.matchOpportunity(entity: EntityBaseline, opportunity: Opportunity)`.

### Phase 3: RAG Integration
- [ ] **NEW** `EvidenceDiscoveryService.swift`.
- [ ] Integrate with existing `Knowledge` vector store / search.
- [ ] Implement requirement-to-evidence mapping prompt.

### Phase 4: UI Enhancements
- [ ] Update `OpportunityRowView` with "Match Badge" (Gold/Full, Blue/High, Gray/Low).
- [ ] Implement "Match Analysis" section in `OpportunityDetailView`.
- [ ] Add "Re-run Matching" action in Settings or List View.

---

## 🧪 Verification Plan

### Automated Tests
- `MatchingServiceTests`: Unit tests for Tier 1 logic with mocked NAICS/Set-Asides.
- `MatchPromptTests`: Verify the prompt construction in `PromptLibrary`.

### Manual Verification
1. Ingest a new set of opportunities from SAM.gov.
2. Verify that the `matchScore` appears in the list view.
3. Open an opportunity with a high score and check if the "Evidence" section successfully cites documents from the local `contracts` folder.
4. Monitor battery impact during a "Score All" run on the M4.

---

## 🤖 Agent Assignments
- **Orchestrator**: Manage the development of `MatchingService`.
- **Backend Specialist**: Implement Metadata & RAG logic.
- **Frontend Specialist**: Update Row and Detail views with Match UI.
