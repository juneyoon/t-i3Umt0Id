# Entry Composer Keyboard + Media UX Guide

This guide defines the recommended input UX for the full-screen entry composer used by:

- `Diary Keeper`
- `Memoir`
- all `custom styles`

It focuses on one problem:

> users cannot reliably reach media actions when the keyboard is visible.

The current bottom-only `Photo Library` rail is not a stable interaction contract for writing flows.
If the keyboard is open, any essential insert action must remain reachable without forcing the user to dismiss the keyboard first.

---

## 1. UX Goal

The composer should feel closer to the iPhone Notes writing model, but better optimized for TaleUntold's most common action: inserting photos while writing.

Primary promise:

> While typing, users can still add photos, voice input, and complete writing actions without losing context.

Success means:

1. no critical action is hidden behind the keyboard,
2. the writing cursor remains stable after media insertion,
3. `Diary Keeper`, `Memoir`, and `custom styles` all share the same editor behavior,
4. the UI works one-handed on iPhone.

---

## 2. Core UX Problem

Today the media entry point is presented as a bottom rail below the writing area.
That creates a reachability failure:

1. user focuses the body field,
2. iOS keyboard stays on screen,
3. the lower media action becomes hard or impossible to access,
4. user must dismiss the keyboard to continue,
5. the writing flow is interrupted.

This is especially harmful in journaling because photo insertion is often part of the same thought sequence as text entry.

Design conclusion:

- do not place essential compose actions only below the editor body,
- do not require keyboard dismissal for photo insertion,
- do not solve this with style-specific exceptions.

---

## 3. Native Notes Reference

### What iPhone Notes does well

Apple Notes avoids hiding key writing actions under the keyboard.
When editing, useful actions are presented in keyboard-adjacent UI rather than in a bottom area that becomes obstructed.

Relevant patterns to preserve:

1. keyboard-aware action access,
2. interactive keyboard dismissal,
3. stable cursor position while editing,
4. low-friction insertion flow.

### Where TaleUntold should be better than Notes

Notes supports many generic actions, but TaleUntold has a clearer primary use case inside the composer:

- write a memory,
- attach a photo,
- continue writing immediately.

So the TaleUntold composer should be more direct than Notes:

1. `Photo Library` should be one tap away while typing,
2. the media tray should be optimized for storytelling actions instead of generic formatting tools,
3. the same interaction model should work across all non-AI writing styles.

---

## 4. North Star Interaction Model

Adopt a **keyboard-coupled composer bar** as the primary action surface.

### Baseline parity with AI Writer

The non-AI composer should mirror the existing `AIWriterComposerView` interaction contract for focus-driven keyboard actions.

That means:

1. any active text-input focus triggers an accessory surface above the keyboard,
2. this includes both:
   - title focus
   - body editor focus
3. the accessory surface is attached through the same screen-level keyboard-aware layout behavior,
4. only the action content changes:
   - `AI Writer` shows AI actions,
   - non-AI styles show media-first actions.

Design intent:

- reuse the same mental model users already learn in `AI Writer`,
- do not invent a second keyboard-action behavior for other styles,
- keep the visible difference limited to what the bar does, not how it appears.

### Rule

If any text input is focused, the primary compose actions must move to the top edge of the keyboard.

### Replace this

- bottom-only attachment rail below the editor

### With this

1. a persistent composer action bar above the keyboard,
2. an expandable insert tray anchored above that bar,
3. the same collapsed action bar pinned to the bottom safe area when the keyboard is hidden.

This creates one stable mental model:

- keyboard hidden -> action bar sits at bottom safe area,
- keyboard visible -> the same action bar docks above keyboard,
- expanded insert options always appear above the action bar, never behind the keyboard.

---

## 5. Recommended Screen Structure

Screen: `Entry Composer`
Trigger: create or edit a non-AI entry
Purpose: write text, insert media, and save without leaving the writing flow

### Layout

1. Top navigation
   - back / close
   - title
   - save or done
2. Entry header
   - optional title
   - context metadata if needed
3. Main writing area
   - full-height text editor
   - inline media rendering inside content
4. Composer action layer
   - collapsed action bar
   - optional expanded insert tray
5. Secondary status region
   - save state
   - warnings
   - AI or continuity info when relevant

### Key layout rule

The composer action layer is part of the editing system, not a footer.
It must follow focus state and keyboard state.

---

## 6. Component Spec

### A. Composer Action Bar

Position:

- above keyboard while any text input is focused,
- bottom safe area when keyboard is hidden.

Height:

- `50-56pt` recommended.

Contents from left to right:

1. `Add` or `+`
2. `Photo Library`
3. `Voice`
4. flexible spacer
5. `Dismiss Keyboard` or `Done`

Behavior:

- keep labels or icon+label for the first release,
- keep tap targets at minimum `44x44pt`,
- preserve the same order in all styles.

### B. Expanded Insert Tray

Trigger:

- tapping `Add`

Position:

- immediately above the composer action bar

Height:

- compact tray, recommended `56-120pt`

Contents:

1. `Photo Library`
2. `Take Photo` (future if supported)
3. `Recent Photos` preview chips (optional future enhancement)
4. `Insert Divider` or other story utilities only if proven useful

Behavior:

- tray expands upward, not from screen bottom behind keyboard,
- tray must not cover the text cursor area more than necessary,
- tapping outside closes tray but keeps keyboard active,
- choosing an action closes tray and returns focus to editor when possible.

### C. Inline Media Feedback

After insertion:

1. photo appears inline at the cursor position,
2. cursor lands below the inserted photo,
3. keyboard returns automatically if the picker temporarily dismissed it,
4. user can continue typing with no extra tap.

Optional supporting feedback:

- short non-blocking toast: `Photo added`
- recent attachment chip strip for undo/remove actions

---

## 7. State Behavior

### Default

- keyboard hidden
- action bar pinned to bottom safe area
- insert tray collapsed

### Writing

- title or body focused
- keyboard visible
- action bar docks above keyboard
- footer content that is not essential may compress or hide

### Insert Tray Open

- keyboard remains visible if possible
- action bar remains visible
- tray expands above action bar

### Photo Picker Return

- inserted image is visible inline
- editor restores focus
- cursor remains in logical continuation point

### Error / Permission Denied

- keep user in context
- show inline or lightweight alert copy:
  - `Allow photo access to insert from your library.`
- provide:
  - `Open Settings`
  - `Not now`

---

## 8. Interaction Rules

1. Essential writing actions must never live only below the keyboard.
2. Title focus and body focus must follow the same accessory-bar visibility contract.
3. The same action bar must appear in create and edit flows.
4. `Diary Keeper`, `Memoir`, and `custom styles` must share one composer contract.
5. Do not swap the entire bottom UI by style.
6. Do not require a user to dismiss the keyboard to open `Photo Library`.
7. Keep the body editor visually dominant; action chrome should stay compact.
8. Preserve `interactive` keyboard dismissal on the text editor.
9. After insert actions, restore focus to the body editor whenever possible.

---

## 9. Recommended Priority of Actions

For TaleUntold, the highest-frequency actions during active writing are:

1. continue typing,
2. add photo,
3. voice input,
4. dismiss keyboard,
5. save.

That means:

- `Photo Library` deserves first-class visibility,
- `Voice` can remain visible but secondary,
- low-frequency utilities should live behind the `Add` tray or overflow menu.

Do not overcrowd the primary bar with formatting actions unless future research proves they matter more than memory capture.

---

## 10. Accessibility Requirements

