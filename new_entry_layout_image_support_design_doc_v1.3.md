# Design Doc — New Entry Layout Clarity + Image Support (v1.3)

Date: 2026-04-26  
Status: Proposed  
Owner: Product Manager + Architect

## 1) Problem Statement

The current `New Entry` composer layout causes input confusion:

- Users cannot clearly distinguish `Title` vs `Body` input regions.
- The body editor appears visually unbounded, so the cursor feels detached from a clear input surface.
- Important controls are hidden when keyboard appears, reducing discoverability.

For release 1.3, we also need to support inserting images from camera or photo library into entry content while preserving local-first architecture and style system consistency.

## 2) Goals

1. Make title and body input controls unmistakably clear across all themes and writing styles.
2. Keep one composer interaction model for all styles (built-in and custom), changing wording only.
3. Add image insertion from camera/library in a way that is local-only, reliable, and easy to use.
4. Preserve existing architecture principles (MVVM, repository boundaries, local-first, lightweight migration).

## 3) Non-Goals

- No style-specific media model (custom style metadata remains text-only).
- No cloud upload/sync for media in v1.3.
- No advanced media editing (crop/filter/annotate) in v1.3.
- No per-style image analytics/dashboard features.

## 4) UX Findings (Current State)

### Critical usability issues

1. **Weak field affordance**  
   Prompt card has a clear container; title/body do not.

2. **Body input lacks visual boundary/labeling**  
   Users cannot confidently identify where typing starts.

3. **Footer controls hidden during keyboard use**  
   Discoverability and workflow continuity are reduced.

4. **Theme contrast sensitivity**  
   In light/warm themes, low-contrast surfaces and dividers make editable regions less obvious.

## 5) Proposed UX Structure (All Styles / All Themes)

Use the same composition skeleton everywhere:

1. Prompt Card (optional, existing behavior)
2. Title Card
3. Body Card
4. Attachment Rail (new)
5. Tags + Save Status

### 5.1 Title Card

- Label: `Title (optional)`
- Input field inside a visible card container.
- 1pt default border + stronger focus border/ring on focus.

### 5.2 Body Card

- Label: `Write your <entryLabelSingular.lowercased()>`
- Placeholder text in editor when empty.
- Minimum visible writing height (recommended: 240pt).
- Persistent card outline and focus state.

### 5.3 Attachment Rail (new)

- Actions:
  - `Take Photo`
  - `Choose from Library`
- Show selected image thumbnails inline.
- Each thumbnail supports remove action before save.

### 5.4 Keyboard behavior

- Keep core action access visible while typing.
- Do not fully hide attachment affordance when keyboard appears.
- Avoid forcing users to dismiss keyboard to add media.

## 6) Style/Theming Rules

Applies to `Paper`, `Night Studio`, and `Warm Journal`:

- Same semantic tokens for input containers:
  - surface
  - border
  - focused border/accent
  - muted label
- Maintain 44x44pt minimum tap targets for touch controls.
- Ensure WCAG 2.1 AA contrast for labels, placeholders, and body text.
- Theme changes should adjust mood, not interaction model.

## 7) Product Requirements for Image Support

### User stories

1. As a user, I can add a photo from my library to an entry.
2. As a user, I can take a new photo and attach it while writing.
3. As a user, I can preview and remove selected images before saving.
4. As a user, reopening the saved entry shows attached images correctly.

### Acceptance behavior

- If permissions are denied or limited, app shows clear recovery guidance.
- Attachments remain local-only and private by default.
- Save failure does not silently drop media; user sees actionable error.

## 8) Architecture Design

## 8.1 Decision

Use existing `LifeMoment` ↔ `MediaLink` relationship for entry attachments:

- Persist `PHAsset.localIdentifier` in `MediaLink.assetLocalIdentifier`.
- Persist `MediaLink.kind = photo` for images.
- Keep custom style profiles text-only (spec guardrail unchanged).

## 8.2 Why this decision

Positive:

- Reuses existing schema and entity contracts.
- Keeps storage lightweight (identifier references, not binary blobs in Core Data).
- Aligns with local-first privacy model.

Trade-offs:

- Photo availability depends on PhotoKit authorization and asset lifecycle.
- Requires robust empty/missing-asset fallback states.

## 8.3 Data contract

