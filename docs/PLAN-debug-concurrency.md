# PLAN: Fix Concurrency and Lint Issues

Fixing `@MainActor` isolation issues in `DataSourceViewModel` and an unused variable in `MultidimensionalGraphView`.

## Phase 1: Context & Discovery
- **Issue 1**: `DataSourceViewModel` accesses `SettingsManager.shared` (which is `@MainActor`) from non-isolated methods or initializers.
- **Issue 2**: `MultidimensionalGraphView.swift` defines `center` but never uses it.

## Phase 2: Core Architecture

### Concurrency Fix
- Mark `DataSourceViewModel` with `@MainActor`. This ensures all its properties and methods are isolated to the main actor, which is appropriate for a ViewModel driving SwiftUI updates and interacting with other `@MainActor` services.

### Lint Fix
- Remove the unused `center` variable in `MultidimensionalGraphView.swift`.

## Phase 3: Task Breakdown

### 1. DataSourceViewModel [MODIFY]
- [ ] Add `@MainActor` to `DataSourceViewModel` class definition.
- [ ] Ensure all accesses to `SettingsManager` are now valid under the same isolation.

### 2. MultidimensionalGraphView [MODIFY]
- [ ] Remove line 8: `let center = CGPoint(x: geometry.size.width / 2, y: geometry.size.height / 2)`.

## Phase 4: Verification Plan

### Manual Verification
1. Open the project in Xcode (or rely on the user's report after the fix).
2. **Verify**: The concurrency errors in `DataSourceViewModel.swift` should disappear.
3. **Verify**: The lint warning in `MultidimensionalGraphView.swift` should be resolved.
4. **Verify**: The "Data Sources" screen still functions correctly (Syncing, Status updates).

## Phase 5: Agent Assignments
| Agent | Role |
|-------|------|
| @orchestrator | Concurrency & Logic Fix |
| @frontend-specialist | UI/Lint Fix |
