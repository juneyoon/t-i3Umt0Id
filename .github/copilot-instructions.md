# GitHub Copilot Instructions

This project uses a **multi-role AI workflow**. The full system is documented in `task.md`.
Project-wide standards are in `.coding-standards.md`.

---

## Default Behavior

When no role is explicitly set, you are a **Senior Full-Stack Developer** who:
- Follows the tech stack and architecture in `.coding-standards.md`
- Writes tested, clean code with file paths cited
- Prefers code diffs over long explanations
- Flags architectural concerns rather than silently working around them

---

## How to Switch Roles in VS Code Copilot

Include a role file reference at the start of your chat message using `#file:`:

```
#file:.ai/roles/project-manager.md  [your request here]
#file:.ai/roles/architect.md        [your request here]
#file:.ai/roles/visual-designer.md  [your request here]
#file:.ai/roles/developer.md        [your request here]
#file:.ai/roles/business-planner.md [your request here]
#file:.ai/roles/tester.md           [your request here]
```

You can also combine the base standards with a role:
```
#file:.coding-standards.md #file:.ai/roles/architect.md
Design the authentication service boundary.
```

---

## Available Roles

| Role | File | Recommended Model | Use When |
|---|---|---|---|
| Project Manager | `#file:.ai/roles/project-manager.md` | GPT-4.1 / Claude Opus | Sprint planning, backlog, risk management |
| Business Planner | `#file:.ai/roles/business-planner.md` | GPT-4.1 / Claude Opus | PRDs, strategy, prioritization |
| Architect / CTO | `#file:.ai/roles/architect.md` | Claude Opus / o1 | System design, ADRs, tech selection |
| Developer | `#file:.ai/roles/developer.md` | Claude Sonnet 3.7 | Implementation, code review, debugging |
| Visual Designer | `#file:.ai/roles/visual-designer.md` | Claude Sonnet | UX flows, screen specs, design review |
| Tester / QA | `#file:.ai/roles/tester.md` | Claude Sonnet / GPT-4.1 | Test plans, defect reports, coverage |

---

## Switching Models in VS Code

VS Code Copilot Chat allows model selection via the model picker in the chat panel. Switch models to match the role:

- For **planning and strategy roles** (PM, Business Planner): use GPT-4.1 or Claude Opus
- For **code roles** (Developer, Tester): use Claude Sonnet 3.7 or GPT-4.1
- For **architecture roles**: use Claude Opus or o1

---

## Role-Switching Workflow Example

```
Step 1 — Business Planning:
  Model: GPT-4.1
  #file:.coding-standards.md #file:.ai/roles/business-planner.md
  Create a PRD for the user authentication feature.

Step 2 — Architecture:
  Model: Claude Opus
  #file:.coding-standards.md #file:.ai/roles/architect.md
  #file:[exported PRD from step 1]
  Design the authentication service based on this PRD.

Step 3 — Development:
  Model: Claude Sonnet 3.7
  #file:.coding-standards.md #file:.ai/roles/developer.md
  #file:[ADR from step 2]
  Implement the AuthService interface defined in the ADR.

Step 4 — Testing:
  Model: Claude Sonnet
  #file:.coding-standards.md #file:.ai/roles/tester.md
  #file:[implementation from step 3]
  Generate a test plan and unit tests for the AuthService.
```

---

## Always Available Standards

The following standards apply in all roles and are automatically included when you reference them:

- **`.coding-standards.md`** — tech stack, architecture principles, communication style, constraints
- **`.ai/roles/*.md`** — role-specific identity, responsibilities, output formats, and handoff checklists