- `LifeMoment` owns to-many `mediaLinks`.
- `MediaLink` fields used for v1.3 image flow:
  - `id`
  - `assetLocalIdentifier`
  - `kind = photo`
  - `createdAt`

No schema redesign required for initial support.

## 8.4 Service boundaries

**Composer ViewModel**
- Manages selected media identifiers in draft state.
- Validates attachment constraints.

**MomentRepository**
- Creates `LifeMoment`.
- Persists associated `MediaLink` records in same save transaction.

**Photo access helper/service (new)**
- Wraps permission checks and picker/camera integration.
- Normalizes output into attachment draft items.

## 8.5 Failure handling policy

- Permission denied: show explicit UI with settings recovery path.
- Asset resolve failure: keep text entry saveable; mark media as unavailable in UI.
- Repository save failure: preserve draft state and display retry path.
- Keyboard/picker race conditions: fail safe, do not lose typed body text.

## 9) Privacy, Security, and Local-First Constraints

- No network transfer for journaling media flows.
- No hidden upload operations.
- Attachments are user-controlled local references.
- Any future sharing/export of media remains explicit opt-in.

## 10) Accessibility and Localization

- Localize all new strings (English and Korean minimum, per project constraints).
- Ensure VoiceOver labels for:
  - attachment buttons
  - thumbnail remove controls
  - permission state messages
- Maintain large tap targets for attachment actions and remove buttons.

## 11) Suggested Guardrails (v1.3)

- Maximum images per entry: recommend 5 (product tuning value).
- Allowed attachment kinds in composer v1.3: photo only.
- Thumbnail generation should be asynchronous to keep typing responsive.

## 12) Test Plan (Release Acceptance)

1. **Input clarity**
   - First-time user can identify title and body controls in all 3 themes.

2. **Attachment flow**
   - Add from library, remove, save, reopen.
   - Capture from camera, save, reopen.

3. **Permission handling**
   - Not determined, denied, limited scenarios all show expected UX.

4. **Regression checks**
   - Custom style label still updates composer wording.
   - Save pipeline remains stable for text-only entries.

5. **Performance**
   - No noticeable typing lag after adding attachments.
   - Save latency remains acceptable for common entry sizes.

## 13) Risks and Mitigations

1. **Risk: visual inconsistency across themes**  
   Mitigation: enforce shared input container token set.

2. **Risk: media state complexity in composer**  
   Mitigation: isolate media selection state in view model; keep repository contract simple.

3. **Risk: permission-related confusion**  
   Mitigation: explicit messaging + one-tap route to settings when needed.

4. **Risk: data growth**  
   Mitigation: cap attachment count per entry and avoid binary payloads in Core Data.

## 14) Open Questions

1. Final max image count per entry (3 vs 5)?
2. Should images be displayed inline in body text, or attachment strip only for v1.3?
3. Export behavior for attached photos in v1.3 (embed vs list references)?

## 15) Delivery Recommendation

Ship this as a single v1.3 feature package with two tracks:

- **Track A: Composer clarity redesign** (title/body/field hierarchy + keyboard behavior)
- **Track B: Image attachment support** (camera/library, thumbnails, persistence, reopen)

This yields immediate UX clarity gains while adding high-value journaling capability with bounded technical risk.

---

## 부록 A) 한국어 버전

# 디자인 문서 — New Entry 레이아웃 명확화 + 이미지 지원 (v1.3)

날짜: 2026-04-26  
상태: 제안(Proposed)  
작성: Product Manager + Architect

## 1) 문제 정의

현재 `New Entry` 작성 화면은 입력 구분이 명확하지 않습니다.

- 사용자가 `Title`과 `Body` 입력 영역을 직관적으로 구분하기 어렵습니다.
- 본문 에디터의 경계가 약해 커서가 떠 있는 것처럼 보입니다.
- 키보드가 올라오면 주요 컨트롤이 숨겨져 기능 발견성이 떨어집니다.

또한 1.3 릴리스에서는 카메라/사진 라이브러리에서 이미지를 본문 작성 흐름에 삽입할 수 있어야 하며, 로컬 우선 아키텍처와 스타일 일관성을 유지해야 합니다.

## 2) 목표

