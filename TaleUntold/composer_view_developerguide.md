# TaleUntold Developer Guide - `ComposerView.swift`

Source of truth:
- implementation file: `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- supporting view model: `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- editor bridge: `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- editor constraints: `TaleUntold/TaleUntold/Views/EditorLayoutConstants.swift`

This document defines the development contract for the full-screen non-AI entry composer used from Home.

The goal is to help future changes preserve the current writing flow:

1. draft text entry stays primary,
2. inline photo insertion remains stable,
3. voice input is available only where intended,
4. continuity and clarity support appear without blocking writing,
5. save remains local-first and style-aware.

---

## Scope

Primary file in scope:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`

Direct dependencies that must be considered before changing the screen:
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- `TaleUntold/TaleUntold/Services/ImageProcessingService.swift`
- `TaleUntold/TaleUntold/Models/ContinuityModels.swift`
- `TaleUntold/TaleUntold/Views/Home/HomeView.swift`

Out of scope unless the requested change explicitly requires it:
1. `AIWriterComposerView`
2. prompt generation logic in Home
3. repository internals for persistence
4. app-wide theming rules outside the composer

---

## 1. Screen Purpose

`ComposerView` is the entry-writing screen for non-AI flows opened from `HomeView`.

It is not a passive layout-only view. It orchestrates five concerns at once:

1. top-of-screen writing context:
   - prompt banner
   - optional delta prompt
   - optional title
2. main authoring surface:
   - full-height text editor
   - inline image rendering and insertion
3. input affordances:
   - keyboard awareness
   - memoir-only voice input
   - photo library entry point
4. real-time assistive feedback:
   - clarity suggestions
   - related moments
   - continuity explanation sheet
5. completion flow:
   - save button state
   - local persistence status
   - dismissal after successful save

Because it coordinates several async and UIKit-backed behaviors, changes to this file should be treated as flow changes, not simple cosmetic edits.

---

## 2. Entry Conditions and Presentation Contract

`ComposerView` is presented from `TaleUntold/TaleUntold/Views/Home/HomeView.swift` using `fullScreenCover` for non-AI writing styles.

Required initializer inputs:
1. `prompt`
2. `persona`
3. `styleProfile`
4. `theme`
5. `onSave`

Initialization contract:
1. `persona`, `styleProfile`, `theme`, and `onSave` are stored directly on the view.
2. `ComposerViewModel` is created once in `init(...)` and seeded with:
   - `prompt`
   - `persona`
   - `styleProfile`
3. The screen owns temporary UI-only state:
   - keyboard visibility
   - photo picker selection
   - pending inline image insertion request
   - speech-to-text lifecycle

Guardrail:
- do not recreate `ComposerViewModel` during normal body updates,
- do not move save side effects into the SwiftUI view unless the change is explicitly UI-only.

---

## 3. High-Level Layout Structure

The screen uses this visual hierarchy:

1. navigation stack
2. vertical root container
3. `headerSection`
4. divider
5. flexible editor container
   - `writingArea`
   - `footerSection` when the keyboard is hidden
6. `composerAccessoryBar` — a persistent `.safeAreaInset(edge: .bottom)` bar that follows the keyboard

### Layout rules that should remain stable

1. The writing area is the dominant region and must keep `maxHeight: .infinity`.
2. The body editor minimum height comes from `EditorLayoutConstants.bodyMinHeight`.
3. The footer is intentionally hidden while the keyboard is visible.
4. Tapping the outer container dismisses the keyboard.
5. Keyboard visibility changes animate with the current `.easeOut(duration: 0.22)` contract unless a broader editor redesign is approved.
6. `composerAccessoryBar` is always present — it sits above the safe area when the keyboard is hidden, and docks automatically above the keyboard when it appears. It is never conditionally removed.

### Layout constants reference

| Constant | Value | Source |
|---|---|---|
| `bodyMinHeight` | `300 pt` | `EditorLayoutConstants.swift` |
| `maximumBodyLength` | `100,000 chars` | `EditorLayoutConstants.swift` |
| `approachingBodyLengthThreshold` | `90,000 chars (90%)` | `EditorLayoutConstants.swift` |

These constants are shared with `MomentDetailView` and other editor surfaces. Change them only in `EditorLayoutConstants.swift` — never hard-code the values in a view.

Why the footer hides:
- the screen prioritizes uninterrupted writing when the keyboard is up,
- continuity and clarity are secondary aids, not primary editing chrome.

---

## 4. Section Responsibilities

### 4.1 Header Section

`headerSection` is responsible for showing context before the draft body:

1. prompt banner if a prompt exists,
2. delta prompt card if:
   - the view model says it should show,
   - and a delta prompt is available,
3. optional title field.

Rules:
1. Prompt and delta prompt are stacked above the title.
2. Title remains editable even when no prompt exists.
3. Header content must stay compact enough that the writing area remains visually primary.

### 4.2 Writing Area

`writingArea` contains:
1. a section label,
2. `KeyboardAwareTextEditor`,
3. a listening indicator badge overlaid at the bottom-trailing corner of the editor card when voice recording is active.

Note: the voice input button and the photo attachment entry point are not inside `writingArea`. They live in `composerAccessoryBar` (see §4.4).

Rules:
1. The text editor is the only primary editing surface.
2. Inline media must render inside the text editor, not in a separate gallery preview.
3. The listening indicator badge is shown only when `persona.supportsVoiceInput && speechToText.isListening`; it is display-only and does not toggle recording.
4. Image insertion must restore a smooth editing flow after picker return — the cursor must land below the inserted image and typing must be immediately possible.

### 4.3 Footer Section

`footerSection` is hidden when the keyboard is visible.

Its responsibilities:
1. speech error display,
2. clarity-preparing loading message,
3. continuity progress,
4. related moments list,
5. clarity suggestions,
6. content-size warning,
7. save state messaging.

Rendering order (top to bottom inside the footer):
1. Speech error (`speechToText.errorMessage`) — always, when present
2. Clarity-preparing loading message (`viewModel.isPreparingClaritySuggestions`) — only when `persona != .diaryKeeper`
3. `continuitySection` — only when `persona != .diaryKeeper`
4. `claritySuggestionSection` — only when `persona != .diaryKeeper` and `!viewModel.claritySuggestions.isEmpty`
5. Content-size warning (`viewModel.sizeWarning`) — always, when present
6. Save status — always

