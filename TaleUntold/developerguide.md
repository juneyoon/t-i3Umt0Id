# TaleUntold Developer Guide (Implementation Spec)

This document defines implementation requirements for the MVP. It converts product and UX direction into concrete engineering contracts.

Source context:
- `designguide.md` (product and architecture direction)
- `uxguide.md` (experience and flow requirements)

---

## 1. MVP Scope

### In scope
- On-device journaling with AI-assisted prompts.
- Local-only storage using Core Data.
- Local vector retrieval over stored memories.
- Biometric gate for app access.
- Export to local PDF and Markdown.
- Airplane-mode operation for core flows.

### Out of scope
- Cloud sync or server storage.
- Multi-device sync.
- Social sharing inside app.
- Remote analytics containing user content.

---

## 2. Product Guarantees and Language Policy

### Technical guarantees we can safely make
- User content is stored locally on device.
- Core flows do not require network connectivity.
- AI inference for MVP runs on device.
- Sharing/export happens only when user explicitly triggers it.

### Claims we must avoid
- "Physically impossible" or absolute security claims.
- "Secure Enclave stores all data" (not accurate for Core Data files).
- Any statement implying zero risk under all threat models.

### Approved user-facing wording
- "Your entries are stored locally on this device."
- "Core experiences work without internet."
- "Only you can unlock the app when biometric lock is enabled."

---

## 3. Target Platform and Stack

- Language/UI: Swift 5.10+, SwiftUI.
- Minimum OS: iOS 17+.
- Persistence: Core Data (SQLite backing store).
- Vector math: Accelerate (`vDSP` cosine similarity).
- On-device LLM runtime: MLX-Swift (planned; current MVP uses hash-based `EmbeddingService` placeholder).
- Document export: PDFKit + native Markdown file write.
- Biometrics: LocalAuthentication.

---

## 4. High-Level Architecture

### Modules
- `AppShell`: lifecycle, dependency wiring, feature flags.
- `Vault`: auth gate (Face ID / Touch ID / passcode fallback).
- `Journal`: entry composer, save pipeline, attachment links.
- `Retrieval`: embedding search, ranking, relevance reason generation.
- `PromptEngine`: context assembly and LLM prompt generation.
- `LegacyExport`: narrative assembly and PDF/Markdown rendering.
- `Settings`: privacy copy, toggles, data management actions.

### Runtime pipeline
1. User creates/edits entry.
2. Entry persisted to Core Data.
3. Embedding job computes vector and stores in `MemoryEmbedding`.
4. Next prompt or discover query retrieves top relevant moments.
5. PromptEngine builds contextual prompt and asks local LLM.

---

## 5. Core Data Model (MVP Contract)

Use lightweight migration only for MVP v1. Add explicit `modelVersion` fields where noted.

### Entity: `LifeMoment`
- `id: UUID` (required, indexed)
- `createdAt: Date` (required, indexed)
- `updatedAt: Date` (required)
- `title: String?` (optional, max 120 chars)
- `content: String` (required)
- `inputMode: String` (required; values: `text`, `voice`)
- `sourceContext: String?` (optional short JSON string for prompt metadata)
- `isSoftDeleted: Bool` (required, default `false`)
- `embeddingVersion: Int16` (required, default `1`)

Relationships:
- to-one `embedding -> MemoryEmbedding` (optional during async indexing)
- to-many `tags -> Tag` (optional)
- to-many `mediaLinks -> MediaLink` (optional)

### Entity: `MemoryEmbedding`
- `id: UUID` (required)
- `vectorData: Data` (required; Float32 array bytes)
- `dimension: Int32` (required)
- `modelId: String` (required; example `embed-small-v1`)
- `createdAt: Date` (required)

### Entity: `Tag`
- `id: UUID` (required)
- `name: String` (required, indexed, lowercase normalized)

### Entity: `MediaLink`
- `id: UUID` (required)
- `assetLocalIdentifier: String` (required; PhotoKit local identifier)
- `kind: String` (required; `photo`, `video`, `audio`)
- `createdAt: Date` (required)