1. 모든 테마/스타일에서 제목과 본문 입력 컨트롤을 명확하게 구분한다.
2. 모든 스타일(기본/커스텀)에 동일한 작성 인터랙션 모델을 유지하고, 문구만 스타일별로 바꾼다.
3. 카메라/라이브러리 이미지 삽입을 로컬 전용, 신뢰 가능, 사용 쉬운 방식으로 제공한다.
4. 기존 아키텍처 원칙(MVVM, Repository 경계, 로컬 퍼스트, 경량 마이그레이션)을 유지한다.

## 3) 비목표(Non-Goals)

- 스타일별 미디어 모델 도입 없음(커스텀 스타일 메타데이터는 텍스트만 유지).
- v1.3에서 클라우드 업로드/동기화 없음.
- v1.3에서 고급 미디어 편집(크롭/필터/주석) 없음.
- 스타일별 이미지 분석/대시보드 기능 없음.

## 4) UX 진단(현 상태)

### 핵심 사용성 이슈

1. **입력 필드 시각적 어포던스 약함**  
   프롬프트 카드는 경계가 뚜렷하지만 제목/본문은 그렇지 않음.

2. **본문 입력 경계/라벨 부족**  
   사용자가 어디서 타이핑을 시작해야 하는지 확신하기 어려움.

3. **키보드 사용 중 하단 컨트롤 숨김**  
   기능 발견성과 흐름 연속성이 저하됨.

4. **테마별 대비 민감도**  
   라이트/웜 테마에서 저대비 표면과 구분선으로 편집 영역 인지가 약해짐.

## 5) 제안 UX 구조 (전 스타일 / 전 테마 공통)

모든 경우에 동일한 구성 뼈대를 사용합니다.

1. Prompt Card (선택, 기존 동작 유지)
2. Title Card
3. Body Card
4. Attachment Rail (신규)
5. Tags + Save Status

### 5.1 Title Card

- 라벨: `Title (optional)`
- 명확한 카드 컨테이너 내부에 입력 필드 배치
- 기본 1pt 테두리 + 포커스 시 더 강한 테두리/링 적용

### 5.2 Body Card

- 라벨: `Write your <entryLabelSingular.lowercased()>`
- 비어 있을 때 플레이스홀더 노출
- 최소 가시 높이 권장: 240pt
- 카드 윤곽선과 포커스 상태를 항상 유지

### 5.3 Attachment Rail (신규)

- 액션:
  - `Take Photo`
  - `Choose from Library`
- 선택된 이미지 썸네일을 인라인으로 노출
- 저장 전 썸네일별 제거 액션 제공

### 5.4 키보드 동작 원칙

- 타이핑 중에도 핵심 액션 접근성을 유지
- 키보드 표시 시 첨부 기능을 완전히 숨기지 않음
- 미디어 추가를 위해 키보드를 강제로 내리게 하지 않음

## 6) 스타일/테마 규칙

`Paper`, `Night Studio`, `Warm Journal` 공통 적용:

- 입력 컨테이너에 동일한 의미 토큰 사용:
  - surface
  - border
  - focused border/accent
  - muted label
- 터치 타깃 최소 44x44pt 유지
- 라벨/플레이스홀더/본문 텍스트는 WCAG 2.1 AA 대비 충족
- 테마는 분위기만 조정하고 인터랙션 모델은 바꾸지 않음

## 7) 이미지 지원 제품 요구사항

### 사용자 스토리

1. 사용자는 라이브러리에서 사진을 선택해 엔트리에 첨부할 수 있다.
2. 사용자는 작성 중 새 사진을 촬영해 첨부할 수 있다.
3. 사용자는 저장 전에 선택된 이미지를 미리보고 제거할 수 있다.
4. 저장 후 엔트리를 다시 열면 첨부 이미지가 정상 표시된다.

### 수용(acceptance) 동작

- 권한이 거부/제한이면 복구 가능한 안내 문구를 보여준다.
- 첨부 데이터는 기본적으로 로컬 전용/프라이빗을 유지한다.
- 저장 실패 시 미디어 누락이 조용히 발생하지 않으며, 사용자에게 조치 가능한 에러를 보여준다.

## 8) 아키텍처 설계

### 8.1 결정

엔트리 첨부는 기존 `LifeMoment` ↔ `MediaLink` 관계를 재사용한다.

- `PHAsset.localIdentifier`를 `MediaLink.assetLocalIdentifier`로 저장
- 이미지는 `MediaLink.kind = photo`로 저장
- 커스텀 스타일 프로필은 텍스트 전용 유지(기존 스펙 가드레일 유지)