1. All controls meet minimum `44x44pt` tap size.
2. Dynamic Type must not truncate the only discoverable media action.
3. VoiceOver order should be:
   - title
   - body editor
   - action bar items
   - expanded tray items
4. Action labels must be explicit:
   - `Open photo library`
   - `Start voice input`
   - `Dismiss keyboard`
5. Do not rely on color alone for active tray or recording states.
6. The expanded tray must be dismissible without precision gestures.

---

## 11. Motion and Feedback

Animation should feel attached to the keyboard, not like a separate floating widget.

Recommended motion rules:

1. action bar follows keyboard timing curve,
2. insert tray expands in `180-220ms`,
3. avoid springy motion that competes with typing,
4. use opacity + short upward movement only.

Feedback rules:

1. use subtle haptics on successful media insertion,
2. use non-blocking status for successful actions,
3. use inline callouts for permission or failure states.

---

## 12. Implementation Guidance for Developer Handoff

### Design decision

Use a single keyboard-aware accessory surface for all non-AI composer modes.

### Preferred iOS behavior target

Match the feel of:

- keyboard toolbar / input accessory behavior,
- not a footer that happens to sit low on the screen.

### Product contract

The action bar should be treated as a shared component, for example:

- `ComposerAccessoryBar`
- `ComposerInsertTray`

The preferred behavior baseline is the existing `AIWriterComposerView` pattern:

1. combined input focus drives visibility,
2. this should map to an `isAnyInputFocused`-style rule that includes title and body focus,
3. the accessory surface is presented at the screen level above the keyboard,
4. non-AI modes replace AI buttons with:
   - `Photo Library`
   - `Add`
   - `Voice`
   - `Dismiss Keyboard` or `Done`

In other words:

- copy the `AI Writer` keyboard-attached presentation model,
- swap the action payload for non-AI writing tasks,
- remove reliance on the current body-bottom attachment rail as the primary entry point during typing.

Expected integration points:

- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`

### Non-goals

1. do not change AI Writer toolbar behavior in this scope,
2. do not introduce a separate Diary-only or Memoir-only layout,
3. do not move save state into a blocking modal,
4. do not make photo insertion a multi-screen workflow.

---

## 13. Acceptance Criteria

- [ ] While typing, users can open `Photo Library` without dismissing the keyboard.
- [ ] While editing the title, the same keyboard-attached action bar remains available.
- [ ] The same media insertion behavior exists in create and edit flows.
- [ ] `Diary Keeper`, `Memoir`, and `custom styles` use the same action bar pattern.
- [ ] No essential action is visually blocked by the keyboard.
- [ ] After selecting a photo, the editor returns users to the same writing context.
- [ ] VoiceOver can discover the media action surface in both collapsed and expanded states.
- [ ] The composer still feels calm and writing-first, not toolbar-heavy.

---

## 14. Final Recommendation

For TaleUntold, the best UX is **not** a permanently visible bottom menu.

The recommended model is:

1. compact action bar,
2. docked to keyboard while editing,
3. expandable insert tray above it,
4. direct `Photo Library` access,
5. shared behavior across all non-AI writing styles.

This is the safest path to a better-than-Notes journaling composer because it preserves the native writing feel while making photo insertion faster and more obvious for the app's actual use case.

---

## 15. Additional Issue: Remove Center Navigation Titles In New Entry

### Problem

In new-entry create flows, the centered navigation title currently shows labels such as:

- `New Entry`
- `AI Writer`
- other low-information screen titles

These titles are not important enough to earn persistent space in the top chrome.
When the user scrolls upward, the centered title can visually compete with the header content and make the screen feel layered or duplicated.

This is especially noticeable because the create flow already contains enough context from:

- the back affordance,
- the save action,
- the editor header and placeholder copy,
- the active writing experience itself.

### UX decision

For create flows, remove the centered navigation title entirely.

Do not replace it with another generic label.

Preferred result:

1. leading back or close control remains,
2. trailing save or done control remains,
3. center navigation title is empty,
4. the editor content becomes the only meaningful page title.

### Why this is better

1. reduces visual overlap when scrolling,
2. removes duplicate or low-value labeling,
3. makes the composer feel quieter and more immersive,
4. keeps attention on the actual title field and body content.

### Scope

Apply this removal rule to create flows, including:

- non-AI new entry flows
- `AI Writer` new entry flow

Edit screens may keep a contextual title if it provides meaningful orientation, but create screens should not show generic centered titles.

### Developer handoff note

In create flows, do not show centered navigation labels such as:

- `New Entry`
- `AI Writer`

The navigation bar should use action-only chrome for new-entry composition.

### Acceptance criteria

- [ ] New-entry composer screens do not show a centered navigation title.
- [ ] Scrolling the create screen does not produce a duplicated or competing top title effect.
- [ ] Back/close and save/done remain visible and usable.

---

## 16. Additional Issue: AI Writer Edit Must Not Fall Back To Media Editor

### Problem

There is a critical editor-contract inconsistency in the `AI Writer` flow:

1. user creates a new document in `AI Writer`,
2. saves the entry,
3. opens that same entry again through `Edit`,
4. the app loads an editor that contains `Photo Library` media actions instead of the expected AI action buttons.

This should be treated as a bug, not a design option.

If an entry was created under `AI Writer`, its edit experience must preserve the `AI Writer` editing contract.
Showing the media-first editor implies the app is falling back to the non-AI editor path or mixing two editor systems internally.

### UX decision

`AI Writer` entries must always reopen in an `AI Writer`-compatible editor.

That means:

1. the keyboard-attached bar should show AI actions,
2. the editor must not expose `Photo Library` as the primary accessory behavior for `AI Writer`,
3. edit flow must match the create flow interaction model for `AI Writer`.

### Why this is a serious issue

1. breaks user expectation after save,
2. makes the product feel internally inconsistent,
3. suggests style identity is being dropped or misrouted in edit mode,
4. hides the very features users chose `AI Writer` for.

### Required fix direction

The edit routing must respect persisted style identity for `AI Writer`.

Do not let an `AI Writer` entry fall through to the non-AI media editor contract.

Required behavior:

1. if the entry belongs to `AI Writer`, edit must show AI feature buttons,
2. if the entry belongs to a non-AI style, edit must show the media-first accessory bar,
3. create and edit must be contract-consistent within the same style.

### Developer handoff note

Treat this as a style-routing or editor-contract bug.

Likely failure modes to investigate:

1. `AI Writer` entries are being opened in a shared edit view that still renders the non-AI attachment rail,
2. persona and persisted style identity are drifting,
3. the screen is partially enabling AI toolbar logic while still keeping non-AI media controls visible.

Expected rule:

- `AI Writer` create -> `AI Writer` edit
- non-AI create -> non-AI edit

No cross-over between these editor contracts should be allowed.

### Acceptance criteria

- [ ] Editing a saved `AI Writer` entry shows AI feature buttons above the keyboard.
- [ ] Editing a saved `AI Writer` entry does not surface the non-AI `Photo Library` accessory pattern as the primary editor contract.
- [ ] `AI Writer` create and edit flows match each other in toolbar behavior.
- [ ] Non-AI styles continue using the media-first editor contract without regression.

---

## 17. Additional Issue: Back Button Must Work After Typing

### Problem

There is a navigation failure in the `AI Writer` edit flow:

1. user taps `Edit`,
2. types into the editor,
3. taps the back button,
4. the back action does not respond as expected.

This should be treated as a critical interaction bug.

If the user cannot leave the editor reliably after typing, the screen feels stuck and untrustworthy.
Typing must not break dismissal or back navigation behavior.

### UX decision

Back and close controls must remain functional in all editor states, including after text entry begins.

That includes:

1. before typing,
2. after typing,
3. while title is focused,
4. while body is focused,
5. with keyboard visible,
6. after opening and closing secondary UI such as custom instruction sheets or insert trays.

### Required fix direction

Do not patch only the single reported symptom.

Audit every back, close, and cancel path used by the writing flows.

Minimum scope to verify:

1. `AI Writer` new entry screen,
2. `AI Writer` edit screen,
3. non-AI new entry screen,
4. non-AI edit screen,
5. custom instruction sheet or secondary modal flows launched from the editor,
6. modal and full-screen presentation variants.

### Developer handoff note

Treat this as a navigation reliability audit, not a one-off button bug.

Investigate whether any of these are interfering with dismissal:

1. focus state changes,
2. keyboard visibility,
3. unsaved-change handling,
4. sheet vs full-screen presentation differences,
5. edit-mode state transitions after the first text mutation.

Expected rule:

- typing must never disable back navigation,
- keyboard presence must never trap the user inside the editor,
- all visible back or close controls must remain actionable.

### Acceptance criteria

- [ ] In `AI Writer` edit flow, back works before and after typing.
- [ ] Back/close works while the keyboard is visible.
- [ ] Title focus and body focus do not block dismissal.
- [ ] Secondary editor surfaces such as custom instruction sheets still dismiss correctly.
- [ ] The same reliability standard is verified across all create/edit editor variants.

---

## 18. Additional Issue: AI Writer Must Also Use Full-Screen Editor UX

### Problem

The editor presentation model is currently inconsistent across writing styles.

At the moment:

1. non-AI styles already use a full-screen writing/editing experience,
2. `AI Writer` still uses a sheet-style presentation in at least part of the create flow,
3. this makes the product feel like it has two different editor tiers.

This should be treated as a UX consistency issue, not a harmless implementation detail.

If all other styles already use full-screen composition, `AI Writer` should not remain visually and behaviorally separate unless there is a strong product reason.
Right now, that mismatch creates unnecessary inconsistency.

### UX decision

`AI Writer` should follow the same full-screen editor presentation contract as the other writing styles.

That means:

1. create flow should open full screen,
2. edit flow should also remain full screen,
3. top safe-area and navigation behavior should match the other editor experiences,
4. the difference between `AI Writer` and non-AI styles should come from toolbar/actions, not modal height or presentation style.

### Why this is better

1. creates one consistent writing destination across the app,
2. removes the visual impression that `AI Writer` is a temporary or secondary editor,
3. reduces presentation-specific bugs caused by sheet vs full-screen divergence,
4. makes the overall editor system easier to reason about and test.

### Required fix direction

Do not keep `AI Writer` on a sheet-only route while the other styles use full-screen presentation.

Required rule:

1. all primary writing flows should use a unified full-screen editor contract,
2. `AI Writer` keeps its own AI action set,
3. non-AI styles keep their media-first action set,
4. presentation style should be shared.

### Developer handoff note

Treat this as presentation-contract unification.

Expected rule:

- `AI Writer` create -> full screen
- `AI Writer` edit -> full screen
- non-AI create -> full screen
- non-AI edit -> full screen

Do not preserve the current difference where `AI Writer` feels modal while the other styles feel immersive.

### Acceptance criteria

- [ ] `AI Writer` create flow opens as a full-screen editor.
- [ ] `AI Writer` edit flow remains full screen and visually consistent with other styles.
- [ ] `AI Writer` keeps AI-specific actions while sharing the same full-screen presentation model.
- [ ] There is no remaining sheet-style primary editor experience for `AI Writer`.

---

## 19. Additional Issue: Users Need A Clear Way To Dismiss The Keyboard

### Problem

Users currently do not have a clear, reliable way to dismiss the keyboard from the writing screen.

This creates two UX problems:

1. users feel trapped inside the input state,
2. actions that become easier after keyboard dismissal are harder to reach than they should be.

This is especially important in a journaling editor because users frequently switch between:

- writing,
- reviewing what they wrote,
- inserting content,
- navigating back.

If the keyboard cannot be dismissed predictably, the entire editor feels heavier and less controllable.

### Notes app reference

Apple Notes does not require a special third-party keyboard library for this behavior.
This kind of UX is typically achieved with standard iOS text input behavior such as:

1. interactive keyboard dismissal while scrolling,
2. keyboard-adjacent controls,
3. clear dismissal affordances like `Done` or a keyboard-dismiss action.

So the issue is not "Notes uses a different keyboard library."
The issue is that TaleUntold currently does not expose a sufficiently obvious or reliable keyboard-dismiss affordance in the full writing flow.

### Current implementation observation

The app already attempts interactive dismissal behavior inside the text editor.
However, from the user's perspective, that is not enough.

If users cannot easily discover or trigger keyboard dismissal, the behavior is functionally missing even if a lower-level interactive mode exists.

### UX decision

The editor must provide at least one explicit, user-discoverable way to dismiss the keyboard.

Preferred rule:

1. keep interactive swipe-down dismissal on the text surface,
2. also provide a visible `Dismiss Keyboard` or `Done` action in the keyboard-attached accessory bar,
3. make this behavior consistent across create and edit flows.

### Required fix direction

Do not rely on hidden gesture knowledge alone.

Users should be able to dismiss the keyboard through:

1. direct gesture on the text area,
2. explicit accessory-bar action,
3. consistent behavior in all writing styles.

This is particularly important now that the accessory bar is becoming a primary surface for media and AI actions.

### Developer handoff note

Treat this as a keyboard affordance issue, not a keyboard library issue.

The expected UX contract is:

1. users can discover how to dismiss the keyboard without guessing,
2. dismissal works with title focus and body focus,
3. dismissal works in `AI Writer` and non-AI flows,
4. keyboard dismissal should never require leaving the editor screen.

### Acceptance criteria

- [ ] Users have a visible way to dismiss the keyboard from the editor.
- [ ] Interactive swipe-down dismissal still works where appropriate.
- [ ] A keyboard-dismiss action is available in the keyboard-attached accessory UI.
- [ ] Title/body focus and style type do not change the availability of keyboard dismissal.

---

## 20. Additional Issue: Safe Attachment Drawing And Fixed Feature Matrix By Style

### Problem

The composer currently needs a clearer, fixed definition of which tools are allowed for each writing style.

Without an explicit feature matrix:

1. users can see inconsistent tools between styles,
2. create and edit flows can drift apart,
3. engineering can accidentally expose unsupported features in the wrong style.

This is especially important now that image insertion, voice input, AI actions, and possible drawing support are all being discussed at the same time.

### UX decision

Each style must have an explicit and limited feature set.

The supported tools are:

| Style | Supported tools | Not supported |
| --- | --- | --- |
| `Diary Keeper` | `Image add` | `Voice`, `Drawing`, `AI feature buttons` |
| `custom styles` | `Image add` | `Voice`, `Drawing`, `AI feature buttons` |
| `AI Writer` | `AI feature buttons` | `Image add`, `Voice`, `Drawing` |
| `Memoir` | `Voice`, `Image add`, `Drawing` | `AI feature buttons` |

This matrix must be treated as product contract, not a temporary implementation preference.

### Safe technical recommendation for drawing

The safest currently feasible way to add drawing is **attachment-based drawing**, not a fully mixed freeform text-and-ink editor.

Recommended approach:

1. open a dedicated drawing surface using native iOS drawing technology such as `PencilKit`,
2. let the user create a sketch in that dedicated surface,
3. export the finished drawing as an image attachment,
4. insert it into the editor using the same attachment pipeline used for inline images,
5. keep the source local on device.

Do **not** attempt, in this scope, to build a Notes-style fully merged text-and-handwriting document model.

Why this is the safest choice:

1. it fits the current attachment-based editor architecture,
2. it avoids rewriting the text layout model,
3. it keeps create/edit behavior easier to keep consistent,
4. it lowers regression risk.

### Required feature behavior by style

#### `Diary Keeper`

- show image-add capability
- do not show voice input
- do not show drawing
- do not show AI feature buttons

#### `custom styles`

- show image-add capability
- do not show voice input
- do not show drawing
- do not show AI feature buttons

#### `AI Writer`

- show AI feature buttons
- do not show image-add capability
- do not show voice input
- do not show drawing

#### `Memoir`

- show voice input
- show image-add capability
- show drawing
- do not show AI feature buttons

### Create/Edit parity requirement

The same style must expose the same tool set in both create and edit flows.

This is mandatory.

Examples:

1. if `Memoir` create shows `Voice`, `Image add`, and `Drawing`, then `Memoir` edit must show the same three capabilities,
2. if `AI Writer` create shows AI feature buttons, then `AI Writer` edit must also show AI feature buttons,
3. if `Diary Keeper` create supports only image add, then `Diary Keeper` edit must also support only image add.

Create and edit may differ in surrounding navigation or save mechanics, but not in the core feature set exposed for the style.

### Developer handoff note

Use a single shared source of truth for feature availability by style.

Do not duplicate style capability rules separately in create and edit views.

Recommended implementation direction:

1. define a style-to-capability mapping in shared logic,
2. use that same mapping in create and edit entry points,
3. gate action bars and accessory items from the shared capability mapping,
4. gate drawing behind the safe attachment-based implementation only.

### Unit test requirement

Write unit tests to verify feature parity between create and edit flows for every supported style.

This is not optional.

Required test coverage:

1. `Diary Keeper` create/edit both expose image add only,
2. `custom styles` create/edit both expose image add only,
3. `AI Writer` create/edit both expose AI feature buttons only,
4. `Memoir` create/edit both expose voice, image add, and drawing,
5. unsupported tools are absent in each style.

Recommended test shape:

- add XCTest unit tests around the shared style capability mapping,
- add tests that assert create and edit consume the same capability contract,
- do not rely only on manual verification.

### Acceptance criteria

- [ ] Attachment-based drawing is the only drawing approach approved in this scope.
- [ ] `Diary Keeper` supports image add only in create and edit.
- [ ] `custom styles` support image add only in create and edit.
- [ ] `AI Writer` supports AI feature buttons only in create and edit.
- [ ] `Memoir` supports voice, image add, and drawing in create and edit.
- [ ] Unit tests verify create/edit feature parity for every style.

---

# 한국어 버전

이 문서는 다음 에디터에 적용되는 전체 화면 작성 UX 가이드를 한국어로 정리한 부록입니다.

- `Diary Keeper`
- `Memoir`
- 모든 `custom styles`

핵심 문제는 하나입니다.

> 키보드가 올라온 상태에서 사진 추가 같은 핵심 작성 액션에 안정적으로 접근할 수 있어야 한다.

현재처럼 본문 아래쪽에만 `Photo Library`가 있는 구조는 작성 흐름에 적합하지 않습니다. 키보드가 떠 있는 동안에도 핵심 삽입 액션은 사용 가능해야 하며, 사용자가 키보드를 일부러 내려야만 다음 동작을 할 수 있어서는 안 됩니다.

---

## 1. UX 목표

에디터는 iPhone 메모 앱처럼 자연스럽게 써지되, TaleUntold의 실제 사용 패턴인 "글 쓰기 -> 사진 넣기 -> 바로 이어 쓰기"에 더 최적화되어야 합니다.

핵심 약속:

> 사용자는 타이핑 중에도 사진 추가, 음성 입력, 저장 관련 액션을 잃지 않고 계속 작성할 수 있어야 한다.

성공 기준:

1. 키보드 때문에 핵심 액션이 가려지지 않는다.
2. 사진 삽입 후 커서 위치가 안정적으로 유지된다.
3. `Diary Keeper`, `Memoir`, `custom styles`가 같은 에디터 계약을 공유한다.
4. 아이폰에서 한 손 사용 기준으로도 흐름이 끊기지 않는다.

---

## 2. 핵심 UX 문제

현재 미디어 진입점은 본문 아래쪽의 하단 레일에 있습니다. 이 구조는 다음과 같은 접근성 실패를 만듭니다.

1. 사용자가 본문 필드에 포커스한다.
2. iOS 키보드가 화면 하단을 차지한다.
3. 하단 미디어 액션 접근이 어렵거나 불가능해진다.
4. 사용자는 키보드를 내려야 한다.
5. 작성 흐름이 끊긴다.

특히 저널링에서는 사진 첨부가 별도 단계가 아니라 생각 흐름의 일부이기 때문에 이 문제의 체감이 더 큽니다.

디자인 결론:

- 핵심 작성 액션을 본문 아래에만 두지 않는다.
- 사진 삽입을 위해 키보드 dismiss를 강제하지 않는다.
- 스타일별 예외 처리로 임시 해결하지 않는다.

---

## 3. iPhone 메모 앱 참고

### 메모 앱이 잘하는 점

Apple Notes는 중요한 작성 보조 액션을 키보드와 인접한 위치에 두고, 하단이 완전히 가려지는 구조에 의존하지 않습니다.

보존해야 할 패턴:

1. 키보드 인접 액션 접근
2. 인터랙티브 키보드 dismiss
3. 편집 중 안정적인 커서 위치
4. 빠른 삽입 흐름

### TaleUntold가 메모 앱보다 더 좋아야 하는 점

Notes는 범용 앱이지만, TaleUntold의 작성 흐름은 더 명확합니다.

- 기억을 쓴다
- 사진을 붙인다
- 바로 이어서 쓴다

따라서 TaleUntold는 더 직접적이어야 합니다.

1. 타이핑 중 `Photo Library`가 1탭 안에 있어야 한다.
2. 미디어 트레이는 범용 포맷팅 도구가 아니라 스토리 작성 보조 중심이어야 한다.
3. 같은 상호작용 모델이 모든 non-AI 스타일에 공통 적용되어야 한다.

---

## 4. 북극성 상호작용 모델

핵심 액션 표면은 **키보드와 함께 움직이는 composer bar**여야 합니다.

### AI Writer와의 기준선 일치

non-AI 에디터는 이미 존재하는 `AIWriterComposerView`의 포커스 기반 키보드 액션 계약을 기준선으로 삼아야 합니다.

의미하는 바:

1. 텍스트 입력 포커스가 있으면 accessory surface가 키보드 위에 나타난다.
2. 여기에는 다음이 모두 포함된다.
   - 제목 포커스
   - 본문 포커스
3. accessory surface는 화면 레벨의 keyboard-aware 레이아웃으로 붙는다.
4. 바뀌는 것은 액션 내용뿐이다.
   - `AI Writer`는 AI 액션을 보여준다.
   - non-AI 스타일은 미디어 중심 액션을 보여준다.

의도:

- 사용자가 이미 `AI Writer`에서 학습한 정신 모델을 재사용한다.
- 다른 스타일만의 별도 키보드 액션 규칙을 만들지 않는다.
- 보이는 차이는 "무엇을 하느냐"로 한정하고, "어떻게 뜨느냐"는 통일한다.

### 규칙

어떤 텍스트 입력이든 포커스되면, 주요 작성 액션은 키보드 상단으로 이동해야 합니다.

### 현재 구조를 대체할 방향

기존:

- 본문 아래에만 있는 attachment rail

대체:

1. 키보드 위에 붙는 persistent composer action bar
2. 그 위에 펼쳐지는 expandable insert tray
3. 키보드가 없을 때는 bottom safe area에 앉는 같은 액션 바

이렇게 하면 사용자 입장에서는 하나의 규칙만 이해하면 됩니다.

- 키보드 숨김 -> 하단 safe area의 액션 바
- 키보드 표시 -> 키보드 위로 이동한 같은 액션 바
- 추가 메뉴 확장 -> 액션 바 위로 펼쳐짐

---

## 5. 권장 화면 구조

화면: `Entry Composer`
진입: non-AI 엔트리 생성 또는 편집
목적: 작성 중 흐름을 끊지 않고 텍스트 입력, 사진 삽입, 저장 수행

레이아웃:

1. 상단 내비게이션
   - back / close
   - 제목
   - save / done
2. 엔트리 헤더
   - 선택적 제목
   - 필요 시 메타데이터
3. 메인 작성 영역
   - full-height 텍스트 에디터
   - 본문 안의 inline media 렌더링
4. composer action layer
   - collapsed action bar
   - expanded insert tray
5. 보조 상태 영역
   - 저장 상태
   - 경고
   - 필요 시 AI/continuity 관련 정보

핵심 규칙:

composer action layer는 footer가 아니라 작성 시스템의 일부입니다. 따라서 포커스 상태와 키보드 상태를 따라 움직여야 합니다.

---

## 6. 컴포넌트 명세

### A. Composer Action Bar

위치:

- 어떤 텍스트 입력이든 포커스되면 키보드 위
- 키보드가 없으면 bottom safe area

권장 높이:

- `50-56pt`

좌우 구성:

1. `Add` 또는 `+`
2. `Photo Library`
3. `Voice`
4. flexible spacer
5. `Dismiss Keyboard` 또는 `Done`

동작:

- 첫 릴리스에서는 아이콘만보다 아이콘+라벨을 우선 고려
- 탭 타깃 최소 `44x44pt`
- 모든 스타일에서 액션 순서를 유지

### B. Expanded Insert Tray

트리거:

- `Add` 탭

위치:

- composer action bar 바로 위

권장 높이:

- `56-120pt`

내용:

1. `Photo Library`
2. `Take Photo` (향후 지원 시)
3. `Recent Photos` shortcut (선택적 향후 확장)
4. 필요가 검증된 경우에만 기타 story utility

동작:

- 트레이는 위로 펼쳐져야 한다.
- 키보드 뒤에서 나타나면 안 된다.
- 바깥 영역 탭 시 트레이는 닫히되, 가능하면 키보드는 유지한다.
- 항목 선택 후에는 포커스를 에디터로 돌려준다.

### C. Inline Media Feedback

삽입 후:

1. 사진이 커서 위치에 inline 삽입된다.
2. 커서는 사진 아래로 이동한다.
3. picker가 키보드를 내렸다면 자동 복귀를 우선한다.
4. 사용자는 추가 탭 없이 계속 타이핑할 수 있어야 한다.

선택적 보조 피드백:

- `Photo added` 같은 짧은 토스트
- undo/remove용 attachment chip strip

---

## 7. 상태별 동작

### 기본 상태

- 키보드 숨김
- 액션 바는 bottom safe area에 위치
- insert tray는 닫힘

### 작성 중

- 제목 또는 본문 포커스
- 키보드 표시
- 액션 바는 키보드 위로 이동
- 비핵심 footer 정보는 축소되거나 숨을 수 있음

### Insert Tray Open

- 가능하면 키보드는 유지
- 액션 바는 계속 보임
- 트레이는 액션 바 위에서 펼쳐짐

### Photo Picker Return

- 삽입 이미지가 inline으로 보임
- 에디터 포커스 복원
- 커서는 논리적인 다음 입력 위치에 있음

### Error / Permission Denied

- 사용자를 현재 문맥 밖으로 밀어내지 않는다.
- 가벼운 에러 안내와 함께 복구 액션 제공
  - `Open Settings`
  - `Not now`

---

## 8. 상호작용 규칙

1. 핵심 작성 액션은 키보드 아래에만 존재하면 안 된다.
2. 제목 포커스와 본문 포커스는 같은 accessory-bar 표시 규칙을 따라야 한다.
3. 같은 액션 바가 create와 edit 양쪽에 존재해야 한다.
4. `Diary Keeper`, `Memoir`, `custom styles`는 하나의 composer contract를 공유해야 한다.
5. 스타일마다 하단 UI 전체를 갈아끼우는 방식은 피한다.
6. `Photo Library` 접근을 위해 키보드 dismiss를 요구하지 않는다.
7. 본문 작성 영역은 여전히 가장 중요하게 보여야 한다.
8. 텍스트 에디터의 interactive keyboard dismissal은 유지한다.
9. 삽입 액션 후에는 가능하면 본문 포커스를 복원한다.

---

## 9. 액션 우선순위

TaleUntold에서 실제로 자주 쓰일 액션 우선순위는 다음과 같습니다.

1. 계속 타이핑
2. 사진 추가
3. 음성 입력
4. 키보드 닫기
5. 저장

의미하는 바:

- `Photo Library`는 1급 액션이어야 한다.
- `Voice`는 보이되 한 단계 낮은 우선순위여도 된다.
- 저빈도 기능은 `Add` 트레이나 overflow에 넣는다.

---

## 10. 접근성 요구사항

1. 모든 컨트롤은 최소 `44x44pt`
2. Dynamic Type에서도 유일한 미디어 액션이 잘려서는 안 됨
3. VoiceOver 순서:
   - 제목
   - 본문 에디터
   - action bar
   - expanded tray
4. 라벨은 명확해야 함
   - `Open photo library`
   - `Start voice input`
   - `Dismiss keyboard`
5. 활성 상태 표현을 색상만으로 전달하지 않음
6. expanded tray는 정밀 제스처 없이 닫을 수 있어야 함

---

## 11. 모션과 피드백

애니메이션은 별도 떠다니는 위젯이 아니라 키보드에 붙어 움직이는 느낌이어야 합니다.

권장 규칙:

1. action bar는 키보드 애니메이션 타이밍을 따른다.
2. insert tray는 `180-220ms` 정도로 짧게 펼친다.
3. 타이핑을 방해하는 과한 spring motion은 피한다.
4. 짧은 upward move + opacity 정도로 충분하다.

피드백:

1. 사진 삽입 성공 시 가벼운 햅틱
2. 성공 메시지는 비차단 방식
3. 실패나 권한 이슈는 inline callout 우선

---

## 12. 개발 handoff 가이드

### 디자인 결정

non-AI composer 전반에는 하나의 keyboard-aware accessory surface를 사용합니다.

### iOS 동작 기준

느낌의 기준은 다음과 같습니다.

- keyboard toolbar / input accessory
- 화면 하단에 그냥 얹힌 footer가 아님

### 제품 계약

공유 컴포넌트 예시:

- `ComposerAccessoryBar`
- `ComposerInsertTray`

행동 기준은 기존 `AIWriterComposerView` 패턴입니다.

1. combined input focus가 visibility를 결정한다.
2. 이는 제목/본문 포커스를 모두 포함하는 `isAnyInputFocused` 규칙으로 대응된다.
3. accessory surface는 화면 레벨에서 키보드 위에 렌더된다.
4. non-AI 모드에서는 AI 버튼 대신 다음 액션을 쓴다.
   - `Photo Library`
   - `Add`
   - `Voice`
   - `Dismiss Keyboard` 또는 `Done`

즉:

- `AI Writer`의 키보드 부착형 presentation model을 복사하고
- non-AI에서는 action payload만 바꾸며
- 현재의 body-bottom attachment rail 의존은 제거한다.

예상 통합 지점:

- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`

