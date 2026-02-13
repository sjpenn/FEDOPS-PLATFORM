# Plan - DCAA Finance & Portfolio Health (Phase 13)

## Goal
Implement advanced financial modeling optimized for federal cost-plus environments (DCAA compliance) and a corporate dashboard for portfolio-level visibility into burn rates and resource utilization.

## Technical Components

### 1. DCAA Financial Engine (`FinanceCoreService`)
- **Indirect Cost Pools**: Logic to automatically calculate and apply **Fringe, Overhead, and G&A** rates to direct base costs.
- **Forward-Pricing Models**: Predictive modeling for future fiscal years to support competitive "Price-to-Win" strategies.
- **Audit Logging**: Immutable tracking of rate adjustments and financial baselines.

### 2. Portfolio Health Analytics
- **Cross-Contract Burn Rates**: Aggregated visual monitoring of spending vs. budget/funding across the entire project portfolio.
- **Resource Utilization Engine**: High-level analysis of employee bandwidth based on task assignments (from Phase 11) and time entries.
- **Trend Analysis**: Visual indicators of pipeline velocity and contract performance trends.

### 3. Corporate Dashboard Enhancements
- **Visual Scorecards**: Interactive charts (Swift Charts) for:
    - Estimated vs. Actual Burn Rates.
    - Employee Capacity (Heatmaps).
    - Pipeline Value by Stage.

## Tasks

### Phase 1: Financial Modeling
- [ ] Implement `CostPool` data models and logic.
- [ ] Build the `ForwardPricingEngine` for multi-year cost projections.
- [ ] Add audit-ready labor rate tracking to `FinanceCore`.

### Phase 2: Portfolio Aggregation
- [ ] Create `PortfolioAnalyticsService` to aggregate data from all project modules.
- [ ] Implement Burn Rate calculation logic based on Funding vs. Actuals.
- [ ] Integrate Resource Utilization metrics from `ProjectHub` assignments.

### Phase 3: Executive Visuals
- [ ] Build `PortfolioHealthView` with high-level visual charts.
- [ ] Update Corporate Dashboard to include "Executive Scorecards".
- [ ] Implement drill-down capabilities from charts to specific contracts.

## Verification Checklist
- [ ] Indirect cost pools correctly apply G&A and Overhead to a sample CLIN.
- [ ] Portfolio dashboard displays aggregated burn rate across 3+ test projects.
- [ ] Resource utilization heatmap correctly reflects over-allocated employees.
- [ ] Financial audit log records every manual rate change with a timestamp.
