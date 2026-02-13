# AGENTS.md

This file provides guidance for coding agents working in this repository.

## Scope
- Applies to the entire repository unless a deeper `AGENTS.md` overrides it.

## Project Overview
- Primary language: Swift (Swift Package Manager project).
- Key manifests: `Package.swift`, `Package.resolved`.
- Notable folders:
  - `GovConAI/` (main source)
  - `Tests/` (test suite)
  - `docs/`, `design-system/`, `scripts/`, `data/`, `output/`

## Working Rules
- Make focused, minimal changes that directly solve the request.
- Preserve existing style and structure.
- Do not rename or move files unless needed.
- Do not delete user content without explicit instruction.
- Avoid destructive Git operations (`reset --hard`, `checkout --`, force pushes).
- If the workspace is dirty, do not revert unrelated changes.

## Commands
- Build:
  - `swift build`
- Test:
  - `swift test`
- Run (if executable target exists):
  - `swift run`

## Validation
- Run targeted checks first, then broader checks if needed.
- After code changes, run at least:
  - `swift build`
- Run `swift test` when behavior or public APIs changed.

## Editing Guidelines
- Prefer small, reviewable diffs.
- Keep comments concise and only where logic is non-obvious.
- Update docs when behavior, interfaces, or workflows change.
- Use ASCII unless the file already requires Unicode.

## Communication
- State what changed, why, and how it was validated.
- Include file paths when summarizing edits.
- Call out any assumptions or follow-up work explicitly.
