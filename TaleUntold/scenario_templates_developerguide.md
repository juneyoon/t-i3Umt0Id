

# iOS Developer Guide

## Scenario Editor with Webtoon, Film, and Drama Templates

---

# 1. Product Goal

Provide a **fast, distraction-free scenario writing editor** where writers can easily create:

* Webtoon scripts
* Film screenplays
* TV drama scripts

Key UX goals:

* minimal typing friction
* clear writing structure
* fast navigation between sections
* safe autosave
* mobile-friendly editing

---

# 1.1 Competitive Points (Why This Wins)

This feature should compete by being a **mobile-first structured writing system**, not a reduced desktop clone.

Primary competitive points to preserve during implementation:

* **Guided flow over blank canvas:** step-by-step writing lowers first-draft friction vs generic note apps and full desktop screenplay tools.
* **Three script formats in one editor:** webtoon, film, and drama are first-class templates with shared navigation and storage.
* **Local-first trust model:** core writing and save/recovery flows work offline with no mandatory sign-in.
* **Fast recovery and continuity:** robust autosave + restore reduces loss anxiety on mobile interruptions.
* **Interoperable output:** PDF/TXT for sharing and Fountain for screenplay tooling compatibility.

Competitive non-goals for v1:

* Real-time multi-user collaboration
* Desktop-grade production scheduling/call-sheet tooling
* Cloud-first project sync as a requirement

---

# 2. Core UX Principles

### 1. Progressive Writing

Users should write **step by step** instead of seeing a huge blank page.

Example flow:

```
Template → Episode Info → Scene → Dialogue → Next Scene
```

---

### 2. Clear Navigation Controls

Every editor screen must show:

| Button    | Location     | Purpose                    |
| --------- | ------------ | -------------------------- |
| Back      | Top-left     | Return to previous section |
| Save      | Top-right    | Manual save                |
| Next      | Bottom-right | Move to next step          |
| Add Scene | Bottom       | Create new scene           |

---

### 3. Persistent Save

Support:

* Autosave every **5 seconds**
* Manual **Save button**
* Draft recovery

---

# 3. App Navigation Structure

```
Home
   ↓
Create Project
   ↓
Template Selection
   ├─ Webtoon
   ├─ Film
   └─ Drama
   ↓
Scenario Editor
   ↓
Preview / Export
```

---

# 4. Template Selection Screen

### UI Layout

```
Choose Template

[ Webtoon ]
Vertical scrolling panel script

[ Film ]
Standard screenplay format

[ Drama ]
TV episode structure
```

### SwiftUI Example

```swift
struct TemplateSelectionView: View {

    var body: some View {
        VStack(spacing: 20) {

            TemplateCard(title: "Webtoon")
            TemplateCard(title: "Film")
            TemplateCard(title: "Drama")

        }
        .navigationTitle("Choose Template")
    }
}
```

---

# 5. Scenario Editor Architecture

Each template loads **structured writing sections**.

Example model:

```
Project
 ├─ Metadata
 ├─ Characters
 ├─ Scenes
 │    ├─ SceneHeading
 │    ├─ Action
 │    └─ Dialogue
```

---

# 6. Editor Layout (Core UX)

### Top Navigation Bar

```
← Back           Scene 3            Save
```

### Writing Area

```
Scene Heading
[ INT. COFFEE SHOP – DAY ]

Action
[ Text Editor ]

Character
[ Name Field ]

Dialogue
[ Text Editor ]
```

### Bottom Navigation

```
Add Scene     Previous      Next
```

---

# 7. Webtoon Template Editor

Webtoon requires **panel-based writing**.

### Structure

```
Episode Info
Scene
Panel
Dialogue
```

### Editor Layout

```
Episode 3

Panel 1
Description:
[ text editor ]

Dialogue:
[ text editor ]

Add Panel
Next Scene
```

### Model

```swift
struct WebtoonPanel {
    var description: String
    var dialogue: String
}
```

---

# 8. Film Screenplay Template

Film scripts require **industry formatting**.

Sections:

```
Scene Heading
Action
Character
Dialogue
Parenthetical
```

### Editor UI

```
Scene Heading
[ INT. APARTMENT – NIGHT ]

Action
[ Emma sits alone ]

Character
[ EMMA ]

Dialogue
[ I can't believe this... ]
```

