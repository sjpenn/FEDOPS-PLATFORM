# Plan: Entity Profile & Automated Artifact Generation

## Goal
Implement a comprehensive "Organization-First" Entity Profile that serves as the Source of Truth for the company's capabilities, linked to an "Active Archive" system that automatically generates FAR-compliant artifacts (Capability Statements, PPQs, etc.) based on that data.

## Context
- **Strategy**: "Organization-First" architecture (separating Company Data from User Access) + "Active Archive" (Pre-generated baseline assets + Tailored on-demand assets).
- **Purpose**: To enable the AI to accurately compare opportunities against the company's true capabilities and to streamline BD operations by automating document creation.
- **Key Data Sources**: SAM.gov (UEI, CAGE, NAICS), USAspending (Contracts), Manual Inputs (Capabilities).

---

## Phase 1: Data Modeling & Foundation
**Goal**: Establish the SwiftData / CoreData models to support the Entity-First architecture.

- [ ] **Create `EntityProfile` Model**
    - Fields: Company Name, UEI, CAGE, Year Established, Business Size, Website, POC info.
    - Relationships: `activeContracts` (One-to-Many), `users` (Many-to-Many), `naicsCodes` (Array), `artifacts` (One-to-Many).
- [ ] **Refine `Contract` Model**
    - Add fields needed for artifacts: `PopStartDate`, `PopEndDate`, `ContractValue`, `Agency`, `TechnicalNarrative`, `RelevanceScore` (for AI weighing).
- [ ] **Create `Artifact` Model**
    - Fields: `type` (CapStatement, PPQ, OneSheet), `generatedDate`, `storagePath`, `relatedContractID` (optional), `isTailored` (bool).
- [ ] **Migration Strategy**
    - Ensure existing user settings migrate to the new `EntityProfile` structure.

## Phase 2: Entity Profile UI ("Organization-First")
**Goal**: Build the distinct views for the Company vs. the Team.

- [ ] **Settings > Entity Profile Container**
    - Create a tabbed view: "Overview", "Capabilities", "Performance", "Team", "Documents".
- [ ] **Tab 1: Overview**
    - "Business Card" header (Logo, UEI, CAGE).
    - Basic editable form for core company data.
- [ ] **Tab 2: Capabilities**
    - **NAICS Matrix**: Visual grid of codes with descriptions.
    - **Capabilities Narrative**: Rich text editor for "Core Competencies".
- [ ] **Tab 3: Performance (Contracts)**
    - List view of Contracts (from USAspending/Manual).
    - Detail view for editing "Technical Narratives" (crucial for AI matching).
    - "Smart Ingestion" drop zone (placeholder for future feature).
- [ ] **Tab 4: Team**
    - Simple user management table (Name, Role, Access Level).

## Phase 3: The "Active Archive" (Artifact Engine)
**Goal**: Build the logic to generate documents from the data.

- [ ] **Template Engine Setup**
    - Create a `TemplateManager` service.
    - Define Markdown templates for:
        - `General_Capability_Statement.md`
        - `Contract_One_Sheet.md`
        - `Past_Performance_Questionnaire.md` (Standard Form structure).
- [ ] **PDF Generation Service**
    - Implement `Markdown -> PDF` conversion (using likely PDFKit or SwiftUI `ImageRenderer`).
- [ ] **Background Job: `ArtifactBuilder`**
    - Trigger: When data changes (or explicit "Regenerate" button).
    - Action: Re-builds the "Standard Assets" and saves them to the Documents directory.
- [ ] **UI: Documents Tab**
    - "Library" view showing the generated files.
    - "Open", "Share", and "Regenerate" actions.

## Phase 4: "Tailor" Logic (The Wizard)
**Goal**: Allow customization of the base artifacts.

- [ ] **"Tailor" UI Flow**
    - Button on Document preview: "Tailor for Opportunity".
    - Input: Solicitation ID or Agency Name.
- [ ] **Tailoring Logic (Stub for MVP)**
    - *MVP*: Allow user to re-order/hide NAICS codes or select specific Contracts to include in the Cap Statement.
    - *Future AI*: AI re-writes the narrative based on the specific Solicitation.

## Phase 5: Verification & Polish
- [ ] **Data Sync Test**: Verify SAM.gov data correctly populates the `EntityProfile`.
- [ ] **Artifact Check**: Generate a Cap Statement and verify all fields (UEI, CAGE, NAICS) match the profile exactly.
- [ ] **Persistence**: Ensure generated PDFs persist across app launches.
