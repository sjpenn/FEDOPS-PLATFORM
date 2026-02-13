# PLAN: Data Sources Integration & deep Linking

Integration of real API clients and implementation of deep linking between Settings sections.

## Phase 1: Context & Discovery
- **Goal**: Transition from simulated sync to real API calls for SAM.gov and USASpending.
- **Deep Linking**: Enable "Manage Key" to switch the `SettingsView` selection to "keys".

## Phase 2: Core Architecture

### API Integration
- `DataSourceViewModel` will now instantiate `SAMClient` and `USASpendingClient` using keys from `SettingsManager.shared`.
- The `syncSource` method will be updated to call real fetch methods.

### Deep Linking
- `ExternalDataSourcesView` will accept a `@Binding var selection: String?`.
- `DataSourceRow`'s `onManage` closure will set `selection = "keys"`.

## Phase 3: Task Breakdown

### 1. Data Sources View [MODIFY]
- [ ] Add `@Binding var selection: String?` to `ExternalDataSourcesView`.
- [ ] Update `DataSourceRow` instantiation to pass `onManage: { selection = "keys" }`.
- [ ] Update `SettingsView` to pass `$selection` to `ExternalDataSourcesView`.

### 2. ViewModel & Clients [MODIFY]
- [ ] Update `DataSourceViewModel` to use `SettingsManager.shared`.
- [ ] Implement `syncSAM()` using `SAMClient`.
- [ ] Implement `syncUSASpending()` using `USASpendingClient`.
- [ ] Update `syncSource(id:)` to route to these specialized sync methods.

## Phase 4: Verification Plan

### Automated Tests
- [ ] Mock `URLSession` tests for `SAMClient` (if time permits/existing tests exist).

### Manual Verification
1. Navigate to Settings -> Data Sources.
2. Click "Manage Key" on a disconnected source.
3. **Verify**: The view switches to the "API Keys" section.
4. Go back to Data Sources.
5. Click "Sync Now" for SAM.gov (ensure an API key is present in settings or handle error state).
6. **Verify**: Pulse animation occurs, and record count updates with actual data (if network available) or stays simulated if no key.
7. Verify "Sync All" triggers sequential/parallel real-ish syncs.

## Phase 5: Agent Assignments
| Agent | Role |
|-------|------|
| @frontend-specialist | Deep Linking & UI Binding |
| @backend-specialist | API Integration & ViewModel Logic |
