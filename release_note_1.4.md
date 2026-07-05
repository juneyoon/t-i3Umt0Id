# TaleUntold 1.4 Release Note / Known Issue

**Focus:** Full-screen editor rollout for non-AI Writer styles  
**Status:** Open bug, reproducible  
**Priority:** High  
**Evidence:** `memoir.png`

---

## Summary

`Memoir` style entry editing currently leaks the `AI Writer` bottom action bar after the user starts typing.

This is a bug.

The AI assist toolbar is a dedicated capability of the built-in `AI Writer` flow only. It must not appear in:

- `Memoir`
- `Diary Keeper`
- any custom writing style

This rule must hold in both:

1. new entry creation
2. editing an already saved entry

---

## Bug Title

### BUG-01 — Non-AI Writer editor incorrectly shows AI Writer bottom actions while typing

---

## Reproduction

### Confirmed reproduction path

1. Open a saved entry that uses the `Memoir` style.
2. Enter `Edit` mode.
3. Observe that the initial screen appears normal.
4. Type any character in the editor.
5. The bottom `AI Writer` action area appears with actions such as:
   - `Expand`
   - `Rewrite`
   - `Continue`
   - `Custom`

### Screenshot reference

- `memoir.png` shows the non-AI Writer edit screen exposing the AI action area at the bottom after text input.

---

## Expected Behavior

For all non-AI Writer styles, typing must **not** reveal the AI Writer action bar.

The bottom AI actions are allowed only when the active style is the dedicated built-in `AI Writer`.

This must be true for:

- creating a new entry
- editing an existing saved entry
- all non-AI Writer styles, including `Memoir`

---

## Actual Behavior

In `Memoir` edit flow, the editor initially looks correct, but once the user types, the UI behaves like `AI Writer` and reveals the bottom AI action bar.

This creates a style boundary regression:

- the screen starts as a non-AI Writer editor,
- but input handling switches into AI Writer-specific affordances.

---

## Why This Is Incorrect

The editor contract for v1.4 already states that `AI Writer` is the only excluded special flow and that other styles should share the non-AI Writer editor behavior.

Reference: `TaleUntold/v1.4_full_screen_editor_developerguide.md`

Key rule:

- `AI Writer` keeps its dedicated behavior
- all other styles use the non-AI Writer editor path

Therefore, showing AI actions in `Memoir` is not a feature gap or ambiguous UX issue. It is a behavior bug.

---

## Impact

- Breaks the style-specific UX contract
- Makes `Memoir` editing feel inconsistent and unstable
- Causes users to see AI-only controls in a non-AI context
- Suggests routing or state leakage between `AI Writer` and non-AI Writer editor logic

---

## Scope To Re-Verify

This should be tested across both create and edit flows:

1. `Memoir` new entry
2. `Memoir` existing entry edit
3. `Diary Keeper` new entry
4. `Diary Keeper` existing entry edit
5. custom style new entry
6. custom style existing entry edit
7. built-in `AI Writer` new entry
8. built-in `AI Writer` existing entry edit

Expected verification result:

- Cases 1-6: AI bottom action bar must never appear while typing
- Cases 7-8: AI bottom action bar may appear as designed

---

## Suspected Root Cause Area

Likely regression area:

- typing-state logic or keyboard accessory logic is being enabled from shared editor state
- the gating condition may still depend on persona or generic editing state instead of strict writing-style identity
- non-AI Writer edit mode may be reusing AI Writer-specific controls after text changes

Files likely relevant for investigation:

- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Home/AIWriterComposerView.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- `TaleUntold/TaleUntold/Models/WritingStyleProfile.swift`

---

## Fix Requirement

Enforce a strict rule:

> Only the dedicated built-in `AI Writer` style may display AI writing actions during typing.

All other styles must keep a plain non-AI editor, regardless of:

- create vs edit flow
- whether the entry is newly created or previously saved
- whether the user has started typing

---

## Acceptance Criteria

- [ ] `Memoir` edit mode does not show AI actions after typing
- [ ] `Memoir` new entry does not show AI actions after typing
- [ ] `Diary Keeper` create/edit flows do not show AI actions after typing
- [ ] custom style create/edit flows do not show AI actions after typing
- [ ] built-in `AI Writer` still shows AI actions as designed
- [ ] no regression in full-screen presentation for non-AI Writer styles

---

## Korean Version

**초점:** non-AI Writer 스타일용 풀스크린 에디터 적용  
**상태:** 재현 가능한 오픈 버그  
**우선순위:** 높음  
**근거:** `memoir.png`

---

## 요약

`Memoir` 스타일 엔트리를 편집할 때, 사용자가 글자를 입력하기 시작하면 하단에 `AI Writer` 액션 바가 잘못 노출됩니다.

이 현상은 버그입니다.

AI 보조 툴바는 built-in `AI Writer` 플로우에서만 제공되어야 하며, 아래 경우에는 나타나면 안 됩니다.

- `Memoir`
- `Diary Keeper`
- 모든 custom writing style

이 규칙은 아래 두 경우 모두에 적용되어야 합니다.

1. 새 엔트리 작성
2. 저장된 엔트리 다시 편집

---

## 버그 제목

### BUG-01 — Non-AI Writer 에디터에서 타이핑 시 AI Writer 하단 액션이 잘못 표시됨

---

## 재현 방법

### 확인된 재현 경로