### Model

```swift
struct FilmScene {

    var heading: String
    var action: String
    var character: String
    var dialogue: String

}
```

---

# 9. Drama Template (TV Episode)

Drama requires **acts and scenes**.

Structure:

```
Episode
Act
Scene
Dialogue
```

### UI Layout

```
Episode 5

Act 2

Scene Heading
[ INT. POLICE STATION – NIGHT ]

Action
[ Maya studies evidence ]

Dialogue
```

---

# 10. Navigation UX

### Top Navigation

```
← Back      Scene Title      Save
```

Implementation:

```swift
.toolbar {

    ToolbarItem(placement: .navigationBarLeading) {
        Button("Back") { goBack() }
    }

    ToolbarItem(placement: .navigationBarTrailing) {
        Button("Save") { saveProject() }
    }
}
```

---

### Bottom Navigation

```
Previous Scene     Next Scene
```

Implementation

```swift
HStack {

    Button("Previous") {
        goPreviousScene()
    }

    Spacer()

    Button("Next") {
        goNextScene()
    }

}
.padding()
```

---

# 11. Add Scene UX

Large visible button.

```
+ Add Scene
```

Implementation

```swift
Button(action: addScene) {

    Label("Add Scene", systemImage: "plus")

}
```

---

# 12. Autosave System

Autosave interval:

```
every 5 seconds
or when user leaves screen
```

Implementation

```swift
Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { _ in
    saveDraft()
}
```

---

# 13. Preview Mode

Users should preview formatted scripts.

### Example

Film preview:

```
INT. APARTMENT – NIGHT

Emma sits at the desk.

EMMA
I can't believe this.
```

---

# 14. Export Features

Recommended formats:

| Format   | Use                    |
| -------- | ---------------------- |
| PDF      | Industry sharing       |
| TXT      | Simple export          |
| Fountain | Screenwriting standard |

---

# 15. User-Friendly Writing Features

Recommended features:

### Smart Formatting

Auto-detect:

```
INT. / EXT.
Character names
Dialogue blocks
```

---

### Keyboard Toolbar

Above keyboard:

```
Scene | Character | Dialogue | Action
```

Example

```swift
.toolbar {

    ToolbarItemGroup(placement: .keyboard) {

        Button("Scene") { insertSceneHeading() }
        Button("Dialogue") { insertDialogue() }

    }

}
```

---

# 16. Data Storage

Recommended:

```
CoreData
or
SQLite
```

Structure:

```
Project
Scene
Dialogue
Panel
```

---

# 17. Future Expansion

Advanced features:

* AI scene suggestions
* dialogue generator
* storyboard preview
* script collaboration
* export to production format

---

# 18. Recommended UX Flow (Summary)

```
Create Project
     ↓
Choose Template
     ↓
Write Episode Info
     ↓
Write Scenes
     ↓
Add Dialogue
     ↓
Preview
     ↓
Export
```

Navigation is always visible:

```
Back | Save | Next | Add Scene
```

---

# 19. Implementation Scope Decision (Locked)

To remove ambiguity and start implementation immediately, this guide locks scope as:

* **Feature Track Name:** Script Template Pack v1
* **Template Set:** Webtoon, Film, Drama
* **Primary Goal:** Structured script authoring and export

Relationship to existing Scenario Writer templates (AI Narrative / XR-VR / Transmedia / Simulation):

* Treat them as a **separate feature track** in the current app.
* Do **not** replace existing `ScenarioFormat` in v1 of this work.
* Introduce a new type for this feature: `ScriptTemplateKind`.

```swift
enum ScriptTemplateKind: String, Codable, CaseIterable {
    case webtoon
    case film
    case drama
}
```

---

# 20. Canonical Data Schema v1 (Implementation Contract)

## Storage Choice

For v1, use **Core Data only** (single source of truth). SQLite is implicit under Core Data.

## Entities

### ScriptProject

Required fields:

* `id: UUID` (primary key)
* `title: String` (default: "Untitled Project")
* `templateKind: String` (`webtoon|film|drama`)
* `status: String` (`draft|archived`)
* `createdAt: Date`
* `updatedAt: Date`
* `lastEditedSceneID: UUID?`
* `version: Int32` (default: 1)

