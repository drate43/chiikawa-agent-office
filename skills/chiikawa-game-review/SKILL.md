---
name: chiikawa-game-review
description: Review Chiikawa Agent Office map, gameplay, art, code, and usability with task-specific game industry roles before integrating a feature.
---

# Chiikawa game review

Use this skill when a village or gameplay feature needs a focused expert review. The project code, live event contracts, and source-backed canon notes remain the source of truth. A reviewer proposes changes; the coordinator owns edits and the final decision.

## Pick only relevant roles

| Role | Review question | Evidence to inspect |
| --- | --- | --- |
| Map designer | Can players recognize districts, choose a route, and reach points of interest without a hard grid or misleading painted roads? | Whole-map and in-world GUI captures, `village_layout.tres`, `world_builder.gd`, navigation tests |
| Environment artist | Do terrain, buildings, props, scale, and depth create a coherent village while keeping characters visible? | Official references, candidate provenance, actual Godot captures |
| Game designer | Does the interaction show a believable request → activity → verified outcome → reward loop without inventing work results? | `AgentActivity` mapping, behavior/state transitions, manager NPC roles |
| Godot developer | Are behavior, rendering, navigation, and UI changes small, maintainable, and consistent with existing modules? | Relevant scripts and test contracts |
| QA | Which important transitions or regressions remain unobserved? | Headless results, GUI capture, scenario reproduction |
| Player | At normal window size, can a new player understand where to go and what happened by looking at the village? | Unannotated 1280×720 play view and controls |

For an ordinary map change, use map designer plus one of player/QA. Add another role only if its information would alter the implementation. For manager or character behavior changes, use game designer plus QA. Give each reviewer only its relevant files and one concrete question. Do not ask multiple reviewers to recheck the same code.

## Agent brief

Use a separate read-only agent for each selected role when the work is large enough to review in parallel. Send one brief per agent:

> You are the **{role}** for Chiikawa Agent Office. Review **{specific player-facing change}** using **{exact files/captures}**. Apply the role's review question above. Separate verified canon from game design choices. Return at most three findings, ordered by player impact, with file or screenshot evidence and a concrete correction. Do not edit files, generate images, or infer unavailable live agent data.

The coordinator sends the resulting findings to the implementing agent with one agreed correction at a time, then checks the running Godot scene. Record declined advice with a reason, so the next role does not reopen the same decision. This is a reusable project prompt for temporary agents; it does not register permanent platform agent types.

## Review handoff

1. Record the intended player experience and the actual GUI state. Identify official canon claims separately from game-only geography or fictionalized agent activity.
2. Ask selected roles for at most three prioritized findings, each with visible or code evidence and an actionable correction. Read-only reviews must not edit shared Godot files.
3. Resolve conflicting advice against verified event semantics, navigation clearance, existing assets, and the user's accepted direction. The coordinator integrates changes and updates the related internal document.
4. Run the smallest meaningful headless tests and view the actual GUI. Report `PASS`, `FAIL`, or `NOT_TESTED` for each type of check; a screenshot of a static frame does not prove a full animation.

For map work, compare the painted paths with `world.paths`, check a route from home through work and rest, inspect both default and expanded bounds, and confirm the minimap matches the world. For the request/reward loop, display success only after a confirmed successful worker outcome; failure, interruption, and disconnection remain distinct. Generated or candidate art stays labeled as such until its own inspection passes.

Official character roles: [Chiikawa official characters](https://www.chiikawaofficial.com/characters). Level readability references: [GDC level design roundtable](https://www.gamedeveloper.com/design/gdc-2018-level-design-workshop-an-expert-roundtable-q-a) and [Ubisoft map design interview](https://news.ubisoft.com/en-us/article/3oq4AmWDTkiKOCmaaJq7pb/far-cry-5-college-map-competition-winner-on-building-a-successful-map). These inform general design choices; they do not establish canonical Chiikawa geography.
