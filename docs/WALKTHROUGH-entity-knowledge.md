# 🚀 GovCon AI - Feature Walkthrough
**Module**: Entity & Knowledge Intelligence (Phase 3 & 4)

This guide explains how to use the new **Smart Ingestion** and **Knowledge Base** features implemented in the macOS Native app.

---

## 1. The Magic Inbox (Smart Ingestion)
The "Front Door" for all your documents. Instead of deciding where a file goes, just drop it and let AI decide.

### How to use:
1.  **Drag & Drop**: Drag a PDF, Word Doc, or Text file from Finder anywhere onto the app window (or specifically the Sidebar).
2.  **View Inbox**: Click the **"Inbox"** tab in the sidebar. You'll see a badge if items are processed.
3.  **AI Analysis**: Click an item. The AI will tell you:
    *   **Type**: e.g., "Solicitation", "Teaming Agreement", "Contract".
    *   **Confidence**: How sure it is (e.g., 98%).
    *   **Action**: What it recommends (e.g., "Create Opportunity").
4.  **Metadata**: It extracts key fields like *Solicitation Number* or *Vendor Name* automatically.

> **Technical Note**: This runs locally using the `ClassificationService`. It reads the first 2000 characters and queries the `AIRouter`.

---

## 2. Entity Management
The "Who" of your government contracting universe.

### How to use:
1.  Navigate to **"Entities"** in the sidebar.
2.  Click **+ (Add)** to create a new profile.
3.  **Types**:
    *   **Partner**: Companies you team with.
    *   **Competitor**: Companies you bid against.
    *   **Agency**: Government customers (e.g., "NAVSEA").
4.  **Capabilities**: Paste their "Corporate Capability" text here. This will be used by the AI later to recommend partners for specific SOWs.

---

## 3. Knowledge Base Settings
The "Brain" that powers search.

### How to use:
1.  Navigate to **"Knowledge Base"** (under Settings).
2.  Click **"Connect Folder"**.
3.  Select a folder on your Mac. This works great with:
    *   📂 **Local Documents**
    *   ☁️ **Google Drive / iCloud Drive** (Synced to Desktop)
4.  **Indexing**: The app immediately scans the folder recursively.
    *   It counts valid files (.pdf, .docx, .txt).
    *   It indexes the text content into the **Full-Text Search (FTS5)** engine.
5.  **Zero Duplication**: The files stay where they are. We only store the "Search Index".

---

## What's Next?
Now that the data is in, the next logical step is to **Link** them:
- When an Inbox item is a "Teaming Agreement", adding a button to "Link to Partner Entity".
- When searching an Opportunity, AI can auto-suggest "Partners" based on their Capability text matching the SOW.
