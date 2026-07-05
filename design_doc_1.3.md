# TaleUntold 1.3 Design Recommendation

## Goal

Prepare TaleUntold for a broader global launch by refining the visual theme system so the app feels calm, trustworthy, premium, and widely approachable across cultures and lighting conditions.

The current theme set includes only `Night` and `Sepia`. Both are useful, but they are too narrow as the full visual strategy for version 1.3.

## Current Assessment

### What works

- The current dark presentation feels focused and private.
- The warm reading mode supports long-form reflection.
- The interface already communicates calmness and seriousness, which fits a journaling and legacy product.

### What is limiting

- The app does not offer a clear default light theme, which is a global expectation.
- `Sepia` feels niche and literary rather than universally modern.
- Accent color changes across themes weaken brand recognition.
- Primary actions do not stand out enough from surrounding cards and surfaces.
- The current visual system is calm, but it lacks a memorable brand signature.

## Recommendation Summary

For release 1.3, TaleUntold should move from a 2-theme system to a 3-theme system:

1. `Paper` as the default theme
2. `Night Studio` as the immersive writing theme
3. `Warm Journal` as the optional reading theme

This keeps the calm, reflective character of the product while making the app more accessible and more internationally launch-ready.

## Recommended Theme Strategy

### 1. Paper

Use `Paper` as the default launch theme.

Why:

- It matches global user expectations for productivity and journaling apps.
- It performs better in App Store screenshots and onboarding impressions.
- It feels premium and editorial without becoming sterile.
- It is easier for first-time users to trust and parse in bright environments.

Suggested palette:

- Background: `#F6F4EF`
- Surface: `#FFFFFF`
- Text: `#17181B`
- Muted Text: `#66707A`
- Accent: `#2E6F92`
- Divider: `#D8DDE3`

### 2. Night Studio

Keep the dark mode, but evolve it into a more intentional writing environment.

Why:

- Dark mode fits late-night writing sessions and privacy-oriented users.
- It supports the app's current calm and serious tone.
- It should feel less generic black and more like a crafted studio mode.

Suggested palette:

- Background: `#0D1016`
- Surface: `#171B22`
- Text: `#F3F5F8`
- Muted Text: `#9AA3B2`
- Accent: `#7FB2FF`
- Divider: `rgba(255,255,255,0.12)`

### 3. Warm Journal

Replace the `Sepia` positioning with `Warm Journal` or `Warm Paper`.

Why:

- The function is valuable, but the label `Sepia` feels dated.
- A softer warm theme is better for reading and memoir flows.
- This theme should feel human and reflective, not nostalgic by default.

Suggested palette:

- Background: `#F3E9D8`
- Surface: `#FBF6EE`
- Text: `#2C241B`
- Muted Text: `#6B5A49`
- Accent: `#2E6F92`
- Divider: `#D6C7B3`

## Brand Direction

### Keep one accent family across themes

The product should not feel like a different brand in each theme. For 1.3, use one primary accent family across all modes.

Recommendation:

- Use a restrained blue-teal accent family as the core brand signal.
- Allow brightness and saturation to shift by theme, but preserve the hue family.

Why:

- Blue-teal communicates trust, calm intelligence, and privacy.
- It works in both light and dark environments.
- It strengthens screenshot consistency and product recognition worldwide.

## UX Guidance for Key Surfaces

### Home

- Introduce a subtle top-area gradient or atmospheric tint to create visual identity.
- Keep the screen calm, but avoid a flat monochrome canvas.
- Make the primary action visually distinct from surrounding content.

### Writing and Editor Surfaces

- Prioritize text comfort above decorative styling.
- Maintain strong contrast for body text and prompt cards.
- Use theme changes to support mood, not to re-teach the interface.

### Navigation

- Strengthen the active tab state with a more obvious filled or tinted selection treatment.
- Preserve icon clarity and reduce ambiguity in low-contrast conditions.

### Cards and Empty States

- Keep cards soft and quiet.
- Ensure at least one strong point of emphasis per screen.
- Empty states should feel warm and guided rather than unfinished.

## Accessibility Requirements

Release 1.3 theme work should meet these baseline requirements:

- WCAG 2.1 AA contrast minimum for body text and controls.
- Do not rely on warmth alone to indicate state or priority.
- Keep tap targets at 44x44pt minimum.
- Verify selected navigation states in both dark and light environments.
- Ensure muted text remains readable in all three themes.

