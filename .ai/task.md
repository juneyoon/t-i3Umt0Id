# Multi-Role AI Workflow System
## 멀티 IDE · 멀티 모델 · 멀티 역할 협업 가이드

---

## 1. 개요: 왜 3계층 구조인가?

AI를 활용한 협업에서 가장 큰 문제는 **IDE마다 컨텍스트 로딩 방식이 다르다**는 점입니다.

| IDE | 역할 컨텍스트 로딩 방식 |
|---|---|
| **Cursor** | `.cursor/skills/` 자동 감지 (Agent가 스스로 적용) |
| **VS Code (Copilot)** | `#file:.ai/roles/*.md` 수동 참조 |
| **Windsurf** | `.windsurfrules` 자동 로드 |
| **Claude Desktop** | Project 지식 베이스에 역할 파일 업로드 → `[ROLE: X]` 태그 |
| **기타 IDE / 에이전트** | `AGENTS.md` 또는 역할 파일 수동 붙여넣기 |

이 문제를 해결하기 위해 **3계층 구조**를 사용합니다.

---

## 2. 3계층 아키텍처

```
Layer 1: 공통 베이스 (모든 IDE · 모델이 읽음)
└── .coding-standards.md        ← 기술 스택, 아키텍처, 커뮤니케이션 규칙

Layer 2: 역할 정의 파일 (IDE 무관, 모델 무관)
└── .ai/roles/
    ├── project-manager.md / project-manager.kr.md
    ├── architect.md / architect.kr.md
    ├── visual-designer.md / visual-designer.kr.md
    ├── developer.md / developer.kr.md
    ├── business-planner.md / business-planner.kr.md
    └── tester.md / tester.kr.md

Layer 3: IDE별 래퍼 (각 IDE의 네이티브 방식으로 역할 로드)
├── .cursor/skills/<role>/SKILL.md    ← Cursor 자동 감지
├── .github/copilot-instructions.md   ← VS Code Copilot
├── .windsurfrules                    ← Windsurf
└── AGENTS.md                         ← 기타 AI 에이전트 (Aider, Continue.dev, Claude Code)
```

**핵심 원칙:** `.ai/roles/*.md`가 **단일 진실 공급원(Single Source of Truth)**입니다.
IDE별 래퍼는 이 파일을 참조하는 얇은 wrapper일 뿐입니다.

---

## 3. 역할별 추천 AI 모델

| 역할 | 추천 모델 | 이유 |
|---|---|---|
| **Project Manager** | GPT-4.1 / Claude Opus | 장문 컨텍스트, 계획 수립 |
| **Business Planner** | GPT-4.1 / Claude Opus | 전략적 추론, 비즈니스 로직 |
| **Architect / CTO** | Claude Opus / o1 / o3 | 깊은 기술 추론, 트레이드오프 분석 |
| **Developer** | Claude Sonnet 3.7 | 코드 생성, 빠른 반응 |
| **Visual Designer** | Claude Sonnet | UI/UX 설명, 디자인 토큰 |
| **Tester / QA** | Claude Sonnet / GPT-4.1 | 테스트 계획, 결함 분석 |

---

## 4. IDE별 사용법

### Cursor
- `.cursor/skills/<role>/SKILL.md`를 Cursor가 자동 감지합니다.
- Agent 모드에서는 별도 지시 없이 적절한 역할이 자동 적용됩니다.
- 한국어 역할은 `SKILL.kr.md`로 제공됩니다.

### VS Code (GitHub Copilot)
- `.github/copilot-instructions.md`가 자동 로드됩니다.
- 채팅에서 역할을 전환하려면 `#file:` 구문을 사용합니다:
  ```
  #file:.ai/roles/architect.md
  인증 서비스 경계를 설계해줘.
  ```

### Windsurf
- `.windsurfrules`가 자동 로드됩니다.
- 채팅에서 `[ROLE: X]` 태그로 역할을 활성화합니다:
  ```
  [ROLE: Developer]
  ComposerViewModel에 voice input 재시도 로직을 추가해줘.
  ```

### Claude Desktop
- Project 지식 베이스에 `.coding-standards.md`와 `.ai/roles/` 파일들을 업로드합니다.
- `[ROLE: X]` 태그로 역할을 활성화합니다.
- PM/Architect 세션 → Claude Opus; Developer/Tester → Claude Sonnet.

### 기타 에이전트 (Aider, Continue.dev, Claude Code)
- `AGENTS.md`가 자동 감지됩니다.
- `[ROLE: X]` 태그로 역할을 활성화합니다.

---

## 5. 역할 전환 예시 (멀티 롤 워크플로우)

```
Step 1 — Business Planner (GPT-4.1)
[ROLE: Business Planner]
TaleUntold v1.3에 추가할 기능 PRD를 작성해줘.

Step 2 — Architect (Claude Opus)
[ROLE: Architect]
#file:.ai/roles/architect.md
위 PRD를 바탕으로 시스템 설계와 ADR을 작성해줘.

Step 3 — Developer (Claude Sonnet)
[ROLE: Developer]
위 ADR을 구현해줘. .coding-standards.md의 아키텍처 원칙을 따라줘.

Step 4 — Tester (Claude Sonnet)
[ROLE: Tester]
구현된 기능에 대한 테스트 계획과 XCTest 케이스를 작성해줘.
```

---

## 6. 핸드오프 프로토콜

역할을 전환할 때 다음 형식의 핸드오프 요약을 작성합니다:

```
## 핸드오프: [현재 역할] → [다음 역할]

완료된 항목:
  - [생산된 내용]

주요 결정 사항:
  - [결정 및 근거]

가정한 사항:
  - [가정]

[다음 역할]을 위한 미결 질문:
  - [질문] — 우선순위: [높음/중간/낮음]

산출물:
  - [파일 경로 또는 결과물 설명]
```

---

## 7. 파일 구조 참조

```
TaleUntold/ (워크스페이스 루트)
├── .coding-standards.md          ← Layer 1: 공통 베이스 (EN)
├── .coding-standards.kr.md       ← Layer 1: 공통 베이스 (KR)
├── .cursor/skills/               ← Layer 3: Cursor 자동 감지
│   ├── developer/SKILL.md (.kr.md)
│   ├── architect/SKILL.md (.kr.md)
│   ├── project-manager/SKILL.md (.kr.md)
│   ├── tester/SKILL.md (.kr.md)
│   ├── business-planner/SKILL.md (.kr.md)
│   └── visual-designer/SKILL.md (.kr.md)
├── .github/copilot-instructions.md  ← Layer 3: VS Code Copilot
├── .windsurfrules                   ← Layer 3: Windsurf
├── AGENTS.md / AGENTS.kr.md         ← Layer 3: 기타 에이전트
└── .ai/
    ├── task.md                      ← 이 파일 (시스템 설명)
    └── roles/                       ← Layer 2: 단일 진실 공급원
        ├── developer.md / .kr.md
        ├── architect.md / .kr.md
        ├── project-manager.md / .kr.md
        ├── tester.md / .kr.md
        ├── business-planner.md / .kr.md
        └── visual-designer.md / .kr.md
```