### 8.2 결정 근거

장점:

- 기존 스키마/엔티티 계약 재사용 가능
- Core Data에 바이너리 대용량 저장 없이 식별자 참조 방식 유지
- 로컬 퍼스트/프라이버시 모델과 정합

트레이드오프:

- PhotoKit 권한 상태와 에셋 라이프사이클 영향 존재
- 누락/불가 에셋 처리용 견고한 fallback UI 필요

### 8.3 데이터 계약

- `LifeMoment`가 to-many `mediaLinks`를 소유
- v1.3 이미지 흐름에서 사용하는 `MediaLink` 필드:
  - `id`
  - `assetLocalIdentifier`
  - `kind = photo`
  - `createdAt`

초기 지원 범위에서는 스키마 재설계가 필요하지 않다.

### 8.4 서비스 경계

**Composer ViewModel**
- 드래프트 상태에서 선택된 미디어 식별자 관리
- 첨부 제약 조건 검증

**MomentRepository**
- `LifeMoment` 생성
- 동일 저장 트랜잭션 내 `MediaLink` 연관 레코드 저장

**Photo 접근 헬퍼/서비스(신규)**
- 권한 체크 + picker/camera 통합 래핑
- 첨부 드래프트 아이템 형태로 결과 정규화

### 8.5 실패 처리 정책

- 권한 거부: 설정 이동 경로 포함한 명시적 UI 제공
- 에셋 resolve 실패: 텍스트 저장은 유지하고 미디어 unavailable 상태 표기
- 저장소 저장 실패: 드래프트 보존 + 재시도 경로 제공
- 키보드/피커 경합 상황: 본문 입력 유실 없이 fail-safe 처리

## 9) 프라이버시/보안/로컬 퍼스트 제약

- 저널 미디어 흐름에 네트워크 전송 없음
- 숨겨진 업로드 동작 없음
- 첨부는 사용자 제어 로컬 참조로 유지
- 향후 공유/내보내기 시에도 명시적 opt-in 유지

## 10) 접근성 및 로컬라이제이션

- 신규 문구는 모두 현지화(최소 영어/한국어)
- VoiceOver 라벨 보장:
  - 첨부 버튼
  - 썸네일 제거 버튼
  - 권한 상태 메시지
- 첨부 액션/제거 버튼은 충분한 터치 영역 유지

## 11) 권장 가드레일(v1.3)

- 엔트리당 최대 이미지 수: 5장 권장(제품 튜닝 가능)
- v1.3 작성기 첨부 타입: photo만 허용
- 썸네일 생성은 비동기 처리로 타이핑 반응성 유지

## 12) 테스트 계획(릴리스 수용 관점)

1. **입력 명확성**
   - 3개 테마 모두에서 첫 사용자도 제목/본문 구분 가능

2. **첨부 플로우**
   - 라이브러리 추가 → 제거 → 저장 → 재열기
   - 카메라 촬영 → 저장 → 재열기

3. **권한 처리**
   - 미결정/거부/제한 상태 각각 기대 UX 동작 확인

4. **회귀 점검**
   - 커스텀 스타일 라벨이 작성기 문구에 계속 반영되는지
   - 텍스트 전용 엔트리 저장 파이프라인 안정성 유지

5. **성능**
   - 첨부 후 타이핑 지연 체감 없음
   - 일반 엔트리 기준 저장 지연 허용 범위 유지

## 13) 리스크 및 대응

1. **리스크: 테마 간 시각 일관성 저하**  
   대응: 입력 컨테이너 토큰 세트 공통 강제

2. **리스크: 작성기 미디어 상태 복잡도 증가**  
   대응: ViewModel에 상태 격리, Repository 계약 단순 유지

3. **리스크: 권한 관련 사용자 혼란**  
   대응: 명확한 안내 문구 + 설정 이동 원탭 경로 제공

4. **리스크: 데이터 증가**  
   대응: 엔트리당 첨부 개수 상한 + Core Data 바이너리 저장 회피

## 14) 오픈 이슈

1. 엔트리당 최종 이미지 상한(3장 vs 5장)?
2. 1.3에서 이미지를 본문 인라인으로 보여줄지, 첨부 레일만 노출할지?
3. 1.3 내보내기에서 첨부 사진 처리 방식(임베드 vs 참조 목록)?