비목표:

1. 이 범위에서 `AI Writer` toolbar behavior 자체를 바꾸는 것
2. Diary 전용 / Memoir 전용 레이아웃을 추가하는 것
3. 저장 상태를 blocking modal로 옮기는 것
4. 사진 삽입을 다단계 플로우로 만드는 것

---

## 13. 수용 기준

- [ ] 타이핑 중에도 `Photo Library`를 열 수 있다.
- [ ] 제목 편집 중에도 같은 keyboard-attached action bar가 유지된다.
- [ ] create와 edit 모두 동일한 미디어 삽입 계약을 사용한다.
- [ ] `Diary Keeper`, `Memoir`, `custom styles`가 같은 action bar 패턴을 사용한다.
- [ ] 키보드 때문에 핵심 액션이 가려지지 않는다.
- [ ] 사진 선택 후 사용자는 같은 작성 문맥으로 돌아온다.
- [ ] VoiceOver가 collapsed / expanded 상태 모두에서 미디어 액션 surface를 찾을 수 있다.
- [ ] 전체 composer는 여전히 writing-first 톤을 유지한다.

---

## 14. 최종 권고안

TaleUntold에서 가장 좋은 UX는 "항상 보이는 하단 고정 메뉴"가 아닙니다.

권장 모델:

1. compact action bar
2. 작성 중 키보드에 붙어 이동
3. 그 위에서 위로 펼쳐지는 insert tray
4. 직접 접근 가능한 `Photo Library`
5. 모든 non-AI 스타일에 공통 적용되는 행동 계약

이 방식은 iOS의 자연스러운 작성 감각을 유지하면서도, TaleUntold의 실제 사용 패턴인 기억 작성과 사진 삽입을 더 빠르고 명확하게 지원합니다.

---

## 15. 추가 이슈: 새 문서 작성 화면의 중앙 타이틀 제거

### 문제

새 엔트리 작성 플로우에서 다음과 같은 중앙 내비게이션 타이틀이 보일 수 있습니다.

- `New Entry`
- `AI Writer`
- 기타 정보 가치가 낮은 generic title

이 타이틀은 정보 가치에 비해 상단 chrome 공간을 차지하고, 사용자가 위로 스크롤할 때 헤더와 시각적으로 겹치거나 중복되는 느낌을 만듭니다.

### UX 결정

create flow에서는 중앙 내비게이션 타이틀을 제거합니다.

대체 generic label을 넣지 않습니다.

권장 결과:

1. 좌측 back / close 유지
2. 우측 save / done 유지
3. 중앙 타이틀은 비움
4. 실제 제목 필드와 본문이 화면의 유일한 의미 있는 타이틀 역할을 함

