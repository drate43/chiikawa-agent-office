# Usagi studying candidate

Generated one static studying/writing keypose with the built-in image generator on 2026-10-28. Reference: first 128px frame of `codex_minipet_pack/usagi/idle.png`, copied as `idle_reference.png`. The reference is a game candidate, not official artwork. Raw output is preserved as `raw.png`; hashes and measurements are in `review.json`.

Prompt: preserve the reference Usagi identity, cream body, long upright ears, tiny paws and feet, face and thin closed brown outline. Show one Usagi sitting upright studying, looking down at a small open book on a low surface immediately before the belly, holding a tiny pencil. Front three-quarter view, slightly right. Entire character visible, round compact body, exactly two feet and two paws, no extra limbs. Flat pastel fills, no gradient, shadow, text or background. One centered pose with transparent background and generous margins. Game reconstruction, not official art.

Deterministic processing only cropped the alpha bbox, uniformly resized the total height to 104px and aligned it to baseline 114px on a 128px canvas. Original art was not changed. Body height excluding ears is 72px. At game size the book and pencil remain readable; visible anatomy is sound. Self-evaluation: 81/100 against the temporary minimum of 75. The style has slightly thicker outlines than the source.

The `context_studying` clip is the primary studying pose. Exam and sticker work explicitly reuse the same writing image as temporary representative pictures. The table/book is baked into the image, so final furniture contact still needs scene review. It is a static keypose, not a multi-frame hand animation.

`test_usagi_study_context.gd` and `test_action_clips.gd` passed headless. GUI inspection was not performed by this worker.
