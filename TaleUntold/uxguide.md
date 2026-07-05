# Scenario Writer UX Guide

This guide defines the user experience for the Scenario Writer editor only.
It intentionally excludes other editors and modes.

---

## 1. UX North Star

Scenario Writer should feel like a **guided creative studio**:

- Structured enough to reduce blank-page friction.
- Flexible enough to preserve writer creativity.
- Transparent about what AI changed and why.
- Trustworthy on iOS with privacy-first behavior.

Primary promise:

> "You author the scenario. AI helps you move faster."

---

## 2. Product Scope

### In Scope

- Template-based scenario authoring.
- AI-assisted drafting, rewriting, and branching.
- Scenario validation and preview.
- Local-first workflow on iOS with optional cloud inference fallback.

### Out of Scope

- Diary-style journaling flows.
- Long-form chapter authoring outside scenario format.
- Multi-editor personalization systems.

---

## 3. Template System (Provided Types)

The editor provides exactly these four templates:

| Template Type | Primary Output | Technical Level |
| --- | --- | --- |
| **AI Narrative** | Logic flows and personality nodes | High (Logic/Coding-adjacent) |
| **XR/VR** | Spatial triggers and 360-degree dialogue | Medium (3D awareness) |
| **Transmedia** | Cross-platform lore bibles | Low (World-building focus) |
| **Simulation** | Branching correct/incorrect paths | High (Subject matter expertise) |

### Template UX Rules

- Template choice is mandatory before writing starts.
- Every template has required fields and optional creative fields.
- Required fields must be complete before publish.
- AI suggestions must remain template-compatible.

---

## 4. iOS AI-Library Strategy (Future Editor Direction)

Scenario Writer evolves into a future editor powered by iOS AI libraries.

### AI Execution Model

1. **On-device first (preferred):**
   - Use Apple Foundation Models where available for short-form assist actions.
   - Keep response latency low for rewrite/expand/summarize actions.
2. **Core ML support path:**
   - Use Core ML models for constrained generation or classification tasks.
   - Prioritize small/efficient models for memory-safe operation.
3. **Server fallback (optional):**
   - Use backend inference only for complex long-branch generation.
   - Must be explicit, opt-in, and clearly labeled in UI.

### UX Requirements for AI Transparency

- Every AI action includes source label:
  - "On-device AI"
  - "Cloud AI (opted-in)"
- AI-generated text is previewed before insertion.
- Users can accept per change, reject, or regenerate.
- Users can always edit manually after insertion.

### Privacy and Reliability UX

- Never block basic writing if AI is unavailable.
- If AI fails, show graceful fallback:
  - "AI assist unavailable. Continue writing manually."
- Never imply local processing when using cloud fallback.

---

## 5. Information Architecture (Scenario Writer Only)

Recommended navigation inside Scenario Writer:

- **Templates:** choose and configure scenario type.
- **Editor:** structured fields + rich writing canvas.
- **Branch Map:** visualize nodes and choices.
- **Validate:** quality checks and publish readiness.
- **Preview:** playable/readable scenario simulation.

Design rule:

- Any screen should allow return to active writing in one tap.

---

## 6. Primary User Flows

### Flow 1: Create New Scenario

Goal: produce a valid draft quickly with minimal friction.

1. User opens Scenario Writer.
2. User selects one of the 4 templates.
3. User fills required setup fields:
   - title
   - objective
   - audience/context
4. Editor loads template scaffold.
5. User writes first node.
6. AI proposes additional nodes/choices.
7. User reviews and accepts/rejects suggestions.
8. Validator confirms structural completeness.
9. User saves draft or moves to preview.

Success criteria:

- First valid draft created in under 10 minutes.
- User completes at least one branch path in first session.

### Flow 2: AI-Assisted Iteration

Goal: improve quality and speed without losing author control.

1. User selects a node, branch, or block.
2. User triggers AI action:
   - rewrite tone
   - add alternative path
   - tighten dialogue
   - expand conflict