## 15) 전달(Delivery) 권고

v1.3에서 다음 2개 트랙을 하나의 기능 패키지로 묶어 출시 권장:

- **Track A: 작성 화면 명확성 리디자인** (제목/본문 계층 + 키보드 동작)
- **Track B: 이미지 첨부 지원** (카메라/라이브러리, 썸네일, 저장, 재열기)

이 구성은 즉시 체감 가능한 UX 명확성 개선과 함께, 기술 리스크를 통제한 고가치 저널링 기능 확장을 제공합니다.

---

## Appendix B) Competitive Strategy vs iOS Notes/Journal (EN)

## B.1 Competitive investigation summary

Based on current Apple ecosystem direction (iOS 26 era), Notes/Journal strength is concentrated in:

- extremely fast capture with native UX and system trust,
- broad organization primitives (folders, tags, search),
- inline media support and frictionless attachment flows,
- cross-device continuity and low setup cost.

For TaleUntold, the winning path is not to copy generic note-taking breadth.  
The winning path is: **deep reflection quality + story continuity + privacy-first memory retrieval**.

## B.2 Strategic product position (How to win)

### Positioning statement

`Notes` is for storing information.  
`TaleUntold` is for understanding your life narrative.

### Differentiation pillars

1. **Narrative intelligence, not just storage**
   - style-aware prompts and reflection framing
   - continuity across entries ("what changed since last week?")

2. **Memory retrieval designed for meaning**
   - semantic resurfacing of relevant past moments
   - "related moments" while writing, not only keyword search

3. **Guided expression quality**
   - clarity rewrite assistant for reflective writing
   - tone-aware follow-up prompts per writing style

4. **Private-by-design architecture**
   - local-first core flow
   - transparent on-device behavior as user value, not just technical detail

## B.3 Feature benchmark and response

### Must-Match (parity expectations)

1. **Inline image flow**
   - add from camera/library with low friction
   - thumbnail preview, remove, reopen stability

2. **Fast capture ergonomics**
   - clear title/body affordance
   - reduced interaction cost to start writing

3. **Search + tags usability**
   - reliable tag creation and filtering
   - style labels visible and useful in retrieval surfaces

### Must-Win (TaleUntold advantage)

1. **Storyline Continuity Panel (new)**
   - while writing, show:
     - relevant past moments,
     - repeated emotional themes,
     - "what evolved" hints.

2. **Reflection Delta Prompting (new)**
   - generate prompts that compare current entry with prior entries in same style/persona.
   - objective: move from daily logging to growth-aware reflection.

3. **Chapter/Arc View (new)**
   - transform isolated entries into narrative arcs (themes, turning points, unresolved threads).

4. **Private Explainability UI (new)**
   - explain why a past moment is surfaced ("matched by topic: body profile + confidence trend").
   - builds trust and differentiates from opaque AI.

## B.4 Proposed phased roadmap (competitive)

### Phase 1 (v1.3, immediate)

- Ship composer clarity redesign.
- Ship image insertion for entries (camera/library + preview/remove).
- Add empty-state and labels that reinforce story purpose.

### Phase 2 (v1.4, strategic advantage)

- Ship Storyline Continuity Panel.
- Ship Reflection Delta Prompting.
- Add "related moments while typing" component.

### Phase 3 (v1.5+, defensibility)

- Ship Chapter/Arc View with export-ready narrative summaries.
- Add personal trend cards (private, local-only).
- Introduce configurable reflection cadences (weekly/monthly synthesis).

## B.5 Competitive success metrics

1. Entry start rate within 10 seconds of opening composer
2. Attachment usage rate in new entries
3. 7-day return rate for journaling users
4. Percent of entries that include AI-guided reflection actions
5. Reuse rate of resurfaced related moments

## B.6 Product risks vs Notes and mitigations

1. **Risk: Notes remains "good enough" for casual capture**  
   Mitigation: emphasize narrative outcomes and reflection benefits in onboarding and composer copy.

2. **Risk: AI features feel abstract or slow**  
   Mitigation: keep UI concrete, contextual, and sub-second for core interactions.

3. **Risk: feature creep reduces simplicity**  
   Mitigation: preserve a clean default compose flow; advanced features progressive disclosure.

---

## 부록 B) iOS Notes/Journal 경쟁 전략 (KR)

