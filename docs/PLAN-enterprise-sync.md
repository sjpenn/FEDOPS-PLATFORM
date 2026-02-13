# Plan - Enterprise Multi-Tenancy & Workspace Sync (Phase 18)

## Goal
Scale GovConAI from a personal tool to an enterprise collaboration suite. Implement isolated workspace databases for strict data partitioning, utilize iCloud/Google Drive for seamless cloud synchronization, and enforce Role-Based Access Control (RBAC) for professional capture teams.

## Technical Components

### 1. Isolated Workspace Architecture (`WorkspaceManager`)
- **DB-per-Workspace isolation**: Each "Capture Workspace" or "Client" will have its own encrypted `.db` file.
- **Dynamic Connection Switching**: The application will hot-swap the active `dbQueue` based on the selected workspace.
- **Migration Orchestration**: Automatic v1->vXX migration of all workspace databases upon selection.

### 2. Cloud-Native Synchronization (`CloudSyncService`)
- **iCloud Drive / Google Drive Watchers**: File-system based watchers that monitor workspace folders for `.db` and attachment changes.
- **Conflict Resolution**: Logic to handle concurrent edits using SQLite's built-in transaction integrity and timestamp-based "Latest Wins" for records.
- **Full Asset Sync**: Automating the synchronization of all extracted OCR text, AI analyses, and 50MB PDF attachments across the team.

### 3. Enterprise RBAC (`AccessControlService`)
- **Role Definitions**:
    - **Admin**: Full authority including user management, workspace deletion, and finance visibility.
    - **Capture Manager**: Can manage opportunities, teaming, and Red Team reviews.
    - **Proposal Writer**: Permission to draft and edit proposal sections.
    - **Executive Reviewer**: Read-only access + ability to trigger Red Team "Score" reviews.
- **Permission Enforcement**: View-level and Service-level guards that check the current session's role before allowing mutations.

### 4. Workspace Management UI
- **Workspace Switcher**: Top-level HUD for jumping between "Current Projects", "Archive", and "Remote Team Shares".
- **Sharing Dashboard**: A setup view to link a local folder to a specific iCloud/Google Drive "Capture Folder".

## Tasks

### Phase 1: Tenancy & DB Switching
- [ ] Implement `Workspace` and `Role` models with migration (`v45`).
- [ ] Build the `WorkspaceManager` for creating and switching isolated SQLite databases.
- [ ] Develop the RBAC permission enforcement decorator logic.

### Phase 2: Cloud Sync Integration
- [ ] Implement `CloudSyncService` using `NSFilePresenter` (iCloud) and local folder watchers.
- [ ] Build the asset synchronization logic for high-volume PDF attachments.
- [ ] Implement background DB reconciliation to handle incoming cloud updates.

### Phase 3: Collaborative UI
- [ ] Design and build the `WorkspaceSwitcher` and `WorkspaceSettingsView`.
- [ ] Integrate "Current Workspace" context into the main application Sidebar.
- [ ] Implement "Invite to Workspace" instructions for team members.

## Verification Checklist
- [ ] Creating a new workspace creates a fresh, isolated `.db` file in the tenant directory.
- [ ] Switching workspaces instantly updates the Sidebar and Dashboards with context-isolated data.
- [ ] A "Writer" role is successfully blocked from viewing sensitive "Finance Indirect Pools".
- [ ] Modifying a record on one "instance" (simulated via local file change) syncs to the other within 5 seconds via iCloud monitoring.
- [ ] All attachments from a shared opportunity are correctly appearing in the local `AttachmentManager` after sync.
