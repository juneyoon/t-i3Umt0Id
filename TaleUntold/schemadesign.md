# TaleUntold — Core Data Schema Design

This document defines the complete Core Data model for the MVP. It is derived from:

- `designguide.md` (product architecture and security pillars)
- `uxguide.md` (experience flows and information architecture)
- `developerguide.md` (engineering contracts and performance budgets)

---

## 1. Design Principles

| Principle | Rationale |
|---|---|
| Local-only persistence | Zero-network architecture; all entities stored in a single SQLite-backed Core Data stack on device. |
| Lightweight migration only | MVP ships one model version; all future changes must be additive or use lightweight migration. |
| Version-gated upgrades | App startup validates schema/model compatibility before running retrieval or background jobs. |
| Async-safe embedding | `MemoryEmbedding` is optional on `LifeMoment` so entries save instantly while embedding runs in the background. |
| Soft delete | `isSoftDeleted` flag preserves data for undo/recovery without immediate physical removal. |
| Minimal relational depth | Flat entity graph keeps fetch performance within budget (< 800 ms over 5 k moments). |

---

## 2. Entity–Relationship Diagram (Textual)

```
┌──────────────┐       1 ── 0..1       ┌──────────────────┐
│  LifeMoment  │───────────────────────▶│ MemoryEmbedding  │
└──────┬───────┘                        └──────────────────┘
       │
       │ many ── many
       ├──────────────────────────────▶ Tag
       │
       │ one ── many
       ├──────────────────────────────▶ MediaLink
       │
       │ one ── many
       └──────────────────────────────▶ PromptRecord
```

Standalone entities (no relationships):

```
AppSetting          — key/value store for runtime configuration
TelemetryCounter    — privacy-preserving local aggregate metrics
```

---

## 3. Entity Definitions

### 3.1 LifeMoment

The primary journaling entity. One instance per user entry.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required, indexed, unique | Primary identifier. |
| `createdAt` | `Date` | Required, indexed | Used for timeline ordering and recency boost. |
| `updatedAt` | `Date` | Required | Tracks last edit; triggers re-embedding when content delta > 30 chars. |
| `title` | `String?` | Optional, max 120 chars | User-supplied or AI-suggested headline. |
| `content` | `String` | Required | Full entry body (text or voice transcript). |
| `inputMode` | `String` | Required; enum `text` \| `voice` | Distinguishes input source for UX and prompt context. |
| `sourceContext` | `String?` | Optional | Versioned JSON envelope storing prompt metadata that triggered this entry (for backward-compatible decoding). |
| `isSoftDeleted` | `Bool` | Required, default `false` | Soft-delete flag; excluded from retrieval queries. |
| `embeddingVersion` | `Int16` | Required, default `1` | Tracks which embedding model version was used; enables future re-indexing. |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule | Notes |
|---|---|---|---|---|
| `embedding` | `MemoryEmbedding` | To-one (optional) | Cascade | Created asynchronously after save. |
| `tags` | `Tag` | To-many (optional) | Nullify | Many-to-many via inverse. |
| `mediaLinks` | `MediaLink` | To-many (optional) | Cascade | Owned media references. |
| `promptRecords` | `PromptRecord` | To-many (optional) | Cascade | Prompts that produced or followed this entry. |

**Indexes:** compound index on (`createdAt`, `isSoftDeleted`) for retrieval candidate fetch.

---

### 3.2 MemoryEmbedding

Stores the vector representation of a single `LifeMoment`.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required, unique | |
| `vectorData` | `Data` | Required | Float32 little-endian byte array. Size = `dimension × 4` bytes. |
| `dimension` | `Int32` | Required | Vector length (e.g., 384 or 512). Stored per-row to support model migration. |
| `modelId` | `String` | Required | Identifier of the embedding model (e.g., `embed-small-v1`). |
| `createdAt` | `Date` | Required | Timestamp of embedding computation. |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule |
|---|---|---|---|
| `moment` | `LifeMoment` | To-one (required) | Deny |

**Usage:** Fetched in batch during retrieval; cosine similarity computed via `Accelerate/vDSP`.