### 이게 더 좋은 이유

1. 스크롤 시 시각적 충돌을 줄임
2. 중복/저가치 라벨 제거
3. 작성 화면이 더 조용하고 몰입감 있게 느껴짐
4. 사용자의 시선을 실제 제목 필드와 내용으로 돌림

### 범위

다음 create flow에 적용:

- non-AI new entry
- `AI Writer` new entry

edit 화면은 문맥 제공 가치가 있다면 제목을 유지할 수 있지만, create 화면에는 generic centered title을 두지 않습니다.

### 개발 메모

create flow에서는 다음과 같은 중앙 타이틀을 보여주지 않습니다.

- `New Entry`
- `AI Writer`

새 문서 작성 네비게이션은 action-only chrome을 사용해야 합니다.

### 수용 기준

- [ ] 새 문서 작성 화면에는 중앙 내비게이션 타이틀이 없다.
- [ ] 스크롤 시 상단 제목이 겹쳐 보이거나 중복되는 느낌이 없다.
- [ ] back/close 와 save/done 은 그대로 사용 가능하다.

---

## 16. 추가 이슈: AI Writer 편집이 미디어 에디터로 fallback 되면 안 됨

### 문제

`AI Writer` 플로우에는 치명적인 에디터 계약 불일치가 있습니다.

1. 사용자가 `AI Writer`에서 새 문서를 생성한다.
2. 저장한다.
3. 같은 문서를 `Edit`로 다시 연다.
4. 그런데 AI 버튼이 아니라 `Photo Library` 중심 에디터가 열린다.

이건 디자인 선택지가 아니라 버그로 취급해야 합니다.

`AI Writer`로 생성된 엔트리는 편집 시에도 `AI Writer` 계약을 유지해야 합니다. 미디어 중심 에디터가 보인다는 것은 내부적으로 non-AI 편집 경로로 잘못 fallback 되거나, 두 에디터 시스템이 섞였다는 뜻입니다.

### UX 결정

`AI Writer` 엔트리는 언제나 `AI Writer` 호환 에디터로 다시 열려야 합니다.

의미:

1. 키보드 위 bar에는 AI 액션이 보여야 한다.
2. `AI Writer`에서 `Photo Library`가 주 액세서리 동작으로 노출되면 안 된다.
3. `AI Writer`의 create와 edit는 같은 상호작용 계약을 유지해야 한다.

### 왜 심각한가

1. 저장 후 사용자 기대를 깨뜨림
2. 제품이 내부적으로 불안정해 보임
3. 스타일 identity가 편집에서 사라졌다는 신호
4. 사용자가 `AI Writer`를 선택한 이유인 AI 기능이 가려짐

### 수정 방향

편집 라우팅은 저장된 `AI Writer` style identity를 존중해야 합니다.

다음이 필수입니다.

1. `AI Writer` 엔트리는 edit에서도 AI 버튼이 보여야 함
2. non-AI 엔트리는 media-first accessory bar를 보여야 함
3. 같은 스타일 안에서는 create/edit contract가 일치해야 함

### 개발 메모

이 이슈는 style-routing 또는 editor-contract bug로 다룹니다.

조사할 가능성:

1. `AI Writer` 엔트리가 shared edit view로 열리면서 non-AI attachment rail이 같이 렌더되고 있는지
2. persona와 persisted style identity가 어긋나는지
3. AI toolbar 조건은 일부 켜져 있는데 non-AI media control도 같이 남아 있는지

기대 규칙:

- `AI Writer` create -> `AI Writer` edit
- non-AI create -> non-AI edit

두 editor contract 사이의 cross-over는 허용되지 않습니다.

### 수용 기준

- [ ] 저장된 `AI Writer` 엔트리 편집 시 키보드 위에 AI 기능 버튼이 보인다.
- [ ] 저장된 `AI Writer` 편집에서 non-AI `Photo Library` 패턴이 주 에디터 계약으로 보이지 않는다.
- [ ] `AI Writer` create와 edit가 toolbar behavior 기준으로 일치한다.
- [ ] non-AI 스타일은 기존 media-first contract를 유지한다.

---

## 17. 추가 이슈: 타이핑 후에도 Back 버튼은 반드시 동작해야 함

### 문제

`AI Writer` edit 흐름에서 다음 문제가 있습니다.

