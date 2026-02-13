# Plan - AI Anomaly Detection & Executive Insights (Phase 14)

## Goal
Transform the GovConAI portfolio dashboard from a passive reporting tool into a proactive intelligence suite. Use MLX and native heuristics to detect spending/utilization anomalies and generate professional "White Paper" style executive narratives with corrective suggestions.

## Technical Components

### 1. Anomaly Detection Engine (`AnomalyDetectionService`)
- **Multi-Factor Logic**: Detects outliers based on:
    - **Budget Variance**: Actuals vs. Estimated CLIN/Task limits.
    - **Historical Smoothing**: Identify sudden spikes in daily burn rates compared to 30-day moving averages.
    - **Resource Efficiency**: Flag employees whose utilization deviates +/- 20% from project benchmarks.
- **Alert Generation**: Creates `InSightAlert` objects with severity levels (Critical, Warning, Optimization).

### 2. Executive Narrative Engine (`ExecutiveInsightService`)
- **MLX Narrative Generation**: Aggregates structured portfolio data (from Phase 13) and feeds it to MLX Llama-3 (local) using a "White Paper" persona.
- **Strategic Summaries**: Generates concise headers and detailed narratives covering Risks, Milestones, and Resource Velocity.
- **Corrective Suggestions**: AI-driven "What-If" logic suggesting reallocations or budget adjustments.

### 3. Insights UI/UX
- **Insight Center**: A dedicated view in Corporate Dashboard for active AI alerts.
- **White Paper Component**: A professional document viewer for the MLX-generated reports.
- **Actionable Buttons**: "Apply Suggestion" buttons for AI-recommended task/budget changes.

## Tasks

### Phase 1: Anomaly Infrastructure
- [ ] Implement `InsightAlert` models and persistence migration (`v41`).
- [ ] Build the `AnomalyDetectionService` background actor.
- [ ] Implement variance and trend analysis heuristics.

### Phase 2: MLX Executive Summarization
- [ ] Develop "White Paper" system prompts for MLX inference.
- [ ] Create `ExecutiveInsightService` to orchestrate data-to-narrative flow.
- [ ] Add "Actionable Suggestion" logic to LLM post-processing.

### Phase 3: AI Dashboard Integration
- [ ] Build `AIInsightView` component for the Corporate section.
- [ ] Implement the professional "Report Viewer" UI.
- [ ] Add "Proactive Alerts" to the primary Dashboard view.

## Verification Checklist
- [ ] System flags a simulated 50% budget overrun as a "Critical Anomaly".
- [ ] MLX correctly generates a multi-paragraph report in "White Paper" style.
- [ ] "Apply Suggestion" button correctly modifies a task assignment or budget field.
- [ ] All AI generated insights are stored locally and accessible offline.