## B.1 경쟁 조사 요약

현재 Apple 생태계(iOS 26 기준)에서 Notes/Journal의 강점은 다음에 집중됩니다.

- 네이티브 UX 기반의 매우 빠른 캡처,
- 폴더/태그/검색 중심의 폭넓은 정리 기능,
- 인라인 미디어와 낮은 마찰의 첨부 흐름,
- 멀티 디바이스 연속성과 낮은 초기 설정 비용.

TaleUntold의 승부 포인트는 범용 메모 기능을 그대로 따라가는 것이 아닙니다.  
핵심은 **깊은 성찰 품질 + 스토리 연속성 + 프라이버시 중심 기억 회수**입니다.

## B.2 제품 포지셔닝 (어떻게 이길 것인가)

### 포지셔닝 문장

`Notes`는 정보를 저장하는 앱이고,  
`TaleUntold`는 삶의 서사를 이해하게 만드는 앱입니다.

### 차별화 축

1. **저장보다 서사 인텔리전스**
   - 스타일 인지형 프롬프트/성찰 프레이밍
   - 엔트리 간 연속성 질문("지난주와 무엇이 달라졌는가?")

2. **의미 중심 기억 회수**
   - 과거 순간의 의미 기반 재노출(semantic resurfacing)
   - 키워드 검색을 넘어 작성 중 관련 순간 제안

3. **표현 품질 가이드**
   - 성찰 글쓰기용 clarity 재작성 보조
   - 스타일별 톤 인지 후속 질문

4. **설계 단계부터 프라이버시 중심**
   - 로컬 퍼스트 핵심 흐름
   - 온디바이스 동작을 기술 설명이 아닌 사용자 가치로 전달

## B.3 경쟁 기능 벤치마크와 대응

### Must-Match (기본 동등성)

1. **인라인 이미지 흐름**
   - 카메라/라이브러리 저마찰 첨부
   - 썸네일 미리보기, 제거, 재열기 안정성

2. **빠른 작성 진입성**
   - 제목/본문 어포던스 명확화
   - 작성 시작까지의 인터랙션 비용 최소화

3. **검색/태그 사용성**
   - 태그 생성 및 필터링 안정성
   - 검색/목록 화면에서 스타일 라벨 가시성 강화

### Must-Win (TaleUntold 우위)

1. **Storyline Continuity Panel (신규)**
   - 작성 중 다음 정보를 제시:
     - 관련 과거 순간
     - 반복 감정/주제
     - "무엇이 변화했는지" 힌트

2. **Reflection Delta Prompting (신규)**
   - 같은 스타일/페르소나의 과거 엔트리와 현재 엔트리를 비교해 프롬프트 생성
   - 일상 기록을 성장 기반 성찰로 전환

3. **Chapter/Arc View (신규)**
   - 개별 엔트리를 서사 아크(주제, 전환점, 미해결 실마리)로 구조화

4. **Private Explainability UI (신규)**
   - 과거 순간 제시 이유를 사용자에게 설명
   - 예: "body profile 주제 일치 + 최근 신뢰도 변화"
   - 블랙박스 AI 대비 신뢰성 확보

## B.4 제안 로드맵(경쟁 관점)

### Phase 1 (v1.3, 즉시)

- 작성 화면 명확성 리디자인 출시
- 엔트리 이미지 삽입(카메라/라이브러리 + 미리보기/제거) 출시
- 빈 상태/라벨에 서사 목적성 문구 반영

### Phase 2 (v1.4, 전략 우위)

- Storyline Continuity Panel 출시
- Reflection Delta Prompting 출시
- 타이핑 중 관련 순간 제안 컴포넌트 추가

### Phase 3 (v1.5+, 방어력 강화)

- Chapter/Arc View + 내보내기용 서사 요약 출시
- 개인 추세 카드(로컬 전용) 추가
- 주간/월간 성찰 리듬 설정 기능 도입

## B.5 경쟁 성공 지표

1. 작성 화면 진입 후 10초 내 엔트리 시작 비율
2. 신규 엔트리 내 첨부 이미지 사용률
3. 저널 사용자 7일 재방문율
4. AI 성찰 보조 액션 사용 엔트리 비율
5. 재노출된 관련 순간 재사용률

## B.6 Notes 대비 리스크와 대응