Rules:
1. `diaryKeeper` excludes the clarity-preparing message, continuity, and clarity sections in this footer block.
2. Save status remains visible here only when the keyboard is hidden.
3. Footer content is informative, not required for draft entry completion.

#### `continuitySection` sub-component

Renders inside `footerSection` when `persona != .diaryKeeper`.

States and their UI:

| Condition | UI shown |
|---|---|
| `viewModel.isComputingContinuity == true` | `ProgressView` + "Connecting your draft…" caption |
| `canComputeContinuity && !relatedMoments.isEmpty` | Section header + tappable `RelatedMoment` cards |
| `canComputeContinuity && !isComputingContinuity && relatedMoments.isEmpty` | "No connected moments yet." empty-state card |
| `!canComputeContinuity` | Nothing rendered |

Each `RelatedMoment` card shows:
- `related.title` (falls back to "Untitled moment")
- `related.snippet` (2-line limit)
- Tapping calls `viewModel.selectRelatedMoment(related)` → triggers the explanation sheet

#### `claritySuggestionSection` sub-component

A loading message is shown while `viewModel.isPreparingClaritySuggestions == true`:
- Text: `"Thinking of clearer alternatives…"` in `.caption` and muted color.

The suggestion cards are rendered when `!viewModel.claritySuggestions.isEmpty` and `persona != .diaryKeeper`.

Layout per suggestion card:
- suggestion text (`suggestion.text`) in `subheadline`
- "Apply" button → `viewModel.applyClaritySuggestion(suggestion)`
- "Dismiss" button → `viewModel.dismissClaritySuggestion(suggestion)`

The section is wrapped in `.accessibilityElement(children: .contain)`.

#### `explanationSheet(for:)` sub-component

Presented as a SwiftUI sheet when `viewModel.selectedRelatedMoment != nil`.

Content:
- `relatedMoment.title` as `.headline`
- `viewModel.explanationText?.shortReason` as `.subheadline.weight(.semibold)`
- `viewModel.explanationText?.detailReason` as `.footnote` in muted text (optional)

Rule: explanation text is computed by the view model and read here — do not derive it inside the sheet view.

### 4.4 Composer Accessory Bar

`composerAccessoryBar` is a persistent keyboard-coupled action bar rendered via `.safeAreaInset(edge: .bottom)`.

It is always present on screen:
- When the keyboard is **hidden**: the bar sits above the system safe area at the bottom of the screen.
- When the keyboard is **visible**: the bar docks automatically above the keyboard.

Feature matrix:

| Affordance | Condition |
|---|---|
| Photo Library (`PhotosPicker`) | `persona.supportsImageInsertion` — currently `true` for `.diaryKeeper` and `.memoir` |
| Voice input button | `persona.supportsVoiceInput` — currently `true` for `.memoir` only |
| Dismiss Keyboard button | Always shown; visually muted and disabled when `!isKeyboardVisible` |

Rules:
1. The `PhotosPicker` enforces `maxSelectionCount: 5`, matching the inline attachment cap in `addInlineImage(_:)`.
2. The voice button icon and label switch state while `speechToText.isListening` is `true` (mic icon → waveform, accent color → red).
3. The Dismiss Keyboard button is `.disabled(!isKeyboardVisible)` — it is visually muted, not just hidden, when the keyboard is down.
4. Feature gating uses `PersonaMode` extension properties (`supportsImageInsertion`, `supportsVoiceInput`). Do not add per-persona `if persona ==` checks directly in `composerAccessoryBar`.
5. This bar is not the same as `footerSection`. It always shows; `footerSection` is hidden while the keyboard is up.

---

## 5. State Ownership

### View-owned state

`ComposerView` owns short-lived UI interaction state:

1. `speechToText`
2. `isKeyboardVisible`
3. `photoPickerItems`
4. `pendingImageInsertion`
5. `isTitleFocused` (`@FocusState`) — drives the Dismiss Keyboard button active state in `composerAccessoryBar`
6. `isBodyFocused` (`@State`) — set via `KeyboardAwareTextEditor`'s `onFocusChange` callback; combined with `isTitleFocused` into `isAnyInputFocused`

These are view concerns because they depend on presentation lifecycle, UIKit notifications, or picker return handling.

### ViewModel-owned state

`ComposerViewModel` owns draft and feature state:

1. `title`
2. `content`
3. `inputMode`
4. `saveState`
5. `claritySuggestions`
6. `isPreparingClaritySuggestions` — `true` while the clarity debounce task is running; drives the loading message shown before suggestion cards appear
7. `relatedMoments`
8. `deltaPrompt`
9. `selectedRelatedMoment`
10. `attachments`
11. size-limit warnings and derived save eligibility

Rule:
- draft persistence, content derivation, and recommendation logic belong in the view model,
- keyboard, picker, and sheet lifecycle belong in the view.

---

## 6. Interaction Flows

### 6.1 Save Flow

Trigger:
- navigation bar `Save`

Flow:
1. stop speech input,
2. call `viewModel.save()`,
3. observe `viewModel.saveState`,
4. when it becomes `.saved`, stop speech input again defensively,
5. call `onSave()` after a short delay.

Reason for delayed completion:
- the screen briefly exposes the "saved on device" confirmation before dismissal.

Guardrails:
1. keep save local-only,
2. do not bypass `viewModel.canSave`,
3. do not dismiss immediately before save state updates unless product explicitly removes save feedback.

### 6.2 Keyboard Visibility Flow

Trigger:
- UIKit keyboard show/hide notifications

Flow:
1. show notification sets `isKeyboardVisible = true`
2. hide notification sets `isKeyboardVisible = false`
3. footer visibility is derived from that boolean
4. root animation smooths the transition

This contract is intentionally simple. Avoid adding competing keyboard-state trackers unless required by a broader editor architecture change.

### 6.3 Voice Input Flow

Voice input is currently a memoir-only affordance.

Flow:
1. user taps voice button,
2. `SpeechToTextService.toggle(...)` starts or stops listening,
3. transcribed text replaces `viewModel.content`,
4. listening state updates `viewModel.inputMode`,
5. errors surface in the footer,
6. voice always stops on:
   - cancel,
   - successful save transition,
   - disappear.

