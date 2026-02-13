# 🧠 Brainstorm: Entity Intelligence & Knowledge Nexus

### Context
We need a centralized "Brain" for the GovCon AI. It needs to know **Who You Are** (Primary Entity), **Who You Work With** (Partners), and **What You've Done** (Past Proposals/Contracts). Crucially, this data lives everywhere: Local, Cloud (Drive/iCloud), and Enterprise (Teams).

---

### Option A: The "Local Vault" (Import & Index)
**Philosophy**: "Ingest everything, own the data."
We build aggressive "Connectors" that download documents from Teams/Drive/iCloud into the app's local Sandbox (or a managed folder), convert them to text, and index them into our SQLite Vector Store.

✅ **Pros:**
- **Speed**: RAG (Retrieval Augmented Generation) is instant as data is local.
- **Privacy**: No sending queries effectively to Google/Microsoft APIs during inference.
- **Offline**: Works 100% without internet once synced.

❌ **Cons:**
- **Storage Bloat**: Duplicating GBs of past performance files onto the user's Mac.
- **Staleness**: Requires constant synchronization to keep up with edits in Cloud.
- **Complexity**: Building OAuth sync engines for MS Graph and Google Drive APIs is heavy.

📊 **Effort:** High (Building Sync Engines is hard)

---

### Option B: The "Mac Native" (File Provider Integration)
**Philosophy**: "If Finder can see it, we can see it."
We rely on macOS `FileProvider` APIs. If the user has "Google Drive for Desktop" or "OneDrive" installed, those files appear in the file system. We simply allow the user to "Watch" those folders. We index the text content but don't move the files.

✅ **Pros:**
- **UX**: Feels magical. "Just point to my Google Drive folder."
- **Storage**: We only store the *Text Index* (MBs), not the PDFs (GBs).
- **Simplicity**: No complex OAuth flows for Drive/iCloud; we trust the OS permissions.

❌ **Cons:**
- **Teams Limitation**: Microsoft Teams files often live in SharePoint sites not synced to Desktop.
- **Permissions**: Requires strict `com.apple.security.files.user-selected.read-write` handling.

📊 **Effort:** Low (Leverages macOS architecture)

---

### Option C: The "Federated Agent" (Live API Search)
**Philosophy**: "Ask the source."
When the user asks "Do we have Navy experience?", the AI doesn't look at a local DB. It fires real-time API calls to Microsoft Graph Search (.search) and Google Drive API.

✅ **Pros:**
- **Freshness**: Always 100% up to date.
- **Zero Footprint**: No local storage usage.

❌ **Cons:**
- **Latency**: Searching external APIs + Local AI processing = slow responses.
- **Cost/Limits**: API rate limits on Graph/Google.
- **Privacy**: Search terms leave the device.

📊 **Effort:** Medium

---

## 💡 Recommendation

**Option B (Mac Native) + targeted APIs.**

1.  **Core Strategy**: Use **Option B** for Google Drive, iCloud, and Local Storage. If the user has the folder on their Mac, we index it via `NSFileCoordinator`. This implies we don't build "Connectors", we build "Watchers".
2.  **The Exception**: Use **Option A (Lite)** for **Microsoft Teams/SharePoint**. Since Teams data is often isolated, we build a specific "Teams Connector" that imports *only* finalized contracts/proposals into the Knowledge Base, rather than syncing everything.

**Entity Data Model:**
We should create a new `Entity` model that is linked to these documents.
- `Primary Entity` (You) -> linked to "Corporate Capability Statement" docs.
- `Partner Entity` (Them) -> linked to "Teaming Agreements" & "Their Past Performance" docs.