Relations:

* `scenes: [ScriptScene]` (ordered)

### ScriptScene

Required fields:

* `id: UUID` (primary key)
* `projectID: UUID` (foreign key)
* `orderIndex: Int32` (0-based)
* `sceneHeading: String`
* `actNumber: Int16?` (drama only)
* `episodeNumber: Int16?` (webtoon/drama optional)
* `createdAt: Date`
* `updatedAt: Date`

Relations:

* `blocks: [ScriptBlock]` (ordered)
* `panels: [ScriptPanel]` (ordered, webtoon only)

### ScriptBlock

Required fields:

* `id: UUID` (primary key)
* `sceneID: UUID` (foreign key)
* `orderIndex: Int32`
* `kind: String` (`action|character|dialogue|parenthetical|note`)
* `text: String`
* `createdAt: Date`
* `updatedAt: Date`

### ScriptPanel

Required fields:

* `id: UUID` (primary key)
* `sceneID: UUID` (foreign key)
* `orderIndex: Int32`
* `descriptionText: String`
* `dialogueText: String`
* `createdAt: Date`
* `updatedAt: Date`

## Ordering and Constraints

* `orderIndex` must be unique within sibling scope.
* At least one `ScriptScene` per `ScriptProject` after first save.
* `ScriptPanel` exists only when `templateKind == webtoon`.
* Film export requires at least one non-empty block among `sceneHeading/action/dialogue`.

---

# 21. Repository Interfaces (Required)

```swift
protocol ScriptProjectRepository {
    func createProject(title: String, template: ScriptTemplateKind) throws -> ScriptProject
    func fetchProject(id: UUID) throws -> ScriptProject
    func updateProject(_ id: UUID, mutate: (inout ScriptProjectDTO) -> Void) throws
    func deleteProject(id: UUID) throws
}

protocol ScriptSceneRepository {
    func addScene(projectID: UUID) throws -> ScriptScene
    func moveScene(sceneID: UUID, to newIndex: Int) throws
    func updateScene(sceneID: UUID, mutate: (inout ScriptSceneDTO) -> Void) throws
    func deleteScene(sceneID: UUID) throws
}

protocol ScriptAutosaveRepository {
    func saveDraft(projectID: UUID) throws
    func recoverDraft(projectID: UUID) throws -> ScriptProjectDTO?
}
```

Implementation note:

* Repositories must run writes on a dedicated background context and merge to main context.

---

# 22. Autosave and Recovery State Machine

## Autosave Rules

* Trigger autosave when user input changes and remains idle for **2 seconds** (debounce).
* Force save every **30 seconds** while dirty.
* Force save on `scenePhase` transition to background/inactive.
* Manual Save always bypasses debounce.

## States

`idle -> dirty -> saving -> saved`

Error branch:

`saving -> failed(retryable)`

Retry policy:

* Up to 3 immediate retries (exponential backoff 250ms, 500ms, 1s)
* If still failed, show non-blocking banner and keep editor usable

## Recovery

On open:

* If unsynced draft timestamp is newer than last explicit save, prompt:
  * `Restore Draft`
  * `Discard Draft`

---

# 23. Navigation Contract (Per Screen)

## Template Selection

Visible controls:

* Top-left: `Back`
* Bottom: `Start Writing` (disabled until a template is selected)

## Editor Screen

Visible controls:

* Top-left: `Back`
* Top-right: `Save`
* Bottom-left: `Add Scene`
* Bottom-right: `Next`
* Bottom-center optional: `Previous`

Behavior:

* `Back` on dirty state prompts: `Save and Leave`, `Leave Without Saving`, `Cancel`.
* `Next` advances section focus first, then scene when section completes.

## Preview Screen

Visible controls:

* Top-left: `Back`
* Top-right: `Export`

---

# 24. Template-Specific Validation Rules

## Webtoon

* Each scene must have at least 1 panel.
* Each panel must have either `descriptionText` or `dialogueText` non-empty.

## Film

* Scene heading should match `INT.|EXT.` prefix pattern for warning-level lint.
* Character block should be uppercase for warning-level lint.

## Drama