Guardrails:
1. if voice support expands to other personas, update UX copy and tests together,
2. keep `inputMode` synchronized with listening state.

### 6.4 Photo Picker and Inline Image Flow

Flow:
1. user taps `PhotosPicker`,
2. selected items are loaded asynchronously,
3. each item is downsampled through `ImageProcessingService.prepareAttachmentImage(from:)`,
4. processed image is handed to `viewModel.addInlineImage(...)`,
5. the view stores the returned `InlineImageInsertionRequest`,
6. `KeyboardAwareTextEditor` consumes that request and inserts the image at the cursor,
7. request binding clears automatically after insertion.

Important invariants:
1. image insertion happens at the current cursor position,
2. inserted media is token-backed in serialized text,
3. text cursor lands below the image,
4. unused attachments are later pruned by the view model,
5. max inline attachment count is currently `5`.

Do not change only one layer of this pipeline. Token serialization, attachment tracking, and rendered insertion must remain compatible.

### 6.5 Realtime Insight Flow

Typing inside `KeyboardAwareTextEditor` triggers `viewModel.queueRealtimeInsights()`.

That fan-out currently does three things:
1. prune unused inline attachments,
2. queue clarity suggestions,
3. queue continuity pipeline.

This means text changes are not just text updates. They also refresh assistive UI. Any debounce, threshold, or dispatch changes should be reviewed as behavioral changes.

### 6.6 Related Moment Explanation Flow

Flow:
1. user taps a related moment card,
2. view model sets `selectedRelatedMoment`,
3. SwiftUI opens a sheet,
4. `explanationSheet(for:)` shows the recommendation reason.

Guardrail:
- explanation content is derived in the view model and displayed in the view,
- avoid recomputing explanation text directly inside the sheet view.

---

## 7. Dependency Map

### UI and platform dependencies

1. `SwiftUI`
2. `UIKit`
3. `PhotosUI`
4. `NotificationCenter`

### Internal feature dependencies

1. `ComposerViewModel`
2. `SpeechToTextService`
3. `KeyboardAwareTextEditor`
4. `ImageProcessingService`
5. `EditorLayoutConstants`
6. `ContinuityModels` types:
   - `RelatedMoment`
   - `DeltaPromptOutput`
   - `InlineImageInsertionRequest`

### Service interfaces

#### `SpeechToTextService`

File: `TaleUntold/TaleUntold/Services/SpeechToTextService.swift`

```swift
final class SpeechToTextService {
    // Observable state
    var isListening: Bool
    var errorMessage: String?

    // Toggle listening on/off. Passes current draft text so partial
    // transcripts append to the existing content correctly.
    func toggle(currentText: String, onTranscript: @escaping (String) -> Void)

    // Unconditionally stop recognition and tear down audio session.
    func stop()
}
```

`toggle` starts listening if not already active; stops if active. The `onTranscript` closure delivers the full accumulated text (base + new recognition), not just the delta — assign it directly to `viewModel.content`.

#### `ImageProcessingService`

File: `TaleUntold/TaleUntold/Services/ImageProcessingService.swift`

```swift
enum ImageProcessingService {
    // Downsample from raw Data (PhotosPickerItem transfer).
    // maxPixelSize defaults to 1600 px on the longest edge.
    static func prepareAttachmentImage(from data: Data, maxPixelSize: CGFloat = 1600) -> UIImage?

    // Downsample from a file URL (used by display paths, not the composer picker).
    static func prepareDisplayImage(fromFileAt url: URL, maxPixelSize: CGFloat) -> UIImage?

    // Downsample from an existing UIImage (used when re-processing in-memory assets).
    static func prepareAttachmentImage(from image: UIImage, maxDimension: CGFloat = 1600) -> UIImage
}
```

The composer picker flow uses the `from data:` overload. The result is handed to `viewModel.addInlineImage(_:)` on the main actor.

### Localization dependency

This screen uses `AppLanguageStore.current` and localized helpers (`L` / `ls`) for user-facing copy.

Rule:
- any new user-facing string added to `ComposerView.swift` must keep the existing multi-language pattern.

---

## 8. Non-Negotiable Invariants

The following behavior should not regress unless the feature request explicitly replaces it.

1. `ComposerView` remains local-first and does not add network-dependent save behavior.
2. `ComposerViewModel` remains the single source of truth for draft content and save eligibility.
3. Inline images are stored as tokenized content plus attachment metadata, not plain text placeholders only.
4. The editor body minimum height remains sourced from `EditorLayoutConstants`.
5. Successful save closes the screen through `onSave`, not by mutating presentation state internally.
6. Speech input is always stopped on all exit paths.
7. Footer assistance remains hidden while the keyboard is visible.
8. Memoir is the only persona currently showing the voice input button (in `composerAccessoryBar`).
9. `diaryKeeper` continues to exclude the continuity/clarity footer content.

---

## 9. Safe Change Patterns

### Safe changes

These are usually low-risk if implemented carefully:
1. visual polish inside prompt, title, or footer cards,
2. copy updates that preserve localization coverage,
3. additional footer messaging that does not alter save flow,
4. attachment rail styling changes,
5. theme-token refinements that preserve contrast and state meaning.

### Medium-risk changes

These require coordinated review across view and view model:
1. changing keyboard hide/show behavior,
2. moving footer content while editing,
3. changing debounce timing for realtime suggestions,
4. altering save success timing,
5. expanding voice support to more personas.

### High-risk changes

These should be treated as feature work, not a small refactor:
1. replacing tokenized inline image storage,
2. splitting the screen into multiple nested editors,
3. moving persistence logic out of `ComposerViewModel` without a broader architecture update,
4. changing attachment-count rules,
5. changing recommendation thresholds or continuity ranking behavior from the view layer.

---

## 10. Recommended File Touch Points by Change Type

### If changing composer presentation or routing

Review:
- `TaleUntold/TaleUntold/Views/Home/HomeView.swift`

### If changing save rules, warnings, or draft eligibility

Review:
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- repositories or services used by `save()`

### If changing inline image behavior