### Entity: `AppSetting`
- `key: String` (required, unique)
- `boolValue: Bool?`
- `stringValue: String?`
- `intValue: Int64?`
- `updatedAt: Date` (required)

Required keys:
- `biometric_lock_enabled`
- `offline_only_mode`
- `prompt_refresh_daily_limit`
- `last_model_warmup_at`
- `persona_mode_default` (values: `scenario_writer`, `diary_keeper`, `author`; raw value retained for backward compatibility, displayed as Memoir in UI)

---

## 6. Security and Privacy Implementation

### Data protection
- Configure persistent store with file protection:
  - `NSPersistentStoreFileProtectionKey = FileProtectionType.completeUntilFirstUserAuthentication`
- Store path under app container default location.
- Do not write user content to logs.

### App lock behavior
- If biometric lock enabled:
  - Require auth on cold start.
  - Require auth after background > 60 seconds.
- If biometric auth fails/cancelled:
  - Show locked state, no content previews.

### Privacy boundaries
- No network calls in Journal, Retrieval, PromptEngine, Export modules.
- Any future network-dependent feature must be behind explicit user opt-in and separate UI labeling.

---

## 7. Embedding and Retrieval Spec

### Embedding pipeline
- Trigger events:
  - New `LifeMoment`.
  - Content update > 30 characters changed.
- Queue:
  - Serial background queue to avoid memory spikes.
- Vector format:
  - Float32 little-endian array in `vectorData`.
  - Store `dimension` with each vector.

### Retrieval algorithm
- Input: query text or generated retrieval query.
- Steps:
  1. Embed query vector.
  2. Fetch candidate moments from last 24 months where `isDeleted == false` and embedding exists.
  3. Compute cosine similarity via Accelerate.
  4. Apply final score:
     - `final = 0.80 * similarity + 0.20 * recencyBoost`
  5. Return top `k=5`.
  6. If top score < `0.35`, return empty-state suggestion instead of weak matches.

### Relevance reason generation
- For each returned result, produce reason metadata:
  - `reasonType`: `theme`, `time`, `phrase_overlap`, or `mixed`
  - `reasonText`: short sentence, max 80 chars.

---

## 8. Prompt Engine Contract

### Inputs
- Current user intent (`daily_reflection`, `topic_explore`, `legacy_outline`).
- Top retrieval contexts (up to 5).
- Optional recent mood/theme tags.

### Output
- `primaryPrompt: String` (<= 220 chars)
- `optionalFollowUp: String?` (<= 180 chars)
- `safetyNotes: [String]` (internal only)

### Rules
- One primary prompt at a time.
- Tone: reflective, calm, non-judgmental.
- Do not fabricate personal facts.
- If no relevant context found, use neutral reflective prompt.

---

## 9. UX-to-Engineering Acceptance Criteria

### A. Onboarding and trust setup
- Shows local-first privacy explanation before first entry.
- Biometric setup is skippable but clearly recommended.
- User reaches first prompt in <= 4 taps.

### B. Daily reflection loop
- Open Home and see one prompt within 700 ms on warm start.
- Save confirmation appears within 200 ms of local commit.
- Follow-up prompt available without leaving composer.
- Prompt style changes correctly when persona mode changes.

### C. Retrieval/Discover
- Query returns result cards with timestamp and relevance reason.
- Tapping result opens full original entry in one tap.
- Empty state shown when confidence threshold not met.
- Suggested query chips reflect current persona mode.

### D. Legacy export
- User selects date range and theme.
- Preview generated locally.
- Export to `.pdf` and `.md` in Files sheet.
- Memoir mode defaults to chapter-oriented export structure.

### E. Vault
- Toggle biometric lock on/off.
- Displays clear privacy explanation.
- Contains "Technical details" section with concise implementation facts.

---

## 10. Performance Budgets (MVP)

- App cold launch to interactive: <= 2.5 s on iPhone 13.
- Warm launch to Home prompt visible: <= 700 ms.
- Save entry (no embedding): <= 120 ms p95.
- Background embedding for 300-word entry: <= 1.5 s p95.
- Discover query top-5 retrieval over 5k moments: <= 800 ms p95.
- Prompt generation first token: <= 2.0 s p95 on supported devices.

