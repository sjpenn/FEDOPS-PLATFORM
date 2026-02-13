# PLAN: Profile Section Implementation

This plan details the addition of a global "Profile" section in GovCon AI, providing unified access to user account details and deep intelligence on the selected primary entities (SOWs, contracts, and earnings).

## Overview
- **Objective**: Create a global entry point (Person Glyph) in the header that opens a comprehensive profile view.
- **Project Type**: Native SwiftUI (macOS)
- **Design Aesthetic**: Futuristic, OLED Dark Mode, Data-Dense.

## Success Criteria
- [ ] Person glyph in `ContentView` header successfully triggers the Profile view.
- [ ] Profile view displays both User Account info and Primary Entity intelligence.
- [ ] **User Account Management**: Users can edit their name, role, and email directly.
- [ ] **Entity Switching**: Toggle between 1-2 primary entities seamlessly.
- [ ] **Intel Freshness**: Displays "Last Sync" and provides a "Refresh Intelligence" trigger.
- [ ] **Security**: Global "Sign Out" button integrated into the profile view.
- [ ] Entity earnings are correctly aggregated from the `Contract` database.
- [ ] SOWs and contract details are accessible via an accordion or tabbed interface.

## Tech Stack
- **UI**: SwiftUI (macOS)
- **Data**: GRDB (SQLite), EntityManager, AuthService
- **Design**: OLED Dark Mode, Trust Blue, Glassmorphism elements.

## File Structure
- `GovConAI/Features/Profile/Views/`
    - `ProfileView.swift` (Main single-page view)
    - `UserAccountSection.swift` (Editable user details)
    - `EntitySwitcher.swift` (Toggle for primary entities)
    - `IntelligenceDepthView.swift` (Detail accordions for SOWs)
    - `EarningsSummaryView.swift` (Visual aggregation)

## Task Breakdown

### Phase 1: Data & Aggregation
| ID | Task | Agent | Skill |
|---|---|---|---|
| 1.1 | Implement `ProfileViewModel` to handle User Data editing and Entity switching. | `backend-specialist` | `clean-code` |
| 1.2 | Create Earnings Aggregator to sum `obligated_amount` across selected entity contracts. | `backend-specialist` | `database-design` |
| 1.3 | Add `refreshIntelligence` function to `ProfileViewModel` triggering `EntityIntelligenceService`. | `backend-specialist` | `api-patterns` |

### Phase 2: User Account UI
| ID | Task | Agent | Skill |
|---|---|---|---|
| 2.1 | Build `UserAccountSection` with editable fields and "Sign Out" action. | `frontend-specialist` | `frontend-design` |

### Phase 3: Entity Intelligence UI
| ID | Task | Agent | Skill |
|---|---|---|---|
| 3.1 | Build `EntitySwitcher` (Pill/Tab toggle) for switching active profile view. | `frontend-specialist` | `ui-ux-pro-max` |
| 3.2 | Create `IntelligenceDepthView` with accordions for Contracts and SOWs. | `frontend-specialist` | `web-design-guidelines` |
| 3.3 | Build `EarningsSummaryView` with high-impact data visualization. | `frontend-specialist` | `performance-profiling` |

### Phase 4: Integration
| ID | Task | Agent | Skill |
|---|---|---|---|
| 4.1 | Inject persistent "person.circle" glyph into `ContentView` toolbar. | `orchestrator` | `clean-code` |
| 4.2 | Orchestrate global `Sheet` or `HUD` overlay to present `ProfileView`. | `orchestrator` | `swiftui` |

## Phase X: Verification
- [ ] Verify data accuracy: Compare UI earnings with DB values.
- [ ] Audit UI against "Pro-Max" guidelines (no emojis, smooth transitions).
- [ ] Check accessibility (contrast, monospaced font readability).
- [ ] Build success check (`swift build`).

## ✅ PHASE X COMPLETE
- Status: PENDING
- Date: [TODO]