---

### 3.3 Tag

Lightweight label entity for thematic grouping.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required, unique | |
| `name` | `String` | Required, indexed, unique | Lowercase-normalized. |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule |
|---|---|---|---|
| `moments` | `LifeMoment` | To-many | Nullify |

---

### 3.4 MediaLink

Reference to a local photo, video, or audio asset via PhotoKit.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required, unique | |
| `assetLocalIdentifier` | `String` | Required | `PHAsset.localIdentifier` from PhotoKit. |
| `kind` | `String` | Required; enum `photo` \| `video` \| `audio` | Asset type discriminator. |
| `createdAt` | `Date` | Required | When the link was created (not the asset's original date). |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule |
|---|---|---|---|
| `moment` | `LifeMoment` | To-one (required) | Nullify |

---

### 3.5 PromptRecord

Captures the AI-generated prompt and its outcome for feedback loops and deterministic fallback.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required, unique | |
| `intent` | `String` | Required; enum `daily_reflection` \| `topic_explore` \| `legacy_outline` | Maps to PromptEngine intent types. |
| `primaryPrompt` | `String` | Required, max 220 chars | The prompt shown to the user. |
| `followUpPrompt` | `String?` | Optional, max 180 chars | Optional deeper question. |
| `wasUsed` | `Bool` | Required, default `false` | `true` if the user wrote an entry in response. |
| `createdAt` | `Date` | Required, indexed | |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule |
|---|---|---|---|
| `moment` | `LifeMoment` | To-one (optional) | Nullify |

**Rationale:** Tracks prompt effectiveness for local telemetry (prompt displayed count, satisfaction) without storing user content in a separate analytics table.

---

### 3.6 AppSetting

Generic key/value store for runtime configuration.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `key` | `String` | Required, unique, indexed | Setting identifier. |
| `boolValue` | `Bool?` | Optional | |
| `stringValue` | `String?` | Optional | |
| `intValue` | `Int64?` | Optional | |
| `updatedAt` | `Date` | Required | Last modification timestamp. |

**Required keys at MVP launch**

| Key | Type Used | Default | Purpose |
|---|---|---|---|
| `biometric_lock_enabled` | `boolValue` | `false` | Vault lock toggle. |
| `offline_only_mode` | `boolValue` | `true` | Network feature gate (always `true` for MVP). |
| `prompt_refresh_daily_limit` | `intValue` | `10` | Max prompt refreshes per day. |
| `last_model_warmup_at` | `stringValue` | `nil` | ISO 8601 timestamp of last LLM warm-up. |
| `schema_version` | `intValue` | `1` | Core Data schema contract version expected by this app build. |
| `last_migrated_app_version` | `stringValue` | current build version | App version that last completed store migration successfully. |
| `active_embedding_model_id` | `stringValue` | `embed-small-v1` | Retrieval-compatible embedding model identifier. |
| `active_embedding_dimension` | `intValue` | `384` | Retrieval-compatible embedding vector dimension. |
| `active_embedding_version` | `intValue` | `1` | Retrieval-compatible embedding contract version. |
| `embedding_reindex_required` | `boolValue` | `false` | Upgrade flag; when `true`, retrieval must ignore stale embeddings until reindex completes. |

---

### 3.7 TelemetryCounter

Privacy-preserving local aggregate metrics. No raw content or embeddings.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `key` | `String` | Required, unique, indexed | Metric identifier. |
| `count` | `Int64` | Required, default `0` | Running total. |
| `lastIncrementedAt` | `Date` | Required | Timestamp of last increment. |

**Tracked metrics**

| Key | Incremented when |
|---|---|
| `onboarding_completed` | User finishes onboarding (capped at 1). |
| `prompt_displayed` | A prompt is shown on Home. |
| `entry_saved` | A `LifeMoment` is persisted. |
| `retrieval_query` | A Discover search is executed. |
| `export_success` | PDF or Markdown export completes. |
| `export_failure` | Export fails. |

---

## 4. Persistent Store Configuration

```swift
let description = NSPersistentStoreDescription(url: storeURL)

description.setOption(
    FileProtectionType.completeUntilFirstUserAuthentication as NSObject,
    forKey: NSPersistentStoreFileProtectionKey
)

description.shouldMigrateStoreAutomatically = true
description.shouldInferMappingModelAutomatically = true
```

- Store file lives under the default app container path.
- `completeUntilFirstUserAuthentication` balances security with background embedding job access.
- Automatic lightweight migration enabled for additive schema changes.

---

## 5. Fetch Request Patterns

### 5.1 Timeline (Moments tab)

```
LifeMoment where isDeleted == false
ORDER BY createdAt DESC
FETCH LIMIT 50 (paginated)
```

### 5.2 Retrieval candidates (Discover)

```
LifeMoment where isDeleted == false
  AND embedding != nil
  AND createdAt >= (now - 24 months)
  AND embedding.modelId == <active_embedding_model_id>
  AND embedding.dimension == <active_embedding_dimension>
  AND embeddingVersion == <active_embedding_version>
PREFETCH embedding
```

Post-fetch: assert query vector dimension equals `embedding.dimension` before similarity. Compute cosine similarity in-memory via `vDSP`, apply `0.80 × similarity + 0.20 × recencyBoost`, return top 5. Discard results below threshold `0.35`.

### 5.3 Tag filter

```
LifeMoment where isDeleted == false
  AND ANY tags.name == <normalized_tag>
ORDER BY createdAt DESC
```

### 5.4 Export range

```
LifeMoment where isDeleted == false
  AND createdAt >= <startDate>
  AND createdAt <= <endDate>
ORDER BY createdAt ASC
PREFETCH tags, mediaLinks
```

---

## 6. Background Embedding Pipeline

| Step | Detail |
|---|---|
| Trigger | New `LifeMoment` save or content edit with delta > 30 characters. |
| Queue | Serial `OperationQueue` (max 1 concurrent) to cap memory. |
| Process | 1. Embed content → Float32 array. 2. Wrap in `Data`. 3. Create or update `MemoryEmbedding` linked to the moment. |
| Failure | Entry remains saved; embedding marked for retry with exponential backoff (1 s, 2 s, 4 s … max 60 s). |
| Model tracking | `modelId` and `embeddingVersion` stored per embedding and per moment for future re-indexing. |

---

## 7. Data Integrity Rules

| Rule | Enforcement |
|---|---|
| `LifeMoment.content` must not be empty | Validate in repository layer before save. |
| `Tag.name` uniqueness | Core Data unique constraint + lowercase normalization before insert. |
| `AppSetting.key` uniqueness | Core Data unique constraint. |
| Cascade deletes | Deleting a `LifeMoment` cascades to its `MemoryEmbedding`, `MediaLink`, and `PromptRecord`. Tags are nullified (shared). |
| No orphan embeddings | `MemoryEmbedding` always requires a back-reference to `LifeMoment`; child→parent relation uses `Deny` and parent→child uses `Cascade`. |
| Embedding compatibility | Retrieval must use only rows matching active `modelId`, `dimension`, and `embeddingVersion`. |
| Upgrade guard | If `embedding_reindex_required == true`, suppress semantic retrieval until reindex finishes (timeline/edit/export remain available). |

---

## 8. Migration Strategy

### MVP (v1)

Single model version. No migration needed at launch.

### Post-MVP additions

All changes must qualify for **lightweight migration**:

- Adding new optional attributes.
- Adding new entities.
- Adding new relationships with optional cardinality.

Changes that require a **mapping model** (renaming attributes, changing types, removing required fields) are deferred until a dedicated migration sprint.

### Release-time migration checklist (required)

1. Bump `schema_version` when any model contract changes.
2. On startup, compare persisted `schema_version` and app-expected version.
3. Run automatic migration with lightweight inference.
4. If migration succeeds, update `last_migrated_app_version` and clear one-time upgrade flags.
5. If migration fails, do **not** continue with normal startup:
   - Keep existing store files untouched.
   - Log a local diagnostic event (no user content).
   - Present recovery UI: retry, export diagnostics, and restore from last local backup if available.

### Embedding model upgrade procedure

When embedding model, dimension, or similarity contract changes:

1. Update `active_embedding_model_id`, `active_embedding_dimension`, and active embedding version constant.
2. Set `embedding_reindex_required = true`.
3. Exclude incompatible embeddings from retrieval using fetch predicates.
4. Reindex in background batches; mark each row with new `modelId`/`dimension`/`embeddingVersion`.
5. Set `embedding_reindex_required = false` only when reindex completion reaches 100%.

### Non-lightweight changes policy

Any release requiring rename/type-change/removal of required fields must:

- Ship with an explicit mapping model and migration test fixtures from prior versions, or
- Be blocked from release.

---

## 9. Open Decisions

Items requiring final confirmation before implementation:

- Final embedding model identifier and vector dimension.
- Supported device matrix for local LLM quality/performance.
- Default reminder schedule and notification permission timing.
- PDF template style for MVP export.

---

## 7. v1.2 Scenario Writer Entities

Added in v1.2. These entities are independent of the journaling stack.

### 7.1 ScriptProject

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required | Primary identifier. |
| `title` | `String` | Required, default `"Untitled Project"` | User-supplied project title. |
| `templateKind` | `String` | Required; enum `webtoon` \| `film` \| `drama` | Determines editor structure and export format. |
| `status` | `String` | Required; enum `draft` \| `archived` | Project lifecycle state. |
| `createdAt` | `Date` | Required | Creation timestamp. |
| `updatedAt` | `Date` | Required | Last edit timestamp; updated by `ScriptAutosaveCoordinator`. |
| `lastEditedSceneID` | `UUID?` | Optional | Restores cursor position on reopen. |
| `version` | `Int32` | Required, default `1` | Schema version for migration safety. |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule |
|---|---|---|---|
| `scenes` | `ScriptScene` | One-to-many (ordered) | Cascade |

---

### 7.2 ScriptScene

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required | Primary identifier. |
| `projectID` | `UUID` | Required | Denormalized reference for fetch efficiency. |
| `orderIndex` | `Int32` | Required | Scene ordering within project. |
| `sceneHeading` | `String` | Required | Scene header text (e.g. "INT. CAFE - DAY"). |
| `actNumber` | `Int16?` | Optional | For film/drama multi-act structure. |
| `episodeNumber` | `Int16?` | Optional | For drama episode structure. |
| `createdAt` | `Date` | Required | |
| `updatedAt` | `Date` | Required | |

**Relationships**

| Relationship | Destination | Cardinality | Delete Rule | Notes |
|---|---|---|---|---|
| `project` | `ScriptProject` | Many-to-one | Nullify | |
| `blocks` | `ScriptBlock` | One-to-many (ordered) | Cascade | Film/drama dialogue blocks. |
| `panels` | `ScriptPanel` | One-to-many (ordered) | Cascade | Webtoon panel blocks. |

---

### 7.3 ScriptBlock

Used by **film** and **drama** templates for dialogue/action blocks.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required | |
| `sceneID` | `UUID` | Required | Denormalized scene reference. |
| `orderIndex` | `Int32` | Required | Block ordering within scene. |
| `kind` | `String` | Required; enum `action` \| `character` \| `dialogue` \| `parenthetical` \| `note` | Screenplay block type. |
| `text` | `String` | Required | Block content. |
| `createdAt` | `Date` | Required | |
| `updatedAt` | `Date` | Required | |

---

### 7.4 ScriptPanel

Used by **webtoon** template for panel-based layout.

| Attribute | Type | Constraints | Notes |
|---|---|---|---|
| `id` | `UUID` | Required | |
| `sceneID` | `UUID` | Required | Denormalized scene reference. |
| `orderIndex` | `Int32` | Required | Panel ordering within scene. |
| `descriptionText` | `String` | Required | Visual description of panel contents. |
| `dialogueText` | `String` | Required | Character dialogue in panel. |
| `createdAt` | `Date` | Required | |
| `updatedAt` | `Date` | Required | |