If budget is exceeded, ship fallback:
- retrieval-only suggestions when LLM latency exceeds threshold.

---

## 11. Error and Edge Case Handling

- Low storage:
  - Prevent export and new media links.
  - Allow text entry with warning until hard failure.
- Model unavailable or failed load:
  - Show deterministic fallback prompts (template-based).
- Embedding job failure:
  - Keep entry saved; mark for retry with exponential backoff.
- Photo permission denied:
  - Keep composer functional; show non-blocking CTA to settings.
- Biometric unavailable:
  - Hide toggle and explain requirement.
- Corrupted store:
  - Attempt one automatic recovery from backup copy; if failed, offer reset with explicit warning.

---

## 12. Telemetry (Privacy-Preserving)

Allowed metrics (no raw content, no embeddings, no photo metadata):
- onboarding completion (bool)
- prompt displayed count
- entry saved count
- retrieval query count + latency bucket
- export success/failure
- biometric enabled status (bool)

Storage:
- Local aggregate counters only for MVP.
- If remote telemetry is added later, separate consent gate is required.

---

## 13. Testing Requirements

### Unit tests
- Vector encode/decode roundtrip integrity.
- Cosine ranking deterministic order.
- Score threshold behavior.
- Prompt output length and null-handling constraints.

### Integration tests
- Create/edit entry -> embedding job -> discover retrieval.
- Biometric gate state transitions (mock LocalAuthentication).
- Export generation for Markdown and PDF.

### UI tests
- First-launch onboarding path.
- Daily entry completion path.
- Discover path with explanation labels.
- Vault toggle behavior.

### Offline tests
- Full core flow in airplane mode:
  - onboarding (post-install setup path),
  - write,
  - retrieve,
  - export.

### Accessibility tests
- Dynamic Type XL and AX sizes with no clipped primary actions.
- VoiceOver labels for prompt card, save state, and result reason.
- Contrast checks for status badges.

---

## 14. Delivery Plan

###1: Foundation
- Core Data schema, repository layer, migrations.
- Journal create/read/update.
- Save-state UX hooks.

### 2: Intelligence
- Embedding pipeline and retrieval ranking.
- Discover UI with relevance reason.
- PromptEngine v1 integration.

### 3.Trust and output
- Vault biometric lock.
- Export Markdown/PDF.
- Offline hardening and test pass.

Release gate:
- No P0/P1 defects in offline core flows.

---

---

## 10. v1.2 — Scenario Writer

### New Entities
See `schemadesign.md` § 7 for full entity definitions.

| Entity | Purpose |
|---|---|
| `ScriptProject` | Root project container; holds template kind, status, ordered scenes |
| `ScriptScene` | Scene within a project; holds ordered blocks (film/drama) or panels (webtoon) |
| `ScriptBlock` | Screenplay block (action/character/dialogue/parenthetical/note) for film and drama |
| `ScriptPanel` | Webtoon panel with description + dialogue |

### Template Kinds (`ScriptTemplateKind`)
| Value | Description |
|---|---|
| `webtoon` | Vertical panel-based script; uses `ScriptPanel` blocks |
| `film` | Standard screenplay format; uses `ScriptBlock` blocks |
| `drama` | TV episode structure; uses `ScriptBlock` blocks + episode/act numbering |

### Key Services Added
- `ScriptAutosaveCoordinator` — debounced autosave (5-second interval)
- `ScriptValidationService` — validates required fields before publish
- `ScriptFormatterService` — formats blocks for PDF/TXT/Fountain export
- `ClaritySuggestionService` — rule-based rewrite suggestions (filler removal, connector tightening)
- `SpeechToTextService` — AVFoundation + Speech framework real-time transcription

### Repository Layer
- `CoreDataScriptTemplateRepository` — persisted template CRUD via Core Data
- `InMemoryScriptTemplateRepository` — in-memory implementation for previews/testing