## Launch Recommendation

For worldwide launch, the safest and strongest configuration is:

- Default theme: `Paper`
- Optional themes: `Night Studio`, `Warm Journal`
- Shared brand accent: blue-teal family

This approach broadens appeal without losing the app's current emotional tone.

## Implementation Notes

For the current theme model in `TaleUntold/TaleUntold/Models/AppTheme.swift`, version 1.3 should:

1. Add a third theme for light-default presentation.
2. Rename `sepia` to a more modern, user-facing label.
3. Keep palette structure simple and token-driven.
4. Apply the same accent logic across navigation, cards, buttons, and input focus states.

## Decision

Ship release 1.3 with a globally friendly light-default theme system, not just dark and sepia. The app should feel private and reflective, but also contemporary, clear, and premium to first-time users worldwide.

---

## 1.3 디자인 권장안

### 목표

TaleUntold가 전 세계 사용자에게 더 자연스럽게 다가갈 수 있도록, 시각 테마 시스템을 정리해 차분하고 신뢰감 있으며 세련된 인상을 유지하면서도 다양한 문화권과 조명 환경에서 편안하게 사용할 수 있게 한다.

현재 테마는 `Night`와 `Sepia` 두 가지뿐인데, 둘 다 의미는 있지만 1.3의 전체 시각 전략으로는 범위가 좁다.

### 현재 평가

#### 좋은 점

- 현재의 다크 표현은 집중감과 프라이버시를 잘 전달한다.
- 따뜻한 읽기 모드는 긴 글을 읽고 반추하는 데 적합하다.
- 인터페이스는 이미 차분함과 진지함을 전달하며, 저널링과 레거시 성격의 제품과 잘 맞는다.

#### 한계

- 전 세계 사용자들이 기대하는 명확한 기본 라이트 테마가 없다.
- `Sepia`는 보편적인 현대성보다 다소 문학적이고 특정 취향에 가깝다.
- 테마마다 액센트 색이 달라져 브랜드 인식이 약해진다.
- 주요 액션이 주변 카드와 표면보다 충분히 강하게 보이지 않는다.
- 전체적으로 차분하지만, 기억에 남는 시각적 개성이 부족하다.

### 권장 요약

릴리스 1.3에서는 2개 테마 구조에서 3개 테마 구조로 확장하는 것이 좋다.

1. 기본 테마로 `Paper`
2. 몰입형 글쓰기용 `Night Studio`
3. 선택형 읽기 모드인 `Warm Journal`

이 구성은 제품의 차분하고 반추적인 분위기를 유지하면서도, 더 넓은 사용자층과 글로벌 출시 환경에 맞게 만든다.

### 권장 테마 전략

#### 1. Paper

`Paper`를 기본 출시 테마로 사용한다.

이유:

- 생산성과 저널링 앱에 대한 전 세계적인 기대와 잘 맞는다.
- 앱스토어 스크린샷과 온보딩 첫인상에서 더 유리하다.
- 지나치게 무미건조하지 않으면서도 고급스럽고 편집적인 느낌을 준다.
- 밝은 환경에서 처음 사용하는 사용자에게 더 신뢰감 있고 읽기 쉽다.

권장 팔레트:

- 배경: `#F6F4EF`
- 표면: `#FFFFFF`
- 텍스트: `#17181B`
- 보조 텍스트: `#66707A`
- 액센트: `#2E6F92`
- 구분선: `#D8DDE3`

#### 2. Night Studio

다크 모드는 유지하되, 보다 의도적인 글쓰기 환경으로 발전시킨다.

이유:

- 다크 모드는 야간 글쓰기와 프라이버시 지향 사용자에게 잘 맞는다.
- 현재 제품의 차분하고 진중한 톤을 유지할 수 있다.
- 단순한 검정색이 아니라, 정교하게 설계된 작업실 같은 인상을 주어야 한다.

권장 팔레트:

- 배경: `#0D1016`
- 표면: `#171B22`
- 텍스트: `#F3F5F8`
- 보조 텍스트: `#9AA3B2`
- 액센트: `#7FB2FF`
- 구분선: `rgba(255,255,255,0.12)`

#### 3. Warm Journal

