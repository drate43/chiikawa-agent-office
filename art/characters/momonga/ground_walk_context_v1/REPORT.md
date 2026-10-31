# モモンガ grounded side walk candidate

2026-10-28. This is an unapproved game reconstruction, not official motion evidence. User requested an approximate 75–80 point candidate. Self-review: 80/100. Four frames show small alternating grounded steps with an upright body and the large tail outside the belly. The face is a right-facing three-quarter view rather than strict profile. N/S retain the existing V1 art; the six side/diagonal directions use this gait (diagonals reuse the side view).

## Why replace the prior walk

`before_contact.png` compares V1 and Codex sources. V1 wraps the tail across the body. The Codex running row is an inclined, airborne/gliding pose rather than a grounded walk. A newly generated four-frame strip avoids changing the anatomy of those originals.

## Sources and processing

- Identity reference: `art/characters/momonga/hunt_context_v1/idle_reference.png` (existing local candidate, not official evidence).
- Built-in image generation requested one right-facing four-frame horizontal walking strip: upright round white body, pale-blue external tail behind, short alternating feet on one baseline, no flying membranes, no props, no ground shadow, transparent background, identical scale and identity across frames.
- Original output is preserved as `raw.png`; SHA-256 and each source crop are recorded in `godot/assets/candidates/momonga_ground_walk_context_v1/manifest.json`.
- `normalize.py` copies the raw output, removes alpha below 64, finds four separated character columns, uniformly resizes without body distortion, aligns feet at runtime pivot (80,130), and mirrors the intact frames for left movement. No anatomy pixels are painted locally. The raw output remains unchanged.
- `after_contact.png` is the inspected normalized source preview, not a live GUI capture.

## Runtime and validation

`cast_director.gd` applies this candidate during initial cast construction and again after Live Codex pet art replacement. Both retain the active front body's display size and ground pivot. It also uses the first frame for side idle to avoid a pose jump into the old flying art.

`test_momonga_ground_walk.gd` passed: startup/Live override, four frames at 6fps in six side directions, nonempty differing frames, no body/tail edge clipping, and feet at the runtime baseline. GUI movement quality still requires user observation.
