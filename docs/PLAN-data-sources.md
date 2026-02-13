# PLAN: Data Sources Health Dashboard

Implementation of a clean, professionally organized "Data Sources" screen following Apple Design Principles.

## Phase 1: Context & Discovery
- **Goal**: Transform the blank "Data Sources" screen into a live health dashboard.
- **Design Goal**: "Wow" factor with subtle pulse animations, SF Symbols, and interactive transitions.
- **Logic**: Per-source sync management and deep linking to API Keys for setup.

## Phase 2: Core Architecture

### Data Models
- Update `SettingsManager` to track source health (Last Sync, Status, Record Count).
- Create `DataSource` model to encapsulate source metadata.

### UI Components
- `DataSourceRow`: Individual source item with status pulse.
- `HealthIndicator`: Custom view for Green/Red/Syncing states.
- `ExternalDataSourcesView`: Main container view.

## Phase 3: Task Breakdown

### 1. Model & Service Layer
- [ ] Define `DataSource` struct in `Features/DataSources/Models/DataSource.swift`.
- [ ] Extend `SettingsManager` to store/load metadata for each source.
- [ ] Implement `DataSourceViewModel` to handle sync logic.

### 2. View Implementation [NEW]
- [ ] Create `ExternalDataSourcesView.swift` in `App/Settings/`.
- [ ] Implement `DataSourceRow` with Apple-style hover effects and animations.
- [ ] Add "Sync Now" button with rotation animation during activity.
- [ ] Add "Manage API Key" button that deep links to `APIKeysSettingsView`.

### 3. Integration
- [ ] Replace placeholder `Text` in `SettingsView.swift` with `ExternalDataSourcesView()`.
- [ ] Map existing clients (`SAMClient`, `GovWinClient`, etc.) to the dashboard items.

## Phase 4: Apple Design Polish
- **Animations**: 
    - Use `withAnimation(.spring())` for list item interactions.
    - SF Symbol `symbolEffect(.pulse)` for active sync/live status.
    - Staggered entrance for list rows on view appear.
- **Visuals**:
    - Secondary background colors for different status types.
    - Glassmorphic details for detail views if added later.

## Phase 5: Verification Plan

### Automated Tests
- [ ] Unit tests for `DataSourceViewModel` status transitions.
- [ ] Mock test for "Sync Now" trigger.

### Manual Verification
1. Navigate to Settings -> Data Sources.
2. Verify rows slide in gracefully.
3. Click "Sync Now" and observe the pulse animation.
4. Click "Manage API Key" on a source without a key (e.g., HigherGov) and verify it jumps to API Keys.
5. Verify health status updates from "Syncing" to "Live" (or "Error" if mocked/failed).

## Phase 6: Agent Assignments
| Agent | Role |
|-------|------|
| @frontend-specialist | UI Design & Components |
| @backend-specialist | Model & Sync Logic |
| @orchestrator | Integration & Final Polish |