1. 사용자가 `Edit`를 누른다.
2. 글자를 입력한다.
3. back 버튼을 누른다.
4. back 동작이 기대대로 작동하지 않는다.

이건 치명적인 navigation bug입니다.

사용자가 입력 후 화면을 빠져나가지 못하면 에디터가 "갇힌 화면"처럼 느껴지고 신뢰를 잃습니다. 타이핑은 dismissal이나 back navigation을 깨뜨려서는 안 됩니다.

### UX 결정

back / close 컨트롤은 입력이 시작된 뒤에도 모든 상태에서 계속 동작해야 합니다.

포함 범위:

1. 입력 전
2. 입력 후
3. 제목 포커스 상태
4. 본문 포커스 상태
5. 키보드 표시 상태
6. custom instruction sheet, insert tray 같은 보조 surface를 열었다 닫은 뒤

### 수정 방향

보고된 한 사례만 때우지 않습니다.

작성 플로우 전반의 모든 back / close / cancel 경로를 audit 해야 합니다.

최소 점검 범위:

1. `AI Writer` new entry
2. `AI Writer` edit
3. non-AI new entry
4. non-AI edit
5. editor에서 띄우는 custom instruction sheet 등 보조 modal
6. modal / full-screen presentation 차이

### 개발 메모

이건 one-off button bug가 아니라 navigation reliability audit로 다룹니다.

조사 포인트:

1. focus state 변화
2. keyboard visibility
3. unsaved-change 처리
4. sheet 와 full-screen presentation 차이
5. 첫 텍스트 변경 이후 edit-mode state transition

기대 규칙:

- 타이핑은 back navigation을 비활성화하면 안 됨
- 키보드가 사용자에게 editor trap을 만들면 안 됨
- 화면에 보이는 back / close 는 항상 동작해야 함

### 수용 기준

- [ ] `AI Writer` edit에서 입력 전/후 모두 back이 동작한다.
- [ ] 키보드가 떠 있는 동안에도 back/close가 동작한다.
- [ ] 제목 포커스와 본문 포커스가 dismissal을 막지 않는다.
- [ ] custom instruction sheet 같은 보조 surface도 정상 dismiss된다.
- [ ] create/edit 전반에서 동일한 navigation reliability 기준이 검증된다.

---

## 18. 추가 이슈: AI Writer도 전체 화면 에디터 UX로 통일

### 문제

현재 에디터 presentation model은 스타일별로 일관되지 않습니다.

현재 상태:

1. non-AI 스타일은 이미 full-screen writing/editing UX를 사용
2. `AI Writer`는 create 흐름의 일부에서 여전히 sheet-style presentation 사용
3. 결과적으로 앱 안에 두 종류의 editor tier가 있는 것처럼 느껴짐

이건 사소한 구현 차이가 아니라 UX 일관성 문제로 다뤄야 합니다.

모든 다른 스타일이 full screen이라면, 강한 제품적 이유가 없는 한 `AI Writer`만 따로 modal 느낌을 유지할 이유가 없습니다.

### UX 결정

`AI Writer`도 다른 스타일과 같은 full-screen editor presentation contract를 따라야 합니다.

의미:

1. create flow도 full screen
2. edit flow도 full screen 유지
3. top safe-area 와 navigation behavior도 다른 에디터와 일치
4. 스타일 간 차이는 toolbar/action 이지, modal 높이나 presentation style이 아님

### 이게 더 좋은 이유

1. 앱 전체에 하나의 일관된 writing destination 형성
2. `AI Writer`가 임시/보조 에디터처럼 보이는 인상 제거
3. sheet vs full-screen 분기로 생기는 presentation bug 감소
4. 전체 editor system이 더 이해하기 쉽고 테스트하기 쉬워짐

### 수정 방향

다른 스타일은 full-screen인데 `AI Writer`만 sheet 경로를 유지하지 않습니다.

필수 규칙:

1. 모든 주요 writing flow는 unified full-screen editor contract 사용
2. `AI Writer`는 AI action set 유지
3. non-AI 스타일은 media-first action set 유지
4. presentation style은 공통화

### 개발 메모

이 이슈는 presentation-contract unification으로 다룹니다.

기대 규칙:

- `AI Writer` create -> full screen
- `AI Writer` edit -> full screen
- non-AI create -> full screen
- non-AI edit -> full screen

즉, `AI Writer`만 modal처럼 보이고 나머지는 immersive하게 보이는 현재 차이를 유지하지 않습니다.

### 수용 기준

- [ ] `AI Writer` create flow가 full-screen editor로 열린다.
- [ ] `AI Writer` edit flow도 다른 스타일과 시각적으로 일관된 full-screen UX를 유지한다.
- [ ] `AI Writer`는 AI 전용 액션을 유지하되 presentation model은 공통으로 쓴다.
- [ ] `AI Writer`에 sheet-style primary editor experience가 남아 있지 않다.

---

## 19. 추가 이슈: 사용자가 키보드를 내릴 수 있는 명확한 방법이 필요함

### 문제

현재 사용자는 작성 화면에서 키보드를 내릴 수 있는 명확하고 신뢰 가능한 방법을 체감하지 못하고 있습니다.

이 문제는 두 가지 UX 문제를 만듭니다.

1. 사용자가 입력 상태에 갇힌 느낌을 받는다.
2. 키보드를 내려야 더 보기 쉬운 액션이나 화면 요소 접근이 어려워진다.

저널링 에디터에서는 사용자가 자주 다음을 오가기 때문에 이 문제가 더 크게 느껴집니다.

- 작성
- 작성한 내용 검토
- 사진/기능 삽입
- 뒤로 가기

키보드를 예측 가능하게 내릴 수 없으면 전체 에디터가 무겁고 통제 불가능하게 느껴집니다.

### Notes 앱 참고

Apple Notes가 이런 동작을 위해 특별한 서드파티 키보드 라이브러리를 쓰는 것은 아닙니다.
보통 이런 UX는 iOS 기본 입력 시스템만으로 구현합니다.

대표적인 방식:

1. 스크롤 시 interactive keyboard dismissal
2. 키보드 인접 액션 UI
3. `Done` 또는 키보드 내리기 버튼 같은 명시적 dismiss affordance

즉 문제의 본질은 "Notes가 다른 키보드 라이브러리를 써서"가 아닙니다.
TaleUntold가 현재 작성 흐름 전체에서 사용자가 알아차릴 수 있는 키보드 내리기 affordance를 충분히 제공하지 못하고 있다는 점이 핵심입니다.

### 현재 구현 관찰

앱 내부에는 이미 텍스트 에디터 수준의 interactive dismissal 시도가 있습니다.
하지만 사용자 관점에서는 그것만으로 충분하지 않습니다.

사용자가 키보드를 어떻게 내려야 하는지 쉽게 알아차릴 수 없거나, 실제로 잘 작동하지 않는다면 low-level interactive mode가 있어도 UX상으로는 "없는 기능"처럼 느껴집니다.

### UX 결정

에디터는 최소 하나 이상의 명시적이고 발견 가능한 키보드 dismiss 수단을 제공해야 합니다.

권장 규칙:

1. 텍스트 표면의 swipe-down interactive dismissal 유지
2. keyboard-attached accessory bar 안에 `Dismiss Keyboard` 또는 `Done` 버튼 제공
3. create / edit 전반에서 같은 동작 유지

### 수정 방향

숨겨진 제스처 지식에만 의존하지 않습니다.

사용자는 다음 방식으로 키보드를 내릴 수 있어야 합니다.