1. `Memoir` 스타일로 저장된 엔트리를 연다.
2. `Edit` 모드로 진입한다.
3. 처음 화면은 정상처럼 보이는지 확인한다.
4. 에디터에 아무 글자나 입력한다.
5. 하단에 아래와 같은 `AI Writer` 액션 영역이 나타난다.
   - `Expand`
   - `Rewrite`
   - `Continue`
   - `Custom`

### 스크린샷 근거

- `memoir.png`는 non-AI Writer 편집 화면에서 텍스트 입력 후 하단 AI 액션 영역이 노출되는 상태를 보여줍니다.

---

## 기대 동작

모든 non-AI Writer 스타일에서는 사용자가 타이핑하더라도 `AI Writer` 액션 바가 나타나면 안 됩니다.

하단 AI 액션은 active style이 built-in `AI Writer`인 경우에만 허용되어야 합니다.

이 규칙은 아래 조건 모두에서 유지되어야 합니다.

- 새 엔트리 작성
- 기존 저장 엔트리 편집
- `Memoir`를 포함한 모든 non-AI Writer 스타일

---

## 실제 동작

`Memoir` 편집 플로우에서는 처음 화면은 정상처럼 보이지만, 사용자가 글자를 입력하는 순간 UI가 `AI Writer`처럼 동작하면서 하단 AI 액션 바를 노출합니다.

이로 인해 스타일 경계가 깨지는 회귀(regression)가 발생합니다.

- 화면 진입 시점에는 non-AI Writer 에디터처럼 보이지만
- 입력이 시작되면 AI Writer 전용 affordance가 활성화됩니다.

---

## 왜 잘못된 동작인가

v1.4 에디터 계약 문서에는 `AI Writer`만 예외적인 전용 플로우로 유지되고, 나머지 스타일은 non-AI Writer 에디터 동작을 공유해야 한다고 이미 명시되어 있습니다.

참조: `TaleUntold/v1.4_full_screen_editor_developerguide.md`

핵심 규칙:

- `AI Writer`는 전용 동작을 유지한다
- 그 외 모든 스타일은 non-AI Writer 에디터 경로를 사용한다

따라서 `Memoir`에서 AI 액션이 보이는 것은 기능 부족이나 애매한 UX 문제가 아니라, 명확한 동작 버그입니다.

---

## 영향

- 스타일별 UX 계약을 깨뜨립니다
- `Memoir` 편집 경험을 불안정하고 일관성 없게 만듭니다
- non-AI 문맥에서 사용자에게 AI 전용 컨트롤이 노출됩니다
- `AI Writer`와 non-AI Writer 에디터 로직 사이의 라우팅 또는 상태 누수가 의심됩니다

---

## 재검증 범위

create / edit 두 플로우 모두에서 아래 항목을 다시 확인해야 합니다.

1. `Memoir` 새 엔트리
2. `Memoir` 기존 엔트리 편집
3. `Diary Keeper` 새 엔트리
4. `Diary Keeper` 기존 엔트리 편집
5. custom style 새 엔트리
6. custom style 기존 엔트리 편집
7. built-in `AI Writer` 새 엔트리
8. built-in `AI Writer` 기존 엔트리 편집

기대 검증 결과:

- 1-6번: 타이핑 중 AI 하단 액션 바가 절대 나타나면 안 됨
- 7-8번: 설계된 대로 AI 하단 액션 바가 나타날 수 있음

---

## 의심되는 원인 범위

가능성이 높은 회귀 지점:

- 타이핑 상태 또는 키보드 accessory 로직이 공유 에디터 상태에서 잘못 활성화되고 있을 수 있음
- gating 조건이 writing-style identity가 아니라 persona 또는 일반 편집 상태를 기준으로 판단하고 있을 수 있음
- non-AI Writer 편집 모드가 텍스트 변경 이후 AI Writer 전용 컨트롤을 재사용하고 있을 수 있음

조사 가능성이 높은 파일:

- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`
- `TaleUntold/TaleUntold/Views/Home/AIWriterComposerView.swift`
- `TaleUntold/TaleUntold/Views/Moments/MomentDetailView.swift`
- `TaleUntold/TaleUntold/Models/WritingStyleProfile.swift`

---

## 수정 요구사항

아래 규칙을 엄격하게 보장해야 합니다.

> 하단 AI writing action은 dedicated built-in `AI Writer` 스타일에서만 표시될 수 있다.

그 외 모든 스타일은 아래 조건과 무관하게 plain non-AI editor를 유지해야 합니다.

- create 플로우인지 edit 플로우인지
- 새로 만든 엔트리인지 기존 저장 엔트리인지
- 사용자가 타이핑을 시작했는지 여부

---

## 완료 기준

- [ ] `Memoir` edit 모드에서 타이핑 후에도 AI 액션이 나타나지 않음
- [ ] `Memoir` 새 엔트리 작성 중 타이핑 후에도 AI 액션이 나타나지 않음
- [ ] `Diary Keeper` create/edit 플로우에서 타이핑 후 AI 액션이 나타나지 않음
- [ ] custom style create/edit 플로우에서 타이핑 후 AI 액션이 나타나지 않음
- [ ] built-in `AI Writer`에서는 기존 설계대로 AI 액션이 유지됨
- [ ] non-AI Writer 스타일의 full-screen presentation에는 회귀가 없음
