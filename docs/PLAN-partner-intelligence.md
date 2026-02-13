# Plan - Teaming Portal & Partner Intelligence (Phase 15)

## Goal
Transform GovConAI into a strategic relationship management platform. Build a Partner CRM that aggregates data from SAM.gov and USAspending.gov, visualizes teaming relationships in a graph-style UI, and uses AI to analyze sentiment and reputation across the web.

## Technical Components

### 1. Partner CRM & Data Ingestion (`PartnerIntelService`)
- **Deep Gov-API Integration**:
    - **SAM.gov**: Fetch full registration data, socio-economic status, and exclusions.
    - **USAspending.gov**: Ingest full contract award history for local persistence.
- **Linked Entity Discovery**: Automatically identify and link Joint Ventures, Primes, and Subcontractors from award records.
- **Legal/Compliance Scan**: Integration with GAO Bid Protest Docket and SAM Exclusions to flag bans or legal actions.

### 2. Relationship Mapping UI (`EntityGraphView`)
- **Interactive Node Graph**: High-performance visual map of teaming networks (using SpriteKit or specialized SwiftUI components).
- **Clickable Nodes**: Drill down from a partner node to their full CRM profile.
- **Hierarchical Toggle**: Ability to switch between the 3D-style graph and a standard tree-style hierarchy.

### 3. AI Sentiment & Reputation Engine (`PartnerSentimentService`)
- **Dual-Mode Scan**:
    - **GovCon Focused**: High-signal analysis of professional forums, GovCon subreddits, and LinkedIn groups.
    - **Broad Sentiment**: General web crawls for brand reputation and news mentions.
- **Dynamic Ranking**: AI-calculated "Teaming Score" based on past performance, sentiment, and compliance.
- **Manual Override**: Allow users to explicitly adjust partner rankings based on internal experiences.

### 4. Teaming Matchmaker
- **Partner Suggestion**: AI recommends partners for specific solicitations (from Phase 12) based on NAICS codes, set-aside status, and past project synergy.

## Tasks

### Phase 1: CRM & Core API
- [ ] Implement `PartnerEntity` and `ContractAward` models with migration (`v42`).
- [ ] Build the USAspending/SAM.gov deep ingestion engine.
- [ ] Implement the Legal/Exclusion check background worker.

### Phase 2: Graph Visualization
- [ ] Develop the `EntityGraphView` using a force-directed layout.
- [ ] Implement the "Hierarchy/Graph" toggle mechanism.
- [ ] Build the interactive "Drill-down" partner profiles.

### Phase 3: AI Sentiment & Matchmaking
- [ ] Implement multi-thread web crawls for LinkedIn, Reddit, and GovCon forums.
- [ ] Build the MLX-backed sentiment analysis pipeline.
- [ ] Implement the Dynamic Ranking and Partner Scorecard UI.

## Verification Checklist
- [ ] Searching a partner by UEI/CAGE pulls full registration and award history from SAM/USAspending.
- [ ] The node graph correctly visualizes a known Prime/Sub relationship from award data.
- [ ] AI sentiment report correctly identifies polarized opinions on a specific contractor.
- [ ] Manual ranking changes persist and correctly re-sort the partner list.
