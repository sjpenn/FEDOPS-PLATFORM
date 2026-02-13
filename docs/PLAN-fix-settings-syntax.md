# PLAN: Fix APIKeysSettingsView Syntax Errors

Restoring the correct view hierarchy in `APIKeysSettingsView.swift` after a corrupted edit.

## Phase 1: Context & Discovery
- **Issue**: Missing `Grid` container for `GridRow` and premature closing of `VStack` in the "Data Sources" section.
- **Root Cause**: An incorrect `replace_file_content` call that deleted the opening `Grid` but kept internal logic and an extra brace.

## Phase 2: Core Architecture

### View Hierarchy Restoration
- Wrap the "HigherGov Token" `GridRow` back into a `Grid`.
- Ensure the "USASpending.gov" text and following `Divider` are correctly nested within the main `VStack`.
- Balance all braces.

## Phase 3: Task Breakdown

### 1. APIKeysSettingsView [MODIFY]
- [ ] Re-implement the `Grid` container for the "Commercial & Historical" section.
- [ ] Fix the closing braces to ensure the section doesn't end prematurely.
- [ ] Correct the indentation for readability.

## Phase 4: Verification Plan

### Manual Verification
1. Attempt to build the project.
2. **Verify**: The "Expected declaration" and "Extraneous '}'" errors should be resolved.
3. **Verify UI**: Navigate to Settings -> API Keys and ensure the layout is correct (no missing dividers, correct alignment).

## Phase 5: Agent Assignments
| Agent | Role |
|-------|------|
| @orchestrator | Syntax & Bracing Fix |
| @frontend-specialist | Layout Verification |