3. AI returns versioned suggestion.
4. User compares with current content.
5. User accepts full, accepts partial, or rejects.
6. Validator reruns after accepted edits.

Success criteria:

- Users understand what changed.
- AI suggestions reduce rewrite time.

### Flow 3: Validate and Publish

Goal: ensure scenarios are complete and playable.

1. User opens Validate tab.
2. System checks for:
   - missing required fields
   - dead-end branches
   - unreachable nodes
   - template policy mismatches
3. User resolves issues from guided error list.
4. User previews scenario run-through.
5. User publishes/exports.

Success criteria:

- Validation errors are actionable and easy to fix.
- Publish requires zero critical errors.

### Flow 4: Legacy Freeform to Template Migration

Goal: convert old scenario drafts into structured templates.

1. User imports freeform content.
2. System proposes best-fit template.
3. Parser maps content into structured fields.
4. Unmapped fragments are surfaced in review panel.
5. User confirms mapping and finalizes.

Success criteria:

- Most content maps automatically.
- Users can fix remaining fragments quickly.

---

## 7. Screen-Level Requirements

### Templates Screen

- Show 4 template cards with:
  - description
  - technical level
  - best use cases
- Include "Start from template" primary action.
- Preserve recent template choice for quick restart.

### Editor Screen

- Split layout:
  - left: structured fields
  - right: writing canvas
- Required fields marked clearly.
- Save state always visible:
  - "Saving..."
  - "Saved locally on device."
- AI assist entry points placed near editable blocks.

### Branch Map Screen

- Node graph with clear start node.
- Choice edges labeled by decision/outcome.
- Tap node to open inline edit panel.
- Highlight dead ends and disconnected nodes visually.

### Validate Screen

- Group issues by severity:
  - Critical
  - Warning
  - Suggestion
- One-tap navigation from issue to exact field/node.
- Provide "Re-run validation" after changes.

### Preview Screen

- Allow interactive path simulation.
- Show current branch path and state.
- Support quick jump back to source node for fixes.

---

## 8. Interaction and Microcopy Standards

### Tone

- Clear, calm, and creator-respectful.
- Avoid jargon where not necessary.
- Be explicit when AI is guessing.

### Microcopy Examples

- "Choose a template to generate your first structure."
- "This suggestion is AI-generated. Review before applying."
- "2 critical issues must be fixed before publish."
- "Saved locally on this iPhone."

### Feedback Patterns

- Instant feedback for save and AI actions.
- Non-blocking toasts for success.
- Inline guidance for errors near affected fields.

---

## 9. Accessibility Requirements

- Full Dynamic Type support.
- High contrast compatibility.
- VoiceOver labels for all primary actions and nodes.
- Touch targets meet iOS minimum sizes.
- Do not rely on color alone for branch or error status.

---

## 10. Metrics for MVP

- Time to first valid scenario.
- Template completion rate by type.
- AI suggestion acceptance rate.
- Validation error rate per scenario.
- Publish completion rate.
- Drop-off step in create flow.
- Ratio of on-device AI vs cloud fallback usage.

---

## 11. MVP UX Checklist

- [ ] Scenario Writer is isolated as its own editor experience.
- [ ] Exactly 4 templates are available at launch.
- [ ] Template selection is required before editing.
- [ ] AI actions show source (on-device vs cloud).
- [ ] AI suggestions are review-first, not auto-applied.
- [ ] Validation blocks publish on critical errors.
- [ ] Preview supports branch simulation.
- [ ] Core writing works offline without AI.
- [ ] Save status is always visible and local-first.
- [ ] Accessibility standards pass for core flows.

---

## 12. Future Direction

Scenario Writer is the foundation for a next-generation iOS AI editor.
The roadmap should prioritize:

1. Better on-device AI quality for short-form generation.
2. Smarter branch consistency checks using local embeddings.
3. Faster node-level co-creation loops with transparent AI diffs.

Future expansion should build on this Scenario Writer foundation before introducing additional editor types.