* `actNumber` required.
* Episode-level scenes must be ordered and contiguous.

Validation severity levels:

* `error`: blocks export
* `warning`: export allowed

---

# 25. Preview and Export Specifications

## PDF

* Page size: A4 and US Letter options.
* Include title page with project title, template kind, export date.

## TXT

* UTF-8 plain text.
* Preserve scene order and block order exactly.

## Fountain

* Film template only in v1.
* Map heading/action/character/dialogue/parenthetical by Fountain syntax.
* Unsupported fields exported as comments prefixed with `#`.

## Export Naming

`{projectTitle}_{templateKind}_{yyyyMMdd_HHmm}.{ext}`

---

# 26. Definition of Done (Release Gate)

Feature is complete only if all are satisfied:

* Create, edit, reorder, and delete scenes works for all 3 templates.
* Autosave and manual save both persist and recover correctly.
* Validation panel shows errors/warnings with tappable field focus.
* Preview matches editor order and content.
* PDF/TXT export works for all templates.
* Fountain export works for film template.
* No data loss in force-quit recovery test.
* Accessibility baseline passes (VoiceOver labels, dynamic type at large sizes).

---

# 27. Test Matrix (Minimum)

## Unit Tests

* `ScriptProjectRepositoryTests`
* `ScriptSceneOrderingTests`
* `AutosaveDebounceTests`
* `TemplateValidationTests`
* `ExportFormatterTests`

## UI Tests

* Create project -> write scene -> background app -> reopen -> recover draft.
* Add 20 scenes and verify navigation and ordering.
* Export flows for PDF/TXT/Fountain.

## Regression Tests

* Existing Scenario Writer (AI Narrative/XR-VR/Transmedia/Simulation) remains unaffected.

---

# 28. Delivery Plan (Practical)

## Sprint 1

* Data model + repositories + template selection + basic editor shell

## Sprint 2

* Autosave/recovery + validation panel + scene ordering

## Sprint 3

* Preview + export + polish + test hardening

---

# 29. Backward Compatibility and Migration Contract

To protect current app behavior while adding Script Template Pack v1:

* Keep existing Scenario Writer tracks (AI Narrative / XR-VR / Transmedia / Simulation) untouched in routing, storage, and UI labels.
* New entities (`ScriptProject`, `ScriptScene`, `ScriptBlock`, `ScriptPanel`) must be additive in Core Data model migration.
* Use lightweight migration only for v1 and verify migration from the latest production model.
* If migration fails, app must not crash-loop; show recoverable error state and fallback to read-only legacy data mode.

Migration test minimum:

* Install previous build test fixture -> upgrade to new build -> verify legacy flows open normally.
* Create new script project post-upgrade -> restart app -> verify both legacy and new projects load.

---

# 30. Performance Budgets (Script Template Pack v1)

Budgets on iPhone 13 baseline (or equivalent):

* Template selection screen render: <= 400 ms on warm navigation.
* Open existing project to editable first field: <= 900 ms p95.
* Scene add action to focus-ready state: <= 120 ms p95.
* Autosave commit (dirty -> saved): <= 200 ms p95 for typical scene payload.
* Reorder scenes list (20 scenes): visual update <= 100 ms p95.
* Preview generation (20 scenes mixed content): <= 1.5 s p95.

Fallback behavior if budget is exceeded:

* Keep typing interactive and defer non-blocking work (preview formatting, lint recalculation, export precompute).

---

# 31. Privacy-Safe Product Metrics (Required)

Collect only non-content telemetry for implementation validation.

Allowed events (examples):

* `script_project_created` (template kind only)
* `script_scene_added` (count bucket only)
* `script_export_completed` (format only)
* `script_recovery_prompt_shown` / `script_recovery_restored`

Disallowed telemetry:

* Raw script text
* Scene headings/dialogue content
* Character names

Success metrics for competitive goals:

* Time to first completed scene (median)
* Draft recovery success rate after interrupted sessions
* Export completion rate by format

---

# 32. Localization and Accessibility Contract

Localization baseline for v1:

* All static UI labels in template selection/editor/preview/export must use localized string resources.
* Date/time in export metadata must follow device locale.

Accessibility baseline (must pass before release):