1. **리스크: 일반 메모 용도에서는 Notes가 여전히 충분함**  
   대응: 온보딩/작성 문구에서 서사적 결과물(이해, 변화 추적) 가치를 명확히 전달

2. **리스크: AI 기능이 추상적이거나 느리게 체감될 수 있음**  
   대응: 맥락 기반의 구체 UI, 핵심 상호작용은 준실시간 유지

3. **리스크: 기능 확장으로 단순성 훼손 가능**  
   대응: 기본 작성 플로우는 단순 유지, 고급 기능은 점진적 노출

---

## 부록 C) 조사 기반 킬러피처 정리 + 아키텍트 개발 가이드 (KR)

> 범위 원칙: 본 가이드는 이번 조사 결과(Notes/Journal 경쟁 분석 + TaleUntold 현 아키텍처)만을 근거로 작성한다.

## C.1 킬러피처 Top 3 (우선순위)

### 1) Storyline Continuity Panel (작성 중 맥락 연속성 패널)

**왜 킬러인가**
- Notes는 "기록"은 강하지만, 작성 순간에 "내 이야기의 연결"을 적극적으로 보여주지 않는다.
- TaleUntold는 로컬 RAG와 스타일 컨텍스트가 있어 "연결된 성찰"을 제품 핵심 경험으로 만들 수 있다.

**사용자 가치**
- "오늘 기록"이 "장기 서사"로 이어진다는 체감 제공
- 반복 패턴/감정/주제의 자기 인식 강화

### 2) Reflection Delta Prompting (변화 중심 프롬프트)

**왜 킬러인가**
- 일반 메모 앱은 정적 기록 중심. TaleUntold는 "이전 대비 무엇이 바뀌었는지"를 질문할 수 있다.

**사용자 가치**
- 단순 일기 -> 성장 추적형 성찰로 전환
- 같은 스타일 내 장기 변화 포착

### 3) Private Explainability UI (로컬 AI 추천 이유 설명)

**왜 킬러인가**
- AI 추천이 블랙박스로 보이면 신뢰가 떨어진다.
- "왜 이 과거 기록을 보여줬는지"를 설명하면 프라이버시/신뢰 차별화 가능.

**사용자 가치**
- 추천 결과 납득도 증가
- 로컬-퍼스트 철학의 가시화

---

## C.2 아키텍트 결정문 (ADR 요약)

### ADR-C1: 경쟁 대응 핵심은 "범용 기능 추가"가 아니라 "성찰 품질 엔진" 강화다

**Status:** Proposed  
**Decision:** v1.4~v1.5 투자 우선순위를 Storyline/Delta/Explainability 3축으로 고정한다.

**Consequences**
- Positive: Notes와 직접 차별화되는 제품 정체성 강화
- Negative: 초기 구현 복잡도 증가 (검색/프롬프트/UX 동시 설계 필요)
- Neutral: 범용 노트 기능 parity는 최소한으로 유지

### ADR-C2: 모든 킬러피처는 로컬 퍼스트 경계 내에서 동작한다

**Status:** Proposed  
**Decision:** 핵심 생성/추천/설명은 온디바이스 데이터와 기존 서비스 계층 내에서 처리한다.

**Consequences**
- Positive: 개인정보 신뢰도 상승, 프로젝트 원칙과 정합
- Negative: 기기 성능/배터리 제약 고려 필요
- Neutral: 모델 품질 한계는 점진 개선 전략 필요

---

## C.3 서비스 경계 정의 (Developer Handoff)

### Service: `ContinuityService` (신규)
- **Responsibility:** 작성 중 현재 문맥과 관련된 과거 모먼트를 랭킹해 제공
- **Owns data:** 없음 (조회 전용)
- **Depends on:** `MomentRepository`, `RetrievalService`, `WritingStyleProfileRepository`
- **Exposes:** `relatedMoments(for draft: DraftContext) -> [RelatedMoment]`
- **Does NOT do:** UI 렌더링, Core Data 직접 변경

### Service: `ReflectionDeltaService` (신규)
- **Responsibility:** 현재 초안 vs 과거 기록 차이를 요약하고 delta 프롬프트 생성
- **Depends on:** `ContinuityService`, `PromptEngine`
- **Exposes:** `deltaPrompt(for draft: DraftContext) -> DeltaPromptOutput`
- **Does NOT do:** 엔트리 저장/수정

