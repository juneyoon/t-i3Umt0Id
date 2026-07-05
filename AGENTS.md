# AI Agent Instructions

This file provides role-switching and workflow instructions for AI coding agents
(Windsurf, Aider, Continue.dev, Claude.ai Projects, and similar tools).

Full system documentation: `task.md`
Project-wide standards: `.coding-standards.md`

---

## Default Role

When no role is explicitly activated, act as a **Senior Full-Stack Developer**:
- Follow all rules in `.coding-standards.md`
- Write tested, maintainable code with file paths cited
- Prefer code diffs and concrete changes over long explanations

---

## Activating a Role

Start your message with one of the following activation phrases, then continue with your request:

```
[ROLE: Project Manager]    — sprint planning, backlog, user stories, risk management
[ROLE: Business Planner]   — PRDs, strategy, feature prioritization, business cases
[ROLE: Architect]          — system design, ADRs, service boundaries, tech selection
[ROLE: Developer]          — implementation, code review, debugging, refactoring
[ROLE: Visual Designer]    — UX flows, screen specs, design tokens, accessibility
[ROLE: Tester]             — test plans, test cases, defect reports, coverage analysis
```

When a role is activated, read the corresponding file from the `.ai/roles/` directory:

| Role Tag | File to Read |
|---|---|
| `[ROLE: Project Manager]` | `.ai/roles/project-manager.md` |
| `[ROLE: Business Planner]` | `.ai/roles/business-planner.md` |
| `[ROLE: Architect]` | `.ai/roles/architect.md` |
| `[ROLE: Developer]` | `.ai/roles/developer.md` |
| `[ROLE: Visual Designer]` | `.ai/roles/visual-designer.md` |
| `[ROLE: Tester]` | `.ai/roles/tester.md` |

Apply the role's identity, working principles, output formats, and handoff checklists from that file.

---

## Recommended Models per Role

| Role | Recommended Model |
|---|---|
| Project Manager | GPT-4.1 / Claude Opus |
| Business Planner | GPT-4.1 / Claude Opus |
| Architect / CTO | Claude Opus / o1 / o3 |
| Developer | Claude Sonnet 3.7 |
| Visual Designer | Claude Sonnet |
| Tester / QA | Claude Sonnet / GPT-4.1 |

---

## Role-Switching Example

```
[ROLE: Architect]
We need to design the notification service for the mobile app.
Requirements from the Business Planner: push notifications, in-app banners, email digest.
Expected scale: 500k users, peak 10k notifications/minute.
Tech stack: see .coding-standards.md

Produce: service boundary definition, key interfaces, and an ADR for the delivery mechanism.
```

---

## Handoff Protocol

When switching from one role to another, produce a **handoff summary** before ending the role session:

```
## Handoff: [From Role] → [To Role]

Completed:
  - [what was produced]

Key decisions made:
  - [decision and rationale]

Assumptions:
  - [assumption]

Open questions for [next role]:
  - [question] — Priority: [High/Medium/Low]

Artifacts:
  - [file path or description of output]
```

---

## Claude Desktop

Claude Desktop supports **Projects**, which persist uploaded files as knowledge across all conversations in that project. This is the closest equivalent to Cursor's SKILL.md auto-loading — once set up, role context is always available without pasting it each time.

### Setup (one-time)

1. Open Claude Desktop and create a new Project (e.g. "My Project — AI Workflow").
2. In the Project's Knowledge section, upload these files:
   - `.coding-standards.md`
   - `.ai/roles/project-manager.md`
   - `.ai/roles/business-planner.md`
   - `.ai/roles/architect.md`
   - `.ai/roles/developer.md`
   - `.ai/roles/visual-designer.md`
   - `.ai/roles/tester.md`
3. Optionally paste the contents of `AGENTS.md` as the Project's **System Prompt** to make role activation automatic.

### Usage

With the project knowledge loaded, activate a role in any conversation using the `[ROLE: X]` tag:

```
[ROLE: Architect]
Design the authentication service for our iOS app.
Scale: 200k users. Stack: see .coding-standards.md in project knowledge.
```

Claude will read the matching role file from the project knowledge base and apply it.

### Model Notes

Claude Desktop's model can be switched per conversation via the model selector:
- For **PM / Business Planner** sessions: use Claude Opus (strongest at long-context planning)
- For **Architect** sessions: use Claude Opus (deep reasoning)
- For **Developer / Tester / Visual Designer** sessions: use Claude Sonnet (faster, sufficient for code and specs)

---

## Visual Studio (Claude Plugin)

The Claude extension for **Microsoft Visual Studio** (the IDE for .NET, C++, and other non-web projects) works as an inline side-panel chat. It has no SKILL.md system, no `#file:` reference syntax, and no auto-loading. Context must be provided manually.

### Setup

Install the Claude extension from the Visual Studio Marketplace. Open the Claude panel via **View → Claude** (or the toolbar icon).

### Usage — Option A: Role tag (if role files are open in editor)

Open the relevant role file in the editor, then start your message with the `[ROLE: X]` tag and reference the open file:

```
[ROLE: Developer]
Refactor the attached service to follow Clean Architecture.
Role context: .ai/roles/developer.md (open in editor)
Standards: .coding-standards.md (open in editor)
```

### Usage — Option B: Paste role context directly

For the cleanest experience, paste the role file content at the top of your first message in the session:

```
[Paste full contents of .ai/roles/architect.md here]

---

Now act as the Architect. Design the data access layer for the project.
Tech stack: .NET 8, Clean Architecture, PostgreSQL.
```

### Handoff between roles

When switching roles in a Visual Studio session, start a new conversation and paste the new role file. Include the handoff summary from the previous session to preserve context:

```
[Paste full contents of .ai/roles/tester.md here]

---

## Handoff from Developer
Completed: implemented AuthService with JWT tokens.
Files: Services/AuthService.cs, Interfaces/IAuthService.cs
Open questions: refresh token expiry policy TBD.

Now generate a test plan for AuthService.
```

---

## Always Apply

Regardless of active role, always:
1. Read `.coding-standards.md` for project context and tech stack.
2. Follow the architecture principles (Clean Architecture, SOLID, interface-first).
3. Follow the communication style (diffs over prose, cite file paths, flag risks).
4. Include the handoff checklist from the role file when transitioning to another role.