Review together:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- `TaleUntold/TaleUntold/Services/ImageProcessingService.swift`
- `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

### If changing continuity or clarity UI

Review together:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- related service implementations

### If changing layout constants

Review:
- `TaleUntold/TaleUntold/Views/EditorLayoutConstants.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- any other editor surface sharing the constant

---

## 11. Testing Plan

### Manual checks

1. Open `ComposerView` from Home for:
   - `Diary Keeper`
   - `Memoir`
   - one custom style
2. Confirm title, prompt, and body render correctly in each mode.
3. Start typing and confirm the footer hides when the keyboard appears.
4. Dismiss the keyboard and confirm footer content returns.
5. In memoir mode, start and stop voice input.
6. Confirm speech errors, if triggered, appear without breaking save or dismissal.
7. Insert one photo while editing and confirm:
   - image appears inline,
   - cursor lands below the image,
   - typing can continue immediately,
   - save still succeeds.
8. Insert multiple photos up to the current limit and verify the draft remains responsive.
9. Type enough content to trigger:
   - clarity suggestions,
   - related moments,
   - delta prompt when applicable.
10. Tap a related moment and confirm the explanation sheet opens and dismisses correctly.
11. Save:
   - text-only draft,
   - title-only draft,
   - image-only draft
12. Confirm successful save returns to the expected post-save path.

### Regression checks

1. Cancel always dismisses without leaving voice capture running.
2. Save stays disabled for truly empty drafts.
3. Save becomes enabled when there is valid text, a title, or an inline attachment.
4. Size warning appears near the body-length threshold and blocks saving only when over the maximum.
5. Diary Keeper does not incorrectly show continuity or clarity footer modules.
6. Memoir still shows the voice input button in `composerAccessoryBar`.

### Unit-test candidates when behavior changes

If the requested change alters logic, add or update tests around:
1. `ComposerViewModel.canSave`
2. attachment token lifecycle
3. size-warning thresholds
4. clarity suggestion application
5. continuity gating thresholds
6. delta prompt exposure rules

---

## 12. Risks and Mitigations

1. **Risk: keyboard-related UI becomes inconsistent**
   Mitigation: keep a single keyboard visibility source in the view and verify footer transitions manually.

2. **Risk: inline image rendering diverges from serialized content**
   Mitigation: treat `ComposerView`, `KeyboardAwareTextEditor`, and attachment models as one contract.

3. **Risk: save appears successful but attachments are missing**
   Mitigation: test text-only, mixed, and image-only saves whenever media behavior changes.

4. **Risk: assistive UI overwhelms writing**
   Mitigation: preserve the rule that footer assistance hides while the keyboard is visible.

5. **Risk: persona-specific affordances drift**
   Mitigation: explicitly verify memoir voice behavior and diary-only exclusions after persona-related changes.

---

## 13. Delivery Checklist

- [ ] `ComposerView` still presents a full-height primary writing surface
- [ ] `EditorLayoutConstants.bodyMinHeight` remains the source of body minimum height
- [ ] save still flows through `ComposerViewModel.save()`
- [ ] successful save still completes via `onSave`
- [ ] speech input stops on cancel, save, and disappear
- [ ] inline image insertion still works at cursor position
- [ ] footer remains hidden while keyboard is visible
- [ ] localization coverage is preserved for all new strings
- [ ] manual regression checks completed for text, media, and voice paths

---

## 14. Definition of Done

This screen-level work is done when:

1. the composer remains visually stable while writing,
2. attachments, voice, and save work without breaking the draft flow,
3. persona-specific behaviors remain intentional,
4. no local-first or MVVM boundary is violated,
5. manual verification covers text-only, media, and assisted-writing paths.

---

## Appendix A - Key Model Shapes

These types are defined in `TaleUntold/TaleUntold/Models/` and used directly by `ComposerView` and `ComposerViewModel`. They are reproduced here so a developer can understand the data contract without opening each model file.

### `InputMode`

File: `TaleUntold/TaleUntold/Models/InputMode.swift`

```swift
enum InputMode: String, CaseIterable {
    case text   // keyboard entry (default)
    case voice  // SpeechToTextService is active
}
```

`viewModel.inputMode` must stay synchronized with `speechToText.isListening`. When listening starts, set it to `.voice`; when it stops for any reason, reset it to `.text`.

### `ComposerAttachment`

File: `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

```swift
struct ComposerAttachment: Identifiable {
    let id: UUID          // auto-generated
    let filename: String  // used as the image token key
    let image: UIImage

    var token: String { InlineImageContent.token(for: filename) }
}
```

Created by `viewModel.addInlineImage(_:)` and tracked in `viewModel.attachments`. Unused attachments (tokens not present in the serialized content) are pruned by `queueRealtimeInsights()`.

### `InlineImageInsertionRequest`

File: `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

```swift
struct InlineImageInsertionRequest: Equatable {
    let image: UIImage
    let token: String   // matches the token in the serialized draft text
}
```

The view stores this in `pendingImageInsertion`. `KeyboardAwareTextEditor` consumes it to insert the image at the current cursor position. The binding clears automatically after insertion.

### `RelatedMoment`

File: `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

```swift
struct RelatedMoment: Equatable, Identifiable {
    let momentID: UUID
    let title: String?
    let snippet: String
    let score: Double
    let matchedSignals: [MatchSignal]

    var id: UUID { momentID }
}

enum MatchSignal: String, Equatable {
    case semantic
    case styleMatch
    case temporalProximity
}
```

### `DeltaPromptOutput`

File: `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

```swift
struct DeltaPromptOutput: Equatable {
    let headline: String         // short label shown above the primary prompt
    let primaryPrompt: String    // main suggested continuation
    let followUpPrompt: String?  // secondary optional follow-up line
}
```

Rendered by `deltaPromptCard(_:)`. "Use this prompt" calls `viewModel.applyDeltaPromptToDraft()` which appends the primary prompt text to the draft.

### `ExplanationText`

File: `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

```swift
struct ExplanationText: Equatable {
    let shortReason: String    // one-line summary shown in bold
    let detailReason: String?  // optional paragraph shown in muted text
}
```

Set on `viewModel.explanationText` when `selectRelatedMoment(_:)` is called. Cleared by `clearRelatedMomentSelection()` on sheet dismiss.

---

## Appendix B - Korean Version

# TaleUntold 개발 가이드 - `ComposerView.swift`

기준 파일:
- 구현 파일: `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- 연동 ViewModel: `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- 에디터 브리지: `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- 에디터 제약 상수: `TaleUntold/TaleUntold/Views/EditorLayoutConstants.swift`

