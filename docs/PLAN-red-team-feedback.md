# Plan - AI Red Team & Evaluator Feedback (Phase 17)

## Goal
Implement a rigorous AI-driven evaluation system that simulates a formal federal proposal review. It will score drafts based on FAR 15.3 color standards (Blue/Green/Yellow/Red), identify compliance gaps vs. competitive strengths, and provide actionable "Move to Blue" rewrite prompts.

## Technical Components

### 1. Evaluator Engine (`RedTeamService`)
- **FAR 15.3 Scoring Logic**: Prompt engineering to evaluate drafts against Section M requirements using federal definitions for Blue, Green, Yellow, and Red ratings.
- **Dual-Track Analysis**:
    - **Compliance Path**: Verifying that every sub-requirement from Section L/M is explicitly addressed.
    - **Strength Path**: Identifying "Significant Strengths" or "Strengths" that differentiate the solution.
- **Manual Trigger Pipeline**: An on-demand review cycle that generates a structured `RedTeamReport`.

### 2. Feedback Models (`FeedbackModels`)
- **RedTeamReport**: Stores the current color rating, a list of strengths/weaknesses, and compliance status.
- **ImprovementActions**: Data structure for "Move to Blue" suggestions, including specific AI instructions to improve the draft.

### 3. Evaluator HUD UI
- **Color-Coded Status Bar**: Visual indicator of the current section's rating at the top of the editor.
- **"Red Team Review" Dashboard**: A side panel or overlay showing detailed evaluator findings.
- **"Move to Blue" Buttons**: Actionable buttons next to weaknesses that trigger the AI to rewrite a section based on specific feedback.

## Tasks

### Phase 1: Core Evaluator Logic
- [ ] Implement `RedTeamReport` and `ImprovementAction` models with migration (`v44`).
- [ ] Build the `RedTeamService` with MLX-backed FAR 15.3 evaluation prompts.
- [ ] Implement the logic to specifically distinguish between "Compliance" and "Value-Add Strengths."

### Phase 2: Actionable Feedback Loop
- [ ] Create the "Rewrite Prompts" generator that translates a weakness into a constructive AI instruction.
- [ ] Build the `ProposalDraftingService` extension to handle "Targeted Refinement" requests.

### Phase 3: UI Integration
- [ ] Update `ProposalEditorView` with a "Trigger Red Team Review" action.
- [ ] Implement the `RedTeamHUD` showing the color status and findings.
- [ ] Add the interactive "Move to Blue" buttons to the feedback list.

## Verification Checklist
- [ ] System correctly assigns a "Red" rating if a mandatory requirement is missing from the draft.
- [ ] Feedback explicitly lists "Strengths" using federal evaluator terminology.
- [ ] Clicking "Move to Blue" on a "Yellow" section successfully triggers an AI rewrite that adds the missing details.
- [ ] Manual trigger shows a "Simulating Evaluator Environment..." state during analysis.