* VoiceOver labels for all navigation and structural buttons (`Back`, `Save`, `Add Scene`, `Next`, `Export`).
* Dynamic Type support up to accessibility sizes without control overlap or hidden primary actions.
* Minimum tap target size 44x44 pt for actionable controls.

---

# 33. Implementation Kickoff Checklist (Pre-Coding Gate)

Do not start feature coding until all are confirmed:

* Core Data schema file updated with additive entities and relations.
* Repository protocols mapped to concrete files/modules.
* Autosave state machine events mapped to iOS lifecycle hooks.
* Validation severity model (`error`/`warning`) wired into UI contract.
* Export formatter API boundaries defined for PDF/TXT/Fountain.
* Unit/UI test skeletons created for section 27 matrix.
* Privacy-safe telemetry events reviewed against section 31 constraints.

---

# 34. Engineering Task Breakdown (Execution-Ready)

Use this sequence as the working implementation backlog.

## Track A: Foundations

* Add `ScriptTemplateKind` model and template-specific enums.
* Add script DTOs (`ScriptProjectDTO`, `ScriptSceneDTO`, `ScriptBlockDTO`, `ScriptPanelDTO`).
* Add repository protocols (`ScriptProjectRepository`, `ScriptSceneRepository`, `ScriptAutosaveRepository`).
* Add initial in-memory repository for fast UI prototyping and tests.

## Track B: Persistence

* Add Core Data entities for Script Template Pack v1.
* Implement Core Data-backed script repositories with background context writes.
* Implement ordering invariants for scenes/blocks/panels.
* Implement migration verification tests from latest production model.

## Track C: Editor UX

* Add script template selection flow (`Webtoon`, `Film`, `Drama`).
* Add editor shell with top/bottom navigation contracts.
* Implement scene add/reorder/delete flows.
* Implement template-specific section rendering (panel for webtoon, acts for drama, screenplay blocks for film).

## Track D: Autosave + Recovery

* Implement debounce autosave (2s idle).
* Implement periodic dirty-save (30s) and lifecycle save on background/inactive.
* Implement retry policy and non-blocking failure banner.
* Implement restore/discard prompt from unsynced draft comparison.

## Track E: Validation + Preview + Export

* Implement validation engine with `error` and `warning` severities.
* Implement validation panel with tappable focus jump.
* Implement preview renderer preserving order exactly.
* Implement export formatters: PDF/TXT (all templates), Fountain (film only).

## Track F: Quality Gate

* Add unit test suites listed in section 27.
* Add UI recovery and export flow tests.
* Add accessibility checks for dynamic type and VoiceOver labels.
* Verify performance budgets in section 30 on baseline device.

## Immediate Implementation Order (Start Here)

1. Track A fully
2. Track B repository skeletons
3. Track C template selection and editor shell
4. Track D autosave state machine
5. Track E preview/export
6. Track F hardening

---

# 35. Implementation Progress (March 2026)

Completed in code:

* Track A foundation types/DTOs/repository protocols
* Track B initial Core Data entities + Core Data repository implementation
* Track C template selection and editor shell integration from Home
* Track D autosave coordinator (debounce, periodic save, manual/lifecycle force save)
* Track E validation service + preview/export service + initial export options
* Track F unit tests for repository, validation, formatter, autosave, and persistence migration config
* Dirty-exit prompt flow (`Save and Leave`, `Leave Without Saving`, `Cancel`)
* Privacy-safe latency bucket telemetry hooks for key editor operations
* PDF export upgraded with title page metadata, selectable page size, and paginated body layout
* Dynamic-type resilience improvements in script editor/selection views (scroll-safe layout and scaled headers)
* Accessibility hardening pass across Script Template entry/editor controls (labels and hints)
* Telemetry histogram summary API for script latency buckets with approximate p95 bucket estimation

Partially complete (remaining hardening):

* Complete PDF format spec parity (fine typography rules and template-specific styling)
* Final VoiceOver audit on runtime states not covered by static labels (alerts/sheets/error banners)
* Capture real p95 measurements from telemetry summaries on representative scripted runs

---

# 29. Non-Goals (v1)

* Real-time collaboration
* AI-assisted generation
* Storyboard image generation
* Cross-device sync

These can be introduced in v2 after stable v1 release metrics.

