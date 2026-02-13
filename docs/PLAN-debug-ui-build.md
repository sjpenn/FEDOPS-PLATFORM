# PLAN: Fix Compiler Time-out and Compatibility

Resolving build issues in `ExternalDataSourcesView.swift` by simplifying expressions and adding availability checks for modern symbol effects.

## Phase 1: Context & Discovery
- **Issue 1**: `LazyVStack` + `ForEach` block is too complex for the Swift compiler.
- **Issue 2**: `.symbolEffect(.rotate, ...)` and `.pulse` require macOS 15.0+ but are used without checks.

## Phase 2: Core Architecture

### Expression Simplification
- Break up the `ForEach` content. Move the animation and transition logic into a separate helper or simplify the animation reference.

### Compatibility Wrapper
- Wrap `.symbolEffect` calls in `#if available(macOS 15.0, *)` or use an `@ViewBuilder` helper to provide fallbacks for macOS 14 and earlier.

## Phase 3: Task Breakdown

### 1. ExternalDataSourcesView [MODIFY]
- [ ] Simplify the `ForEach` loop by reducing the complexity of the animation and transition modifiers.
- [ ] Implement a `ConditionalSymbolEffect` wrapper or use inline `#available` checks for pulse and rotate effects.
- [ ] Ensure `DataSourceRow` handles its own animations where possible to reduce the parent's expression complexity.

## Phase 4: Verification Plan

### Manual Verification
1. Attempt to build the project.
2. **Verify**: The "compiler is unable to type-check" error should be resolved.
3. **Verify**: The codebase compiles for macOS versions earlier than 15.0 (if possible to test, or by confirming no unguarded modern APIs remain).
4. **Verify UI**: On macOS 15+, animations should still work. On older versions, the UI should stay functional without crashes.

## Phase 5: Agent Assignments
| Agent | Role |
|-------|------|
| @frontend-specialist | UI Simplification & Compatibility |
| @orchestrator | Final Verification |
