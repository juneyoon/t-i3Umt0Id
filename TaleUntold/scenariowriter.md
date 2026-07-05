# Scenario Writer Refactor: Template-Based Editor + iOS AI Feasibility

## Objective

Refactor the current freeform scenario writing experience into a template-based editor that:

1. Guides writers with structured building blocks.
2. Supports AI-assisted drafting and iteration.
3. Runs effectively on iOS using practical Apple-first and hybrid AI libraries.

This direction improves consistency, speeds up authoring, and makes scenario outputs easier to validate and render in-app.

## Why Move to a Template-Based Editor

The current writer model is flexible, but it creates uneven structure across scenarios. A template-first model solves this by making intent explicit.

### Benefits

- **Predictable output schema:** Easier to store, diff, validate, and render.
- **Faster onboarding:** New writers start with guided fields instead of blank pages.
- **Higher AI quality:** Prompting works better when context is structured.
- **Reusable patterns:** Teams can clone winning templates and adapt quickly.
- **Better analytics:** Completion rates and branch performance can be measured by template type.

## Editor Architecture (High-Level)

### Core Data Model

Each scenario should be built from these template primitives:

- `metadata`: title, audience, domain, difficulty, estimated duration.
- `context`: world/setup, constraints, tone, safety rules.
- `actors`: player role, NPC profiles, behavior bounds.
- `nodes`: narrative/interaction units with clear entry and exit criteria.
- `choices`: branching options with outcomes and scoring tags.
- `checks`: validation criteria (required fields, logical consistency).
- `assets`: optional media, references, and localization keys.

### Authoring Surfaces

- **Template picker:** choose scenario type and level (basic/pro).
- **Structured form + rich text blocks:** strict where needed, flexible where creative.
- **Branch map view:** visual navigation for node relationships.
- **AI assist panel:** generate, rewrite, shorten, expand, translate, and tone-shift.
- **Validation panel:** warns about missing links, dead ends, and policy conflicts.

## Template Catalog (v1.2 — Implemented)

The Scenario Writer ships with three template types, matching `ScriptTemplateKind` in code:

| Template Type | `ScriptTemplateKind` | Block Structure | Primary Output |
| --- | --- | --- | --- |
| **Webtoon** | `webtoon` | `ScriptPanel` (description + dialogue) | Vertical panel scripts |
| **Film** | `film` | `ScriptBlock` (action/character/dialogue/parenthetical/note) | Standard screenplay |
| **Drama** | `drama` | `ScriptBlock` + act/episode numbering | TV episode scripts |

> **Note:** Earlier design explored AI Narrative, XR/VR, Transmedia, and Simulation template types.
> For v1.2, the implemented scope is Webtoon, Film, and Drama. Advanced template types are deferred to a future version.

### Webtoon

Use for vertical scrolling comic/webtoon scripts.

- Block structure: `ScriptPanel` — each panel has a visual description and dialogue text.
- Scene container: `ScriptScene` with ordered panels.
- Export: PDF panel layout / plain text.

### Film

Use for standard Hollywood screenplay format.

- Block structure: `ScriptBlock` with kinds: `action`, `character`, `dialogue`, `parenthetical`, `note`.
- Scene container: `ScriptScene` with act number (optional).
- Export: PDF screenplay / Fountain format.

### Drama

Use for TV episode structure.

- Block structure: `ScriptBlock` (same kinds as Film).
- Scene container: `ScriptScene` with `actNumber` and `episodeNumber`.
- Export: PDF / Fountain.


## iOS AI Library Feasibility

Feasibility should be approached in three tiers: on-device first, then hybrid.

| Capability | iOS-Friendly Option | Feasibility | Notes |
| --- | --- | --- | --- |
| Text generation/rewrites | Apple Foundation Models (where available) | Medium-High | Best privacy/latency profile; feature availability depends on OS/device support. |
| On-device inference | Core ML + custom converted LLMs | Medium | Good for constrained assist tasks; requires careful model size and memory strategy. |
| Embeddings/search | On-device vector index + Core ML embeddings | Medium | Useful for template retrieval and memory snippets. |
| Speech-to-text drafting | Speech framework | High | Strong for voice-first authoring workflow. |
| Server-side fallback | OpenAI/Anthropic via backend | High | Highest quality for long-form generation; requires cost and privacy controls. |

### Recommended Implementation Strategy

1. **Default path:** lightweight on-device assist for rewrite/expand/summarize.
2. **Fallback path:** server model for heavy generation (long branches, deep consistency).
3. **Privacy mode:** user/team toggle to keep all drafting local where possible.
4. **Observability:** log prompt class and latency (not raw sensitive content by default).

## Updated User Flow for the New Scenario Editor

### Flow A: Create From Template

1. User opens Scenario Editor.
2. User selects template type (AI Narrative, Simulation, Transmedia, XR/VR).
3. App loads template scaffold with required and optional sections.
4. User fills key fields (goal, audience, constraints, actors).
5. AI suggests first-pass nodes and branches from structured inputs.
6. User edits content in split view (form + branch map).
7. Validator highlights missing links/required outcomes.
8. User previews run-through and exports/publishes.

### Flow B: Convert Existing Freeform Scenario

1. User imports legacy freeform content.
2. Parser attempts section mapping into template schema.
3. Unmapped content is placed in a review queue.
4. AI proposes normalized node/choice structure.
5. User confirms mapping and resolves conflicts.
6. Scenario saves in template-native format.

### Flow C: Rapid Iteration Loop

1. User selects node or branch.
2. User requests AI action (rewrite, tone shift, add alternative path, simplify).
3. AI returns change preview with diff.
4. User accepts/rejects each suggestion.
5. Validator reruns and updates quality score.

## Feasibility Assessment

### Product Feasibility: High

- Strong UX value from structure + AI speed gains.
- Clear reduction in authoring friction and editing cycles.

### Technical Feasibility: Medium-High

- Fully feasible on iOS with hybrid architecture.
- Purely on-device end-to-end generation is possible but quality-limited for complex scenarios.

### Delivery Risk Areas

- Template overconstraint can reduce creativity if fields are too rigid.
- Migration from freeform content may require iterative parser tuning.
- Token/cost and latency control needed for server-side heavy tasks.

## Implementation Roadmap (Suggested)

### Phase 1: Foundations

- Define canonical template schema (v1).
- Build template picker + structured editor + basic validator.
- Ship AI rewrite tools only (short-form assistance).

### Phase 2: Branch Intelligence

- Add branch map editing and consistency checks.
- Add AI branch generation with guarded prompts.
- Introduce freeform-to-template import pipeline.

### Phase 3: iOS Optimization + Team Scale

- Add on-device assist path where supported.
- Add collaboration/versioning and template analytics.
- Expand template marketplace/library for team reuse.

## Success Metrics

- Time to first playable scenario.
- Scenario completion rate in editor.
- Validation error count per scenario.
- AI suggestion acceptance rate.
- Publish rate and iteration cycle time.

---

This refactor should prioritize **AI Narrative** and **Simulation** templates first; they provide the strongest near-term product value and the clearest AI-assist ROI on iOS.

