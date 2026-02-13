# Plan: Opportunity Attachment Management

Automatically download opportunity attachments, extract metadata using PDFKit, and index contents for local search and RAG by integrating with the `KnowledgeManager` subsystem.

## Proposed Changes

### Database & Schema
#### [MODIFY] [DatabaseManager.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Core/Database/DatabaseManager.swift)
- Add migration `v23_linkKnowledgeToOpportunity` to add `linkedOpportunityId` to `knowledgeSource` table.

#### [MODIFY] [KnowledgeSource.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Knowledge/Models/KnowledgeSource.swift)
- Add `linkedOpportunityId: String?` property.

---

### Logic & Services
#### [MODIFY] [DocumentParser.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/Ingestion/DocumentParser.swift)
- Enhance `parsePDF` to extract metadata:
    - Author
    - CreationDate
    - Filename (fallback if not provided)
- Return a structured result including text and metadata.

#### [MODIFY] [AttachmentManager.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Services/Ingestion/AttachmentManager.swift)
- Update `download` to automatically call `KnowledgeManager.shared.addSource` after a successful download.
- Ensure the source is tagged with the `opportunityId`.

#### [MODIFY] [KnowledgeManager.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Knowledge/Services/KnowledgeManager.swift)
- Update `addSource` to accept an optional `opportunityId`.
- Update indexing logic to handle metadata extracted by `DocumentParser`.

---

### UI / UX
#### [MODIFY] [OpportunityDetailView.swift](file:///Users/sjpenn/DEV-SITES/SWIFT/FEDOPSAI-GEDSIO/GovConAI/Features/Opportunities/Views/OpportunityDetailView.swift)
- Trigger `AttachmentManager.shared.downloadAll` when the view appears (automatic download requirement).
- Update `AttachmentRow` to display meta-information (e.g., "Downloaded on [Date]") and use the extracted filename if it differs from the URL slug.

## Verification Plan

### Automated Tests
- **Database Migration Test**: Verify table schema includes `linkedOpportunityId`.
- **Parser Test**: Create a mock PDF and verify that `DocumentParser` correctly extracts Author and Text.

### Manual Verification
1. Open an opportunity with attachments (e.g., the preview samples).
2. Observe `ProgressView` in attachments indicating automatic download start.
3. Once downloaded, use the "Knowledge Search" or "Find Evidence" feature.
4. Verify that terms found *only* in the attachment appear in the search results.
5. Check the document path (`~/.govconai/attachments`) to ensure files are stored as expected.
