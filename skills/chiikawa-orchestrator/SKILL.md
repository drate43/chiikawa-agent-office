---
name: chiikawa-orchestrator
description: Coordinate independent Chiikawa Agent Office implementation, asset, and regression tasks across appropriately sized models while keeping integration with the main agent.
---

# Project orchestration

The user has authorized ongoing model selection and parallel delegation to reduce elapsed time and token cost. Apply this workflow when a request contains independently executable work. Complete a small single-file task directly when delegation would cost more than the work.

Read `docs/HANDOFF.md`, the relevant `docs/ROADMAP.md` items, and `docs/MODULES.md` before dividing work. Keep the user's active scope and previously confirmed decisions in the handoff; do not reopen them.

For village design, world events, art, or animation, use [chiikawa-game-studio](../chiikawa-game-studio/SKILL.md). The senior game director delegates creative specialist work; the main agent retains user communication and runtime integration. Do not issue duplicate assignments to the director's specialists.

## Model choice

Check the models currently exposed by `collaboration.spawn_agent`; use available equivalents when names change.

| Work | Model preference |
| --- | --- |
| Bounded log extraction, inventory, simple mechanical edits | `gpt-6-luna`, low or medium reasoning |
| Well-specified implementation or fixture repair | `gpt-6.1-terra` or `gpt-6.1-sol`, medium reasoning |
| Unexplained runtime bugs or coupled design decisions | `gpt-6-astra`, high reasoning |

Use the least expensive suitable option. Reserve deeper models for uncertainty rather than routine file edits. When overriding the model, use `fork_turns="none"` and send a self-contained, minimal handoff instead of the entire conversation.

## Ownership and execution

- Keep one orchestrator active and stay within the tool's concurrency limit. Independent tasks may run concurrently; dependent tasks follow the producing task.
- Assign exact owned files or modules and list shared files the worker must not edit. Tell every worker they are not alone, to preserve existing changes, and to accommodate other work.
- Include the expected observable result, relevant source documents, a reproduction or targeted check, known environment limitations, and a no-commit/no-GUI boundary unless those actions are assigned.
- Workers load `coding-guardrails` before code investigation. Asset generation workers also read the project's image-concept skill and receive one element or action at a time.
- The orchestrator performs independent integration work while workers execute. Resolve shared-file changes centrally; do not edit a worker-owned file concurrently.
- Reuse an existing worker for related follow-up work. Avoid sending several agents to inspect the same question or using an extra agent solely to reconfirm the orchestrator's result.

## Integration and reporting

Worker handoffs should contain changed paths, resulting behavior, exact checks and outcomes, and unresolved issues. Distinguish fixture checks from actual Live observations and candidate art from approved art.

Inspect the integration boundaries and run only checks justified by the combined changes. A passed fixture does not establish GUI quality or real-provider behavior. Update the relevant internal documentation once, from the orchestrator, and report remaining work plainly instead of declaring a partial result complete.
