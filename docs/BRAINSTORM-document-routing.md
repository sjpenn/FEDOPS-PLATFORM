# 🧠 Brainstorm: Intelligent Document Routing

### Context
Users need to ingest various GovCon documents (SOWs, Contracts, Past Performance, Teaming Agreements) into the system. We need a way to identify what a document is and file it into the correct "Knowledge Bucket" (e.g., "This is an SOW for the Navy Opportunity" vs "This is a Generic Capability Statement").

---

### Option A: The "Mailroom" (Explicit Drop Zones)
**Philosophy**: "A place for everything."
We create a "Drag & Drop Dashboard" with clearly labeled drop targets:
- `[ Drop New Opportunities (PWS/SOW) Here ]`
- `[ Drop Signed Contracts Here ]`
- `[ Drop Partner Agreements Here ]`

✅ **Pros:**
- **Accuracy**: 100% correct filing because the user decides.
- **Simplicity**: No AI guessing games.
- **Speed**: No processing time needed for classification.

❌ **Cons:**
- **Cognitive Load**: User must categorize files manually.
- **Rigidity**: Hard to handle "hybrid" documents or unknown types.
- **Screen Real Estate**: Requires a dedicated "Dashboard" view just for dropping.

📊 **Effort:** Low

---

### Option B: The "Magic Inbox" (Local AI Classifier)
**Philosophy**: "Just drop it, we'll figure it out."
A single, global "Inbox" drop zone. When a file lands:
1.  **Extract**: Read first 2 pages of text.
2.  **Analyze**: Use Local MLX model (Zero-Shot Classification) to ask: "Is this a Solicitation, Contract, or Agreement?".
3.  **Propose**: App shows a "Review Queue" card: *"We think this is a **Navy SOW**. Create new Opportunity?"*
4.  **Confirm**: User clicks "Yes" or drags to correct bucket.

✅ **Pros:**
- **Magical UX**: "It just works."
- **Efficiency**: Batch drop 50 files, let AI tag them, review later.
- **Smart Data Extraction**: Can immediately extract "SolNumber" or "Vendor Name" during classification.

❌ **Cons:**
- **Input Latency**: MLX inference takes 1-3 seconds per doc.
- **Error Rate**: AI might confuse an SOW with a Teaming Agreement if language overlaps.

📊 **Effort:** High (Requires AI Classifier + 'Review Queue' UI)

---

### Option C: The "Context-Aware" Sidebar
**Philosophy**: "Where you drop it matters."
The sidebar is always visible.
- Drop on **"Opportunities"** tab -> It asks "Create new Opp?"
- Drop on **"Partners"** tab -> It asks "Add to which Partner?"
- Drop on **"Library"** tab -> It runs auto-classification.

✅ **Pros:**
- **Natural**: Leverages the navigation structure users already understand.
- **Flexible**: Allows both specific targeting (Sidebar drop) and general ingestion (Library drop).

❌ **Cons:**
- **Discoverability**: Users might not know they can drop on tabs.

📊 **Effort:** Medium

---

## 💡 Recommendation

**Option B (The Magic Inbox) with a "Review Stage".**

Since we are building an **AI Platform**, users expect intelligence.
1.  **Single Drop Zone**: A "Global Inbox" in the sidebar.
2.  **Local Classifier**: We use a very small, fast Local Model (e.g., `distilbert` or a quantized `Qwen-0.5B` via MLX) to classify the document type in the background.
3.  **Smart Suggestions**:
    *   If it detects "Solicitation Number" -> Suggest "New Opportunity".
    *   If it detects "Teaming Agreement" -> Suggest "Link to Entity".
    *   If it detects "Award Standard Form" -> Suggest "New Contract".

This aligns with our "GovCon AI" branding. We can perform this **locally** on the Neural Engine for free.