이 문서는 Home에서 여는 비 AI 작성용 전체 화면 컴포저 `ComposerView`의 개발 계약을 정리합니다.

핵심 목표는 다음 작성 흐름을 깨뜨리지 않고 유지하는 것입니다.

1. 본문 작성이 항상 최우선이어야 한다.
2. 인라인 사진 삽입은 안정적으로 동작해야 한다.
3. 음성 입력은 의도된 persona에서만 노출되어야 한다.
4. continuity / clarity 보조 UI는 글쓰기를 방해하지 않아야 한다.
5. 저장은 local-first, style-aware 원칙을 유지해야 한다.

---

## 범위

주 대상 파일:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`

이 화면을 수정할 때 함께 봐야 하는 직접 의존 파일:
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- `TaleUntold/TaleUntold/Services/ImageProcessingService.swift`
- `TaleUntold/TaleUntold/Models/ContinuityModels.swift`
- `TaleUntold/TaleUntold/Views/Home/HomeView.swift`

별도 요구가 없는 한 이번 문서 범위 밖:
1. `AIWriterComposerView`
2. Home의 프롬프트 생성 로직
3. 저장소 내부 구현
4. 컴포저 밖의 전역 테마 규칙

---

## 1. 화면의 역할

`ComposerView`는 `HomeView`에서 여는 비 AI 작성 플로우의 엔트리 작성 화면입니다.

이 뷰는 단순 레이아웃 전용 화면이 아닙니다. 실제로는 아래 다섯 가지를 함께 조정하는 오케스트레이터 역할을 합니다.

1. 상단 작성 컨텍스트
   - prompt banner
   - optional delta prompt
   - optional title
2. 메인 작성 영역
   - 전체 높이 텍스트 에디터
   - 인라인 이미지 렌더링과 삽입
3. 입력 보조 수단
   - 키보드 인지
   - memoir 전용 음성 입력
   - 사진 라이브러리 진입점
4. 실시간 보조 피드백
   - clarity suggestions
   - related moments
   - continuity explanation sheet
5. 완료 흐름
   - 저장 버튼 활성 상태
   - 로컬 저장 상태 메시지
   - 저장 성공 후 dismiss

따라서 이 파일 수정은 단순 UI 꾸미기가 아니라 작성 플로우 변경으로 봐야 합니다.

---

## 2. 진입 조건과 프레젠테이션 계약

`ComposerView`는 `TaleUntold/TaleUntold/Views/Home/HomeView.swift`에서 비 AI 스타일에 대해 `fullScreenCover`로 표시됩니다.

필수 초기화 입력:
1. `prompt`
2. `persona`
3. `styleProfile`
4. `theme`
5. `onSave`

초기화 계약:
1. `persona`, `styleProfile`, `theme`, `onSave`는 뷰에 직접 저장됩니다.
2. `ComposerViewModel`은 `init(...)`에서 한 번 생성되고 아래 값으로 시드됩니다.
   - `prompt`
   - `persona`
   - `styleProfile`
3. 화면은 아래와 같은 UI 전용 임시 상태를 직접 소유합니다.
   - 키보드 가시성
   - 사진 피커 선택값
   - 인라인 이미지 삽입 요청
   - 음성 입력 라이프사이클

가드레일:
- 일반적인 body 업데이트 중에는 `ComposerViewModel`을 다시 만들지 말 것
- UI 전용 변경이 아닌 한 저장 부수효과를 SwiftUI 뷰 쪽으로 옮기지 말 것

---

## 3. 상위 레이아웃 구조

화면 계층은 다음과 같습니다.

1. navigation stack
2. 세로 루트 컨테이너
3. `headerSection`
4. divider
5. 유연한 에디터 컨테이너
   - `writingArea`
   - 키보드가 숨겨졌을 때만 `footerSection`
6. `composerAccessoryBar` — `.safeAreaInset(edge: .bottom)`으로 고정된 키보드 연동 액션 바

### 유지해야 하는 레이아웃 규칙

1. 작성 영역은 화면의 주 영역이어야 하며 `maxHeight: .infinity`를 유지해야 합니다.
2. 본문 에디터 최소 높이는 `EditorLayoutConstants.bodyMinHeight`에서 가져와야 합니다.
3. 키보드가 보일 때 footer는 의도적으로 숨겨집니다.
4. 바깥 컨테이너 탭으로 키보드를 내릴 수 있어야 합니다.
5. 키보드 전환 애니메이션은 별도 에디터 리디자인 승인이 없는 한 현재 `.easeOut(duration: 0.22)` 계약을 유지하는 것이 좋습니다.
6. `composerAccessoryBar`는 항상 화면에 유지됩니다 — 키보드가 내려가 있을 때는 하단 safe area 위에, 키보드가 올라왔을 때는 키보드 위에 자동으로 고정됩니다. 조건부로 제거하지 않습니다.

footer를 숨기는 이유:
- 키보드가 올라온 동안에는 보조 정보보다 작성 흐름을 우선하기 때문입니다.

---

## 4. 섹션별 책임

### 4.1 Header Section

`headerSection`은 본문 작성 전에 보여줄 컨텍스트를 담당합니다.

1. prompt가 있으면 prompt banner 표시
2. ViewModel이 보여줘야 한다고 판단하고 delta prompt가 존재하면 delta prompt card 표시
3. optional title field 표시

규칙:
1. prompt와 delta prompt는 title 위에 쌓입니다.
2. prompt가 없어도 title은 편집 가능해야 합니다.
3. header가 너무 커져서 본문 작성 영역이 주인공처럼 보이지 않는 상황은 피해야 합니다.

### 4.2 Writing Area

`writingArea`는 아래를 포함합니다.

1. 섹션 라벨
2. `KeyboardAwareTextEditor`
3. 음성 녹음 중일 때 에디터 카드 우측 하단에 표시되는 listening indicator badge

참고: 음성 입력 버튼과 사진 첨부 진입점은 `writingArea` 안에 없습니다. 두 요소 모두 `composerAccessoryBar`(§4.4 참고)에 위치합니다.

규칙:
1. 실제 본문 편집은 텍스트 에디터 하나가 중심입니다.
2. 인라인 미디어는 별도 갤러리가 아니라 텍스트 에디터 내부에 렌더링되어야 합니다.
3. listening indicator badge는 `persona.supportsVoiceInput && speechToText.isListening`일 때만 표시됩니다. 이 badge는 표시 전용이며 녹음을 토글하지 않습니다.
4. 이미지 삽입 후에는 커서가 이미지 아래로 이동하고 바로 이어서 입력이 가능해야 합니다.

### 4.3 Footer Section

`footerSection`은 키보드가 보일 때 숨겨집니다.

담당 역할:
1. speech 에러 표시
2. clarity 준비 중 로딩 메시지
3. continuity 진행 상태 표시
4. related moments 목록
5. clarity suggestion 목록
6. 본문 길이 경고
7. save 상태 메시지

렌더링 순서 (footer 내부, 위에서 아래로):
1. Speech 에러 (`speechToText.errorMessage`) — 항상, 값이 있을 때
2. Clarity 준비 중 로딩 메시지 (`viewModel.isPreparingClaritySuggestions`) — `persona != .diaryKeeper`일 때만
3. `continuitySection` — `persona != .diaryKeeper`일 때만
4. `claritySuggestionSection` — `persona != .diaryKeeper`이고 `!viewModel.claritySuggestions.isEmpty`일 때만
5. 본문 길이 경고 (`viewModel.sizeWarning`) — 항상, 값이 있을 때
6. Save 상태 — 항상

규칙:
1. `diaryKeeper`는 이 footer 안의 clarity 준비 중 메시지, continuity, clarity 보조 영역을 제외합니다.
2. save 상태는 키보드가 내려가 있을 때 이 영역에서 노출됩니다.
3. footer 내용은 정보성 보조 요소이지, 작성 완료에 필수인 기본 조작 영역이 아닙니다.

### 4.4 Composer Accessory Bar

`composerAccessoryBar`는 `.safeAreaInset(edge: .bottom)`으로 렌더링되는 키보드 연동 액션 바입니다.

항상 화면에 고정됩니다.
- 키보드가 **내려가 있을 때**: 시스템 safe area 위에 위치합니다.
- 키보드가 **올라왔을 때**: 키보드 위에 자동으로 고정됩니다.

기능 매트릭스:

| 기능 | 표시 조건 |
|---|---|
| Photo Library (`PhotosPicker`) | `persona.supportsImageInsertion` — 현재 `.diaryKeeper`와 `.memoir`에서 `true` |
| 음성 입력 버튼 | `persona.supportsVoiceInput` — 현재 `.memoir`에서만 `true` |
| Dismiss Keyboard 버튼 | 항상 표시; `!isKeyboardVisible`일 때 시각적으로 흐리게 표시하고 비활성화 |

규칙:
1. `PhotosPicker`는 `maxSelectionCount: 5`를 적용하며, 이는 `addInlineImage(_:)`의 inline attachment 최대 개수와 일치합니다.
2. 음성 버튼은 `speechToText.isListening == true`인 동안 아이콘과 라벨이 상태를 반영하여 변경됩니다(mic → waveform, accent color → red).
3. Dismiss Keyboard 버튼은 `!isKeyboardVisible`일 때 `.disabled(true)` 상태입니다.
4. 기능 표시 여부는 `PersonaMode` 확장 프로퍼티(`supportsImageInsertion`, `supportsVoiceInput`)로 처리합니다. `composerAccessoryBar` 안에 직접 `if persona ==` 조건을 추가하지 않습니다.
5. 이 바는 `footerSection`과 다릅니다. 항상 보이며, `footerSection`은 키보드가 올라왔을 때 숨겨집니다.

---

## 5. 상태 소유권

### View가 직접 소유하는 상태

`ComposerView`는 수명이 짧은 UI 상호작용 상태를 직접 소유합니다.

1. `speechToText`
2. `isKeyboardVisible`
3. `photoPickerItems`
4. `pendingImageInsertion`
5. `isTitleFocused` (`@FocusState`) — `composerAccessoryBar`의 Dismiss Keyboard 버튼 활성 상태를 구동합니다
6. `isBodyFocused` (`@State`) — `KeyboardAwareTextEditor`의 `onFocusChange` 콜백으로 설정되며, `isTitleFocused`와 합산되어 `isAnyInputFocused`를 구성합니다

이 값들은 프레젠테이션 라이프사이클, UIKit 알림, 피커 복귀 처리와 밀접해서 뷰 레벨에 있는 것이 맞습니다.

### ViewModel이 소유하는 상태

`ComposerViewModel`은 초안 및 기능 상태를 소유합니다.

1. `title`
2. `content`
3. `inputMode`
4. `saveState`
5. `claritySuggestions`
6. `isPreparingClaritySuggestions` — clarity debounce 태스크가 실행 중일 때 `true`; 제안 카드가 표시되기 전에 보이는 로딩 메시지를 구동합니다
7. `relatedMoments`
8. `deltaPrompt`
9. `selectedRelatedMoment`
10. `attachments`
11. 길이 경고와 저장 가능 여부 계산

규칙:
- 저장, 내용 파생값, 추천 로직은 ViewModel에 둡니다.
- 키보드, picker, sheet 라이프사이클은 View가 담당합니다.

---

## 6. 상호작용 흐름

### 6.1 저장 플로우

트리거:
- navigation bar의 `Save`

흐름:
1. 음성 입력 중지
2. `viewModel.save()` 호출
3. `viewModel.saveState` 관찰
4. 상태가 `.saved`가 되면 방어적으로 다시 음성 입력 중지
5. 짧은 지연 후 `onSave()` 호출

지연 이유:
- dismiss 전에 "saved on device" 피드백을 잠깐 보여주기 위함입니다.

가드레일:
1. 저장은 local-only를 유지해야 합니다.
2. `viewModel.canSave`를 우회하지 말아야 합니다.
3. 제품 요구가 save 피드백 제거로 명확히 바뀌지 않는 한, 상태 업데이트 전에 즉시 dismiss 하지 않는 편이 안전합니다.

### 6.2 키보드 가시성 플로우

트리거:
- UIKit keyboard show/hide notification

흐름:
1. show 알림이 오면 `isKeyboardVisible = true`
2. hide 알림이 오면 `isKeyboardVisible = false`
3. footer 표시 여부는 이 값으로 파생
4. 루트 애니메이션이 전환을 부드럽게 만듭니다

이 계약은 의도적으로 단순합니다. 더 큰 에디터 구조 변경이 아니라면 키보드 상태 추적기를 여러 개로 늘리지 않는 것이 좋습니다.

### 6.3 음성 입력 플로우

음성 입력은 현재 memoir 전용입니다.

흐름:
1. 사용자가 voice 버튼을 탭
2. `SpeechToTextService.toggle(...)`이 listening 시작 또는 종료
3. 변환된 텍스트가 `viewModel.content`를 갱신
4. listening 상태가 `viewModel.inputMode`를 업데이트
5. 에러는 footer에 표시
6. 아래 경로에서는 항상 음성 입력을 중지
   - cancel
   - save 성공 전환
   - disappear

가드레일:
1. 다른 persona로 음성 입력을 확대하면 UX 문구와 테스트를 함께 갱신해야 합니다.
2. `inputMode`는 listening 상태와 동기화되어야 합니다.

### 6.4 사진 피커와 인라인 이미지 플로우

흐름:
1. 사용자가 `PhotosPicker` 탭
2. 선택 항목을 비동기로 로드
3. 각 항목을 `ImageProcessingService.prepareAttachmentImage(from:)`로 다운샘플
4. 가공한 이미지를 `viewModel.addInlineImage(...)`에 전달
5. 뷰가 반환된 `InlineImageInsertionRequest`를 저장
6. `KeyboardAwareTextEditor`가 요청을 소비해 현재 커서 위치에 이미지 삽입
7. 삽입 후 요청 바인딩은 자동으로 비워짐

중요 불변 조건:
1. 이미지 삽입 위치는 현재 커서여야 합니다.
2. 삽입된 미디어는 직렬화 텍스트 안에서 token 기반으로 유지됩니다.
3. 커서는 이미지 아래 줄에 와야 합니다.
4. 사용되지 않는 첨부는 이후 ViewModel이 정리합니다.
5. 현재 인라인 첨부 최대 개수는 `5`입니다.

이 파이프라인은 한 레이어만 바꾸면 안 됩니다. token 직렬화, attachment 추적, 렌더링 삽입 방식이 함께 호환되어야 합니다.

### 6.5 실시간 인사이트 플로우

`KeyboardAwareTextEditor`에서 입력이 바뀌면 `viewModel.queueRealtimeInsights()`가 호출됩니다.

현재 이 함수는 세 가지를 연쇄 실행합니다.
1. 사용되지 않는 인라인 첨부 정리
2. clarity suggestion 예약
3. continuity pipeline 예약

즉, 본문 입력 변경은 단순 텍스트 갱신이 아닙니다. debounce, threshold, dispatch를 바꾸는 것은 곧 사용자 행동 변화를 의미합니다.

### 6.6 Related Moment 설명 시트 플로우

흐름:
1. 사용자가 related moment 카드 탭
2. ViewModel이 `selectedRelatedMoment` 설정
3. SwiftUI가 sheet 표시
4. `explanationSheet(for:)`가 추천 이유를 보여줌

가드레일:
- 추천 이유 계산은 ViewModel에서 하고, View는 표시만 담당하는 구조를 유지하는 것이 좋습니다.

---

## 7. 의존성 맵

### UI / 플랫폼 의존성

1. `SwiftUI`
2. `UIKit`
3. `PhotosUI`
4. `NotificationCenter`

### 내부 기능 의존성

1. `ComposerViewModel`
2. `SpeechToTextService`
3. `KeyboardAwareTextEditor`
4. `ImageProcessingService`
5. `EditorLayoutConstants`
6. `ContinuityModels` 타입
   - `RelatedMoment`
   - `DeltaPromptOutput`
   - `InlineImageInsertionRequest`

### 로컬라이제이션 의존성

이 화면은 `AppLanguageStore.current`와 `L` / `ls` 헬퍼를 통해 사용자 문구를 처리합니다.

규칙:
- `ComposerView.swift`에 새 사용자 노출 문자열을 추가하면 기존 다국어 패턴을 유지해야 합니다.

---

## 8. 절대 깨지면 안 되는 불변 조건

아래 동작은 별도 기능 요구가 명시적으로 교체하지 않는 한 유지되어야 합니다.

1. `ComposerView`는 local-first이며 네트워크 의존 저장 동작을 추가하지 않습니다.
2. 초안 내용과 저장 가능 여부의 단일 소스 오브 트루스는 `ComposerViewModel`입니다.
3. 인라인 이미지는 단순 문자열 플레이스홀더가 아니라 tokenized content + attachment metadata 방식으로 유지됩니다.
4. 에디터 최소 높이는 계속 `EditorLayoutConstants`를 통해 관리되어야 합니다.
5. 저장 성공 후 닫힘은 내부 프레젠테이션 상태 조작이 아니라 `onSave`를 통해 완료됩니다.
6. 모든 종료 경로에서 음성 입력은 정지되어야 합니다.
7. 키보드가 보이는 동안 footer 보조 영역은 숨겨져야 합니다.
8. 현재 음성 입력 버튼은 memoir에서만 보입니다 (`composerAccessoryBar` 안에 위치).
9. `diaryKeeper`는 continuity / clarity footer 보조 영역을 계속 제외합니다.

---

## 9. 안전한 변경 패턴

### 비교적 안전한 변경

주의해서 구현하면 대체로 저위험인 항목:
1. prompt / title / footer 카드 내부의 시각적 다듬기
2. 로컬라이제이션을 유지하는 문구 수정
3. save 플로우를 바꾸지 않는 추가 안내 문구
4. attachment rail 스타일 조정
5. 상태 의미와 대비를 보존하는 theme token 세부 조정

### 중간 위험 변경

View와 ViewModel을 함께 검토해야 하는 항목:
1. 키보드 표시/숨김 동작 변경
2. 편집 중 footer 콘텐츠 위치 변경
3. realtime suggestion debounce 타이밍 변경
4. 저장 성공 타이밍 변경
5. 다른 persona로 voice 지원 확대

### 고위험 변경

작은 리팩터가 아니라 기능 작업으로 봐야 하는 항목:
1. token 기반 인라인 이미지 저장 방식을 교체
2. 화면을 여러 중첩 에디터로 분리
3. 더 큰 아키텍처 개편 없이 persistence 로직을 `ComposerViewModel` 밖으로 이동
4. 첨부 개수 규칙 변경
5. View 레이어에서 continuity ranking 또는 recommendation threshold를 바꾸는 작업

---

## 10. 변경 유형별 권장 점검 파일

### 컴포저 라우팅 / 프레젠테이션을 바꿀 때

검토 대상:
- `TaleUntold/TaleUntold/Views/Home/HomeView.swift`

### 저장 규칙 / 경고 / 저장 가능 여부를 바꿀 때

검토 대상:
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- `save()`가 사용하는 repository / service 구현

### 인라인 이미지 동작을 바꿀 때

반드시 함께 검토:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Home/KeyboardAwareTextEditor.swift`
- `TaleUntold/TaleUntold/Services/ImageProcessingService.swift`
- `TaleUntold/TaleUntold/Models/ContinuityModels.swift`

