# Phase 7 Plan: Final Integration & Polish

## Goal
Finalize the ContractOS suite by implementing global search, aggregating all module metrics into a master dashboard, and polishing the UI shell for a premium enterprise feel.

## Proposed Changes

### 1. Global Search (`IntelligenceEngine`)
- **SearchService**: A new centralized service that performs FTS5 queries across:
    - `opportunity_fts` (Already exists)
    - `contract` (Need to add FTS or manual filtering)
    - `employee` (Labor category / Name)
    - `project` (Title / Status)
- **SearchView**:
    - A Modal or Command Palette (Cmd+K) interface.
    - Grouped results: "People", "Contracts", "Intelligence", "Files".
    - Direct "Jump to" navigation.

### 2. Executive Dashboard (Aggregation)
- **DashboardView Update**:
    - **Finance Hub**: Aggregated Burn Rate and Total Obligations.
    - **Operation Pulse**: Active Projects and Employee Utilization.
    - **Compliance Shield**: Open audit findings and critical clauses alerts.
    - **Market Intel**: Top agency win rates from InsightEngine.
- **Charts**: Use `Charts` framework for cumulative obligations and pipeline status.

### 3. UI Shell Refinement
- **Sidebar Polish**:
    - Category grouping (Legal, Ops, Finance, Intel).
    - Status badges for "Action Required" items.
- **Header/Footer**:
    - System health check (Ollama, DB, Network).
    - User/Entity profile switcher.

## Verification Plan

### Automated Verification
- Verify search query performance across large mock datasets.
- Ensure all dashboard metrics calculate correctly from real DB data.

### Manual Verification
- Test "Global Search" from any module.
- Audit the Dashboard for visual alignment and "Wow" factor.
