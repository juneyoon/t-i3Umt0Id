# [ROLE: Architect] 조사 기반 킬러피처 아키텍트 개발 가이드 (v1.4+)

Date: 2026-04-26  
Status: Proposed  
Audience: Architect, Developer, PM, QA

## 1. 목적

본 문서는 iOS Notes/Journal 경쟁 조사 결과를 기반으로, TaleUntold가 "범용 메모 앱"이 아닌 "성찰 중심 서사 앱"으로 이기기 위한 킬러피처를 정의하고, 개발팀이 바로 구현 가능한 아키텍처 가이드를 제공한다.

---

## 2. 조사 기반 인사이트 요약

### 2.1 Apple Notes/Journal의 강점
- 매우 빠른 캡처 진입
- 인라인 이미지 포함 저마찰 작성 경험
- 태그/검색/정리의 범용성
- 네이티브 신뢰와 멀티 디바이스 연속성

### 2.2 TaleUntold의 승부 포인트
- 의미 기반 과거 기억 회수(Local RAG)
- 스타일/페르소나 기반 성찰 프롬프트
- 로컬 퍼스트 프라이버시 신뢰
- "기록 저장"이 아닌 "삶의 서사 이해" 경험

---

## 3. 킬러피처 우선순위 (조사 기반)

## P0 (Must-Win Core)

### KF-1) Storyline Continuity Panel
작성 중 현재 초안과 연결된 과거 순간(related moments)을 실시간 제시.

**Expected Impact**
- 작성 몰입 유지
- 엔트리 간 연속성 강화
- 7-day retention 개선

### KF-2) Reflection Delta Prompting
현재 내용과 과거 기록의 차이를 기반으로 "변화 질문"을 생성.

**Expected Impact**
- 단순 기록 -> 성장 성찰 전환
- 프롬프트 체감 가치 상승

### KF-3) Private Explainability UI
추천 이유를 간결하게 설명("왜 이 기록이 지금 관련 있는지").

**Expected Impact**
- AI 신뢰도 증가
- 로컬 퍼스트 가치의 가시화

## P1 (Defensibility)

### KF-4) Chapter/Arc View
개별 엔트리를 장기 아크(주제/전환점/미해결 실마리)로 재구성.

### KF-5) Reflection Rhythm
주간/월간 성찰 리듬 카드(개인 추세, 반복 주제, 변화 요약).

---

## 4. 아키텍처 원칙 (본 기능군)

1. **Local-first 유지**: 네트워크 의존 없음.
2. **Interface-first**: ViewModel은 프로토콜만 참조.
3. **Fail-safe**: 추천 실패가 작성/저장을 막지 않음.
4. **Low-latency**: 작성 중 상호작용은 sub-second 목표.
5. **Schema-minimal**: v1.4에서는 가능한 스키마 변경 최소화.

---

## 5. 서비스 경계 정의

### Service: `ContinuityServiceProtocol`
Responsibility: Draft 문맥 기준 related moments 제공

- Input: `DraftContext`
- Output: `[RelatedMoment]`
- Depends on: `MomentRepository`, `RetrievalService`, `TagRepository`
- Does NOT do: UI 상태관리, 저장 처리

### Service: `ReflectionDeltaServiceProtocol`
Responsibility: 현재 초안 vs 과거 엔트리의 변화 요약 + 프롬프트 생성

- Input: `DraftContext`, `[RelatedMoment]`
- Output: `DeltaPromptOutput`
- Depends on: `PromptEngine`, `ContinuityService`
- Does NOT do: 엔트리 mutate

### Service: `RecommendationExplanationServiceProtocol`
Responsibility: 추천 근거를 사용자 친화 텍스트로 변환

- Input: `RelatedMoment`
- Output: `ExplanationText`
- Depends on: continuity scoring metadata
- Does NOT do: 추천 랭킹 자체 결정

---

## 6. 데이터 계약 (초안)

```swift
struct DraftContext {
    let title: String?
    let draftText: String
    let tags: [String]
    let persona: PersonaMode
    let writingStyleID: UUID?
}

struct RelatedMoment {
    let momentID: UUID
    let title: String?
    let snippet: String
    let score: Double
    let matchedSignals: [MatchSignal]
}

enum MatchSignal {
    case semantic
    case tagOverlap
    case styleMatch
    case temporalProximity
}

struct DeltaPromptOutput {
    let headline: String
    let primaryPrompt: String
    let followUpPrompt: String?
}

struct ExplanationText {
    let shortReason: String
    let detailReason: String?
}
```

---

## 7. Composer 통합 설계

Target files:
- `TaleUntold/TaleUntold/ViewModels/ComposerViewModel.swift`
- `TaleUntold/TaleUntold/Views/Home/ComposerView.swift`