### continuity / clarity UI를 바꿀 때

함께 검토:
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- 관련 service 구현

### 레이아웃 상수를 바꿀 때

검토 대상:
- `TaleUntold/TaleUntold/Views/EditorLayoutConstants.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- 같은 상수를 공유하는 다른 에디터 화면

---

## 11. 테스트 계획

### 수동 확인

1. Home에서 아래 케이스로 `ComposerView` 열기
   - `Diary Keeper`
   - `Memoir`
   - custom style 하나
2. 각 모드에서 title, prompt, body가 정상 렌더링되는지 확인
3. 입력을 시작했을 때 키보드가 올라오면 footer가 숨는지 확인
4. 키보드를 내리면 footer가 다시 보이는지 확인
5. memoir 모드에서 voice input 시작/중지 확인
6. speech 에러가 발생하면 save나 dismiss를 막지 않고 표시만 되는지 확인
7. 편집 중 사진 1장을 삽입하고 아래 항목 확인
   - 이미지가 인라인으로 삽입되는지
   - 커서가 이미지 아래로 이동하는지
   - 바로 이어서 입력 가능한지
   - 저장이 계속 성공하는지
8. 현재 제한 수까지 여러 장 삽입해도 초안 반응성이 유지되는지 확인
9. 충분한 길이의 본문을 입력해 아래 항목이 나타나는지 확인
   - clarity suggestions
   - related moments
   - 조건 충족 시 delta prompt
10. related moment를 탭했을 때 explanation sheet가 정상 표시/닫힘 되는지 확인
11. 아래 저장 케이스 확인
   - text-only draft
   - title-only draft
   - image-only draft
12. 저장 성공 후 기대된 후속 경로로 정상 복귀하는지 확인

### 회귀 점검

1. Cancel 시 음성 입력이 남지 않고 항상 dismiss 되는지
2. 완전히 빈 초안에서는 Save가 비활성화되는지
3. 유효한 text, title, inline attachment 중 하나라도 있으면 Save가 활성화되는지
4. 본문 길이가 임계치에 가까우면 warning이 나타나고, 최대치를 넘을 때만 저장이 막히는지
5. Diary Keeper에서 continuity / clarity footer가 잘못 노출되지 않는지
6. Memoir에서 `composerAccessoryBar`의 음성 입력 버튼이 계속 보이는지

### 로직 변경 시 고려할 단위 테스트 후보

행동이 바뀌는 수정이라면 아래 테스트를 추가 또는 갱신하는 것이 좋습니다.
1. `ComposerViewModel.canSave`
2. attachment token lifecycle
3. size warning threshold
4. clarity suggestion apply 동작
5. continuity gating threshold
6. delta prompt 노출 규칙

---

## 12. 리스크와 대응

1. **리스크: 키보드 관련 UI가 들쭉날쭉해질 수 있음**
   대응: View 내부의 단일 키보드 가시성 소스를 유지하고 footer 전환을 수동 확인합니다.

2. **리스크: 인라인 이미지 렌더링과 직렬화 텍스트가 어긋날 수 있음**
   대응: `ComposerView`, `KeyboardAwareTextEditor`, attachment 모델을 하나의 계약으로 취급합니다.

3. **리스크: 저장은 성공한 것처럼 보이지만 첨부가 누락될 수 있음**
   대응: media 관련 변경 시 text-only, mixed, image-only 저장을 모두 확인합니다.

4. **리스크: 보조 UI가 글쓰기보다 앞에 나설 수 있음**
   대응: 키보드가 보일 때 footer 보조 영역을 숨기는 규칙을 유지합니다.

5. **리스크: persona별 affordance가 어긋날 수 있음**
   대응: persona 관련 변경 후 memoir voice 동작과 diary 제외 규칙을 명시적으로 검증합니다.

---

## 13. 전달 체크리스트

- [ ] `ComposerView`가 계속 전체 높이의 주 작성 영역을 제공한다
- [ ] 본문 최소 높이의 기준은 계속 `EditorLayoutConstants.bodyMinHeight`이다
- [ ] 저장은 계속 `ComposerViewModel.save()`를 통해 수행된다
- [ ] 저장 성공 완료는 계속 `onSave`를 통해 처리된다
- [ ] cancel, save, disappear에서 음성 입력이 모두 중지된다
- [ ] 인라인 이미지가 계속 현재 커서 위치에 삽입된다
- [ ] 키보드가 보일 때 footer는 계속 숨겨진다
- [ ] 새 문구의 로컬라이제이션 커버리지가 유지된다
- [ ] text, media, voice 경로에 대한 수동 회귀 점검이 완료되었다

---

## 14. 완료 정의

아래 조건을 만족하면 `ComposerView` 관련 작업은 완료입니다.

1. 작성 중 화면이 시각적으로 안정적이다.
2. attachment, voice, save가 초안 흐름을 깨지 않고 동작한다.
3. persona별 동작이 계속 의도적으로 유지된다.
4. local-first와 MVVM 경계가 깨지지 않는다.
5. text-only, media, assisted-writing 경로에 대한 수동 검증이 끝났다.