### Service: `RecommendationExplanationService` (신규)
- **Responsibility:** 추천 근거를 사용자 친화 텍스트로 생성
- **Depends on:** `ContinuityService` scoring metadata
- **Exposes:** `explain(recommendation: RelatedMoment) -> ExplanationText`
- **Does NOT do:** 모델 추론 결과 조작

### ViewModel 확장: `ComposerViewModel`
- `continuityItems: [RelatedMoment]`
- `deltaPrompt: DeltaPromptOutput?`
- `recommendationExplanation: String?`
- 초안 변경 debounce 후 서비스 호출, UI 상태 업데이트

---

## C.4 데이터 계약(초안)

### DTO: `DraftContext`
- `draftText: String`
- `title: String?`
- `tags: [String]`
- `persona: PersonaMode`
- `styleProfileID: UUID?`

### DTO: `RelatedMoment`
- `momentID: UUID`
- `title: String?`
- `snippet: String`
- `score: Double`
- `matchedSignals: [MatchSignal]`  // topic/tag/time-style 등

### DTO: `DeltaPromptOutput`
- `headline: String`      // 예: "지난주 대비 에너지 변화"
- `primaryPrompt: String`
- `followUpPrompt: String?`

### DTO: `ExplanationText`
- `shortReason: String`   // UI 1줄
- `detailReason: String?` // 확장 보기

---

## C.5 구현 순서 (권장)

### Step 1 — Continuity 기반 구축 (v1.4-a)
1. `ContinuityService` 인터페이스/기본 구현
2. `ComposerViewModel`에 related moments 상태 연결
3. 작성 화면 하단에 "관련 순간" 최소 UI 추가

### Step 2 — Delta Prompting 연결 (v1.4-b)
1. `ReflectionDeltaService` 구현
2. 기존 `PromptEngine`과 조합해 delta 문구 생성
3. composer에서 "변화 질문" 카드 노출

### Step 3 — Explainability 추가 (v1.4-c)
1. recommendation scoring reason 표준화
2. `RecommendationExplanationService` 구현
3. "왜 이 추천인가?" 인터랙션 추가

### Step 4 — Arc View 확장 (v1.5)
1. 관련 순간 누적 기반 theme/thread 추출
2. 아크 단위 요약 및 내보내기 연동

---

## C.6 성능/품질 가드레일

- 작성 중 서비스 호출 debounce: 500~800ms
- 초안 1회 업데이트당 연관 모먼트 계산 제한 시간: 300ms 목표
- 추천 결과 기본 개수: Top 3 (최대 5)
- 추천 없음 상태 UX를 정상 플로우로 설계 (에러처럼 보이지 않게)
- 장애 시 fail-safe: 작성/저장은 절대 블로킹하지 않음

---

## C.7 테스트 전략 (개발팀 기준)

### Unit Test
- `ContinuityService`: 랭킹 안정성, 빈 데이터 fallback
- `ReflectionDeltaService`: 비교 문구 생성 규칙
- `RecommendationExplanationService`: 이유 문구 일관성

### Integration Test
- composer 타이핑 -> debounce -> 추천 노출 파이프라인
- style/persona 변경 시 추천 결과 갱신
- 저장 시 추천 상태가 저장 플로우를 방해하지 않는지

### UX Acceptance
- 사용자가 추천 근거를 1탭 내 이해할 수 있는지
- 추천 카드가 작성 몰입을 방해하지 않는지

---

## C.8 릴리스 게이트 (PM + Architect 공동)

출시 전 아래 4개 모두 충족:

1. 추천/델타/설명 기능이 오프라인 환경에서 정상 동작
2. 추천 실패 시에도 작성/저장 성공률 저하 없음
3. 7일 재방문/작성 지속 지표가 기존 대비 개선 추세
4. 사용자 인터뷰에서 "기록 앱이 아니라 성찰 앱" 인식 확보

---

## C.9 Developer 실행 체크리스트

- [ ] 신규 서비스 3종 프로토콜 우선 정의
- [ ] ComposerViewModel 상태 확장 및 debounce 정책 반영
- [ ] 관련 순간/변화 질문/추천 이유 UI 컴포넌트 분리
- [ ] 로컬라이제이션 키(영/한) 추가
- [ ] 단위/통합 테스트 추가
- [ ] 성능 계측(로컬 텔레메트리) 이벤트 추가