### ViewModel 상태 확장
- `relatedMoments: [RelatedMoment]`
- `deltaPrompt: DeltaPromptOutput?`
- `selectedRelatedMoment: RelatedMoment?`
- `explanationText: ExplanationText?`
- `isComputingContinuity: Bool`

### 호출 정책
- 본문 변경 시 650ms debounce 후 continuity pipeline 실행
- 입력 길이 최소 임계치(예: 24자) 미만이면 계산 skip
- 취소 토큰(Task cancel)로 stale 결과 폐기

### UI 배치
- Body 하단 또는 Footer 상단에 `Continuity Panel`
- 추천 카드 탭 시 `왜 이 추천인가` bottom sheet
- Delta prompt는 prompt banner 바로 아래 보조 카드로 노출

---

## 8. 성능 목표 및 SLO

1. Draft 변경 후 추천 카드 첫 렌더 <= 300ms (warm path)
2. 추천/설명 실패율 <= 2% (비정상 데이터 제외)
3. 추천 기능 활성화 상태에서도 타이핑 FPS 저하 체감 없음
4. 5,000 moments 데이터셋에서 연산 예산 800ms 내 준수

---

## 9. 에러/엣지 케이스 정책

1. 과거 모먼트 없음 -> 빈 상태 카드("아직 연결할 기록이 없어요")
2. 스코어 낮음 -> 추천 미노출(노이즈 방지)
3. 스타일 정보 누락 -> persona fallback
4. repository/read 실패 -> 로깅 + 조용한 degrade
5. 저장 동시성 충돌 -> continuity 작업 취소 후 저장 우선

---

## 10. 구현 로드맵

## Sprint A (1주): Continuity foundation
- 프로토콜 3종 추가
- `ContinuityService` v1 구현
- composer에 read-only related moments 카드 노출
- 단위 테스트 작성

## Sprint B (1주): Delta prompting
- `ReflectionDeltaService` 구현
- prompt engine 연결
- delta card UX 연결
- 회귀 테스트 작성

## Sprint C (1주): Explainability + polish
- 추천 근거 문구 생성기 구현
- bottom sheet 추가
- 성능 튜닝 및 telemetry 이벤트 추가

---

## 11. 테스트 가이드 (Developer/QA)

### Unit
- Continuity ranking deterministic 보장
- Delta prompt 생성 규칙 검증
- Explanation 텍스트 포맷 검증

### Integration
- typing -> debounce -> related moments 표시
- style switch 시 추천 결과 즉시 재계산
- save 수행 시 추천 파이프라인이 저장을 블로킹하지 않음

### UI
- 추천 카드 접근성 라벨
- "왜 이 추천인가" 시트 표시/닫기
- 다크/라이트/웜 테마 가독성

---

## 12. 계측 지표 (Release Gate)

1. Composer open -> first input 시간
2. Continuity panel 노출율/클릭율
3. Delta prompt 적용율
4. 추천 근거 확인율
5. 7-day journaling return 개선폭

---

## 13. 리스크 및 완화

1. **추천 품질 편차**
   - Mitigation: top-K + minimum score threshold + 품질 로그

2. **UI 복잡도 증가**
   - Mitigation: progressive disclosure, 기본 작성 플로우 우선

3. **성능 저하**
   - Mitigation: debounce, cancellation, background compute

4. **기대치 과상승**
   - Mitigation: 추천 문구 톤을 "제안" 중심으로 제한

---

## 14. 개발 착수 체크리스트

- [ ] `ContinuityServiceProtocol` / `ReflectionDeltaServiceProtocol` / `RecommendationExplanationServiceProtocol` 정의
- [ ] `ComposerViewModel` 상태/비동기 파이프라인 확장
- [ ] composer UI 컴포넌트 3종 분리(related/delta/explain)
- [ ] Localized strings (EN/KR) 추가
- [ ] XCTest 단위/통합 테스트 추가
- [ ] TelemetryRepository 이벤트 키 합의

---

## 15. Handoff: Architect -> Developer

Completed:
- 조사 기반 킬러피처 우선순위 정의(P0/P1)
- 서비스 경계, 데이터 계약, 통합 설계, 로드맵 정의

Key decisions:
- 경쟁 parity보다 narrative intelligence에 투자
- 로컬 퍼스트 경계 유지
- 작성 경험 블로킹 없는 fail-safe 파이프라인 적용

Assumptions:
- 기존 Retrieval/PromptEngine 모듈 재사용 가능
- Core Data 스키마 변경 없이 v1.4 1차 출시 가능

Open questions for Developer:
- debounce 시간(650ms) 최적값 검증 필요
- 추천 카드 기본 노출 개수(3 vs 5) 실험 필요
- Delta prompt 텍스트 길이 상한 UI 정책 확정 필요
