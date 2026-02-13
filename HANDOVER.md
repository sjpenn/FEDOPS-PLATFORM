# GovConAI - Project Handover Guide

## 🚀 Project Vision
GovConAI is an enterprise-grade, local-first Capture and Proposal Intelligence suite built for federal contractors. It leverages Apple Silicon (MLX) and Apple Vision (OCR) to provide high-speed, secure analysis of government solicitations without data leaving the machine.

## 🏗️ Architecture Stack
- **Platform**: macOS (Native Swift/SwiftUI)
- **Database**: SQLite (GRDB) for relational data, including a high-performance FTS5 search engine.
- **AI Intelligence**: 
    - **Native MLX**: 4-bit quantized Llama 3.1 8B for inference.
    - **Apple Vision**: OCR service for layout-aware document shredding.
- **Tenancy**: isolated DB-per-workspace model for strict data partitioning.
- **Sync**: File-based mirroring via iCloud Drive and Google Drive.
- **Export**: Native OpenXML engine for editable PPTX briefed decks.

## 📁 Key Modules
- **Intelligence**: Opportunity discovery (SAM.gov), legal risk monitoring, and partner sentiment analysis.
- **Growth**: Capture management, P-Win tracking, teaming matchmaking, and pricing scenarios.
- **Execution**: Project Hub, task delegation, and DCAA-compliant financial oversight.
- **Proposal**: forensic Section L/M shredding, Shipley-based AI drafting, and Red Team evaluator feedback.

## 🛠️ Developer Setup
1. **Requirements**: Xcode 15+, Apple Silicon Mac.
2. **Local AI**: The app will automatically prompt to download Llama 3 weights via the `ModelManager` on first launch.
3. **Database**: Managed via `DatabaseManager`. Migrations (v1-v46) are run automatically on app start or workspace switch.
4. **Environment**: If using SAM.gov/USAspending features, add your API Key in the settings panel.

## 📋 Security & Compliance
- **Local-First**: All AI inference and OCR happen on-device. No solicitation data is sent to external clouds.
- **DCAA Integrity**: Every financial rate adjustment is recorded in the immutable `FinanceAuditLog`.
- **RBAC**: Access levels are enforced via the `AccessControlService` (Admin, Manager, Writer, Reviewer).

## 🚀 Strategic Roadmap Summary
All 20 phases of the initial development plan are complete. This includes:
- Phase 12: OCR Shredding
- Phase 15: Teaming Portal
- Phase 16: AI Proposal Draftsman
- Phase 17: AI Red Team
- Phase 18: Enterprise Multi-Tenancy
- Phase 19/20: BI Export & Real-Time Monitoring

## 🚩 Maintenance Notes
- **Migrations**: When adding new features, use `DatabaseManager.registerMigration("vXX_name")`.
- **Sync Conflict**: The sync engine uses a "Latest Wins" reconciliation. Heavy concurrent edits in a shared workspace should be avoided to prevent file-level lock contention.
- **Model Quantization**: The MLX service is tuned for 4-bit weights to balance speed and quality on base-model M-series chips.

---
*Handover prepared by Antigravity on 2026-02-13*