1. 텍스트 영역에서의 직접 제스처
2. accessory bar의 명시적 버튼
3. 모든 writing style에서 일관된 동작

특히 이제 accessory bar가 media/AI 액션의 핵심 표면이 되기 때문에, 여기서 키보드 dismiss를 제공하는 것은 더 중요합니다.

### 개발 메모

이 이슈는 keyboard library 문제가 아니라 keyboard affordance 문제로 다룹니다.

기대 UX 계약:

1. 사용자는 추측하지 않고도 키보드를 내리는 방법을 발견할 수 있어야 한다.
2. 제목 포커스와 본문 포커스 모두에서 dismiss가 가능해야 한다.
3. `AI Writer`와 non-AI 흐름 모두에서 동일하게 동작해야 한다.
4. 키보드를 내리기 위해 에디터 화면 자체를 벗어날 필요가 없어야 한다.

### 수용 기준

- [ ] 사용자가 에디터 안에서 키보드를 내릴 수 있는 눈에 보이는 방법이 있다.
- [ ] 적절한 위치에서는 swipe-down interactive dismissal도 계속 동작한다.
- [ ] keyboard-attached accessory UI 안에 키보드 dismiss 액션이 존재한다.
- [ ] 제목/본문 포커스나 스타일 종류가 달라져도 키보드 dismiss 가능 여부가 달라지지 않는다.

---

## 20. 추가 이슈: 안전한 첨부형 드로잉 방식과 스타일별 고정 기능 매트릭스

### 문제

이제 composer는 스타일별로 어떤 기능이 허용되는지 더 명확하고 고정된 정의가 필요합니다.

명시적인 기능 매트릭스가 없으면:

1. 스타일마다 보이는 도구가 흔들릴 수 있고
2. create와 edit가 서로 다른 기능을 보여줄 수 있으며
3. 잘못된 스타일에 지원되지 않는 기능이 노출될 수 있습니다.

특히 지금은 이미지 추가, 음성 입력, AI 버튼, 드로잉까지 동시에 논의되고 있기 때문에 더 명확한 제품 계약이 필요합니다.

### UX 결정

각 스타일은 명시적이고 제한된 기능 집합을 가져야 합니다.

지원 기능 매트릭스:

| 스타일 | 지원 기능 | 지원하지 않음 |
| --- | --- | --- |
| `Diary Keeper` | `이미지 추가` | `보이스`, `드로잉`, `AI 기능 버튼` |
| `custom styles` | `이미지 추가` | `보이스`, `드로잉`, `AI 기능 버튼` |
| `AI Writer` | `AI 기능 버튼` | `이미지 추가`, `보이스`, `드로잉` |
| `Memoir` | `보이스`, `이미지 추가`, `드로잉` | `AI 기능 버튼` |

이 매트릭스는 임시 구현 취향이 아니라 제품 계약으로 취급해야 합니다.

### 드로잉에 대한 안전한 기술 권고

드로잉은 현재 구조에서 **첨부형 드로잉**으로만 지원하는 것이 가장 안전합니다. 즉, 텍스트와 손글씨가 완전히 섞인 자유형 문서 모델이 아니라, 별도 드로잉 surface에서 작성한 결과를 attachment로 삽입하는 방식입니다.

권장 방식:

1. `PencilKit` 같은 iOS 네이티브 드로잉 surface를 연다.
2. 사용자가 그 안에서 스케치를 작성한다.
3. 완료된 드로잉을 이미지 attachment로 export 한다.
4. 기존 inline image attachment 파이프라인을 통해 에디터에 삽입한다.
5. 원본과 결과는 기기 내부에만 저장한다.

이번 범위에서는 Notes 같은 완전 통합형 text+ink 문서 모델을 만들지 않습니다.

이 방식이 가장 안전한 이유:

1. 현재 attachment 기반 에디터 구조와 잘 맞고
2. 텍스트 레이아웃 모델을 다시 설계할 필요가 없으며
3. create/edit 기능 일관성을 유지하기 쉽고
4. 회귀 위험이 낮기 때문입니다.

### 스타일별 필수 기능 규칙

#### `Diary Keeper`

- 이미지 추가만 제공
- 보이스 입력은 제공하지 않음
- 드로잉은 제공하지 않음
- AI 기능 버튼은 제공하지 않음

#### `custom styles`

- 이미지 추가만 제공
- 보이스 입력은 제공하지 않음
- 드로잉은 제공하지 않음
- AI 기능 버튼은 제공하지 않음

#### `AI Writer`

- AI 기능 버튼만 제공
- 이미지 추가는 제공하지 않음
- 보이스 입력은 제공하지 않음
- 드로잉은 제공하지 않음

#### `Memoir`

- 보이스 입력 제공
- 이미지 추가 제공
- 드로잉 제공
- AI 기능 버튼은 제공하지 않음

### Create/Edit 동일성 요구사항

같은 스타일은 create와 edit에서 반드시 같은 기능 집합을 노출해야 합니다.

이건 선택 사항이 아니라 필수입니다.

예시:

1. `Memoir` create에서 `보이스`, `이미지 추가`, `드로잉`이 보이면 edit에서도 똑같이 보여야 함
2. `AI Writer` create에서 AI 버튼이 보이면 edit에서도 AI 버튼이 보여야 함
3. `Diary Keeper` create가 이미지 추가만 지원하면 edit도 이미지 추가만 지원해야 함

create와 edit는 주변 navigation이나 저장 방식은 다를 수 있지만, 스타일별 핵심 기능 집합은 달라지면 안 됩니다.

### 개발 메모

스타일별 기능 지원 여부는 하나의 shared source of truth로 관리해야 합니다.

create와 edit view 각각에 별도 규칙을 중복 작성하지 않습니다.

권장 구현 방향:

1. 스타일 -> capability 매핑을 shared logic으로 정의
2. create와 edit가 동일한 매핑을 사용
3. action bar와 accessory item은 그 shared capability 매핑을 기준으로 분기
4. 드로잉은 첨부형 안전 구현 방식에서만 허용

### Unit test 요구사항

모든 지원 스타일에 대해 create/edit 기능 동일성을 검증하는 unit test를 작성해야 합니다.

이건 선택이 아닙니다.

필수 테스트 범위:

1. `Diary Keeper`는 create/edit 모두 이미지 추가만 노출
2. `custom styles`는 create/edit 모두 이미지 추가만 노출
3. `AI Writer`는 create/edit 모두 AI 기능 버튼만 노출
4. `Memoir`는 create/edit 모두 보이스, 이미지 추가, 드로잉을 노출
5. 각 스타일에서 지원되지 않는 기능은 보이지 않아야 함

권장 테스트 방식:

- shared style capability mapping에 대한 XCTest unit test 작성
- create와 edit가 같은 capability contract를 소비하는지 검증
- 수동 테스트만으로 끝내지 않음

### 수용 기준

- [ ] 이번 범위에서 허용되는 드로잉 방식은 attachment-based drawing 하나뿐이다.
- [ ] `Diary Keeper`는 create/edit 모두 이미지 추가만 지원한다.
- [ ] `custom styles`는 create/edit 모두 이미지 추가만 지원한다.
- [ ] `AI Writer`는 create/edit 모두 AI 기능 버튼만 지원한다.
- [ ] `Memoir`는 create/edit 모두 보이스, 이미지 추가, 드로잉을 지원한다.
- [ ] 모든 스타일에 대해 create/edit 기능 동일성을 검증하는 unit test가 존재한다.
