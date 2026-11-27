---
name: chiikawa-orchestrator
description: Coordinate independent Chiikawa Agent Office implementation, asset, and regression tasks across appropriately sized models while keeping integration with the main agent.
---

# Project orchestration

The user has authorized ongoing model selection and parallel delegation to reduce elapsed time and token cost. Apply this workflow when a request contains independently executable work. Complete a small single-file task directly when delegation would cost more than the work.

Read `docs/HANDOFF.md`, the relevant `docs/ROADMAP.md` items, and `docs/MODULES.md` before dividing work. Keep the user's active scope and previously confirmed decisions in the handoff; do not reopen them.

For village design, world events, art, or animation, use [chiikawa-game-studio](../chiikawa-game-studio/SKILL.md). The senior game director delegates creative specialist work; the main agent retains user communication and runtime integration. Do not issue duplicate assignments to the director's specialists.

## Model choice

The user delegates model and reasoning selection to the director. Check the live dispatch tool's model list and available slots each round. These are routing defaults, not price or quality rankings.

| Assignment | Initial dispatch |
| --- | --- |
| Short lookup, routine command, or mechanical edit | Handle locally. For an independently useful larger batch, use `gpt-6.2-sol` with low reasoning. |
| Bounded GDScript feature or a regression with a reproduction | `gpt-6.2-sol` with medium reasoning |
| Native-window observations or sprite and map inspection | `gpt-6.1-terra` with medium reasoning when the worker has access to the required visual tool |
| Coupled simulation design, unclear concurrency or lifecycle failure | `gpt-6.2-astra` with high reasoning for the unresolved decision |

Reuse a worker that already knows the module when that avoids a fresh investigation. For a new worker with an explicit model, dispatch with `fork_turns="none"` and give only the workspace path, goal, owned files, dependencies, and acceptance check. Return findings and failing assertions rather than raw logs or copies of the briefs. If a model is unavailable, use the exposed equivalent. Retry a bounded failure on its owner; escalate the unresolved question when new evidence shows that the original scope or reasoning level is insufficient.

## Ownership and execution

- Keep one orchestrator active and stay within the tool's concurrency limit. Independent tasks may run concurrently; dependent tasks follow the producing task.
- Assign exact owned files or modules and list shared files the worker must not edit. Tell every worker they are not alone, to preserve existing changes, and to accommodate other work.
- Include the expected observable result, relevant source documents, a reproduction or targeted check, known environment limitations, and a no-commit/no-GUI boundary unless those actions are assigned.
- Workers load `coding-guardrails` before code investigation. Asset generation workers also read the project's image-concept skill and receive one element or action at a time.
- The orchestrator performs independent integration work while workers execute. Resolve shared-file changes centrally; do not edit a worker-owned file concurrently.
- Reuse an existing worker for related follow-up work. Avoid sending several agents to inspect the same question or using an extra agent solely to reconfirm the orchestrator's result.

## Integration and reporting

### Director review loop

1. The main agent gives the director the requested outcome, evidence from the current build, and constraints. The director turns those into observable acceptance criteria and assigns each independent task to a specialist with exclusive file ownership.
2. The specialist returns the changed files, check commands and results, visual evidence when applicable, and any unfinished item. The director marks each criterion Pass, Rework, or Blocked and records the evidence behind the decision.
3. For Rework, the director sends the responsible specialist a concrete defect, a reproduction or frame reference, and the check that must pass. Repeat assignment and review until every required criterion passes or a concrete dependency blocks it. Keep unaffected work going while a dependency is unresolved.
4. Map reviews include a map designer and the project's canon researcher persona. They check the whole view, route continuity and actual movement, and distinguish established story details from the game's invented map layout. Internal canon review is performed by that persona.
5. The main agent integrates accepted work and reports the combined result. Routine internal review and rework are decided by the director. Request user input only for scope decisions or dependencies the team cannot resolve.

Record each round as: criterion, owner, change/evidence, director decision, and next owner if rework is required.

Worker handoffs should contain changed paths, resulting behavior, exact checks and outcomes, and unresolved issues. Distinguish fixture checks from actual Live observations and candidate art from approved art.

Inspect the integration boundaries and run only checks justified by the combined changes. A passed fixture does not establish GUI quality or real-provider behavior. Update the relevant internal documentation once, from the orchestrator, and report remaining work plainly instead of declaring a partial result complete.