`Sepia`의 포지셔닝을 `Warm Journal` 또는 `Warm Paper`로 바꾼다.

이유:

- 기능은 유용하지만, `Sepia`라는 이름은 다소 오래된 느낌이 있다.
- 더 부드러운 따뜻한 테마는 읽기와 회고 흐름에 적합하다.
- 향수를 앞세우기보다, 인간적이고 반추적인 분위기가 더 적절하다.

권장 팔레트:

- 배경: `#F3E9D8`
- 표면: `#FBF6EE`
- 텍스트: `#2C241B`
- 보조 텍스트: `#6B5A49`
- 액센트: `#2E6F92`
- 구분선: `#D6C7B3`

### 브랜드 방향

#### 모든 테마에서 하나의 액센트 계열 유지

제품은 테마마다 전혀 다른 브랜드처럼 느껴지면 안 된다. 1.3에서는 모든 모드에서 하나의 주된 액센트 계열을 유지한다.

권장 사항:

- 차분한 블루-틸 계열을 핵심 브랜드 신호로 사용한다.
- 테마별로 밝기와 채도는 조정하되, 색상 계열은 유지한다.

이유:

- 블루-틸은 신뢰, 차분한 지성, 프라이버시를 전달한다.
- 밝은 환경과 어두운 환경 모두에서 잘 작동한다.
- 스크린샷 일관성과 글로벌 제품 인지도를 높인다.

### 주요 화면 UX 가이드

#### Home

- 상단에 미세한 그라데이션이나 분위기 있는 색조를 넣어 시각적 개성을 만든다.
- 화면은 차분하게 유지하되, 완전히 평면적인 느낌은 피한다.
- 주요 액션은 주변 콘텐츠보다 더 분명하게 보여야 한다.

#### Writing / Editor

- 장식보다 텍스트 가독성을 우선한다.
- 본문과 프롬프트 카드의 대비를 충분히 확보한다.
- 테마는 분위기를 지원해야 하며, 인터페이스를 다시 배우게 해서는 안 된다.

#### Navigation

- 활성 탭 상태는 더 채워진 상태 또는 색조가 분명한 상태로 강화한다.
- 아이콘 가독성을 유지하고 저대비 환경에서도 구분이 쉬워야 한다.

#### Cards / Empty States

- 카드는 부드럽고 조용하게 유지한다.
- 각 화면에는 최소 하나의 강한 시각적 포인트가 있어야 한다.
- 빈 상태는 미완성처럼 보이기보다, 따뜻하고 안내적인 느낌이어야 한다.

### 접근성 요구사항

1. 본문 텍스트와 컨트롤은 WCAG 2.1 AA 대비 기준을 충족해야 한다.
2. 따뜻한 색감만으로 상태나 우선순위를 표현하지 않는다.
3. 탭 타겟은 최소 44x44pt를 유지한다.
4. 다크와 라이트 환경 모두에서 선택된 내비게이션 상태를 확인한다.
5. 보조 텍스트는 세 가지 테마 모두에서 충분히 읽혀야 한다.

### 출시 권장안

전 세계 출시를 고려하면 가장 안전하고 강한 구성은 다음과 같다.

- 기본 테마: `Paper`
- 선택 가능한 테마: `Night Studio`, `Warm Journal`
- 공통 브랜드 액센트: 블루-틸 계열

이 방식은 현재 제품의 감성을 잃지 않으면서도 더 넓은 시장에 적합하다.

### 구현 메모

현재 `TaleUntold/TaleUntold/Models/AppTheme.swift`의 테마 모델은 1.3에서 다음 방향으로 바뀌어야 한다.

1. 라이트 기본 테마용 세 번째 테마를 추가한다.
2. `sepia`를 더 현대적인 사용자 표시명으로 바꾼다.
3. 팔레트 구조는 단순하고 토큰 중심으로 유지한다.
4. 네비게이션, 카드, 버튼, 입력 포커스 상태에 동일한 액센트 로직을 적용한다.

### 최종 결정

릴리스 1.3은 다크와 세피아만 제공하는 구조가 아니라, 전 세계 사용자가 편하게 받아들일 수 있는 라이트 기본 테마 시스템으로 출시해야 한다. 제품은 프라이빗하고 반추적이어야 하지만, 동시에 현대적이고 분명하며, 첫인상부터 프리미엄하게 느껴져야 한다.