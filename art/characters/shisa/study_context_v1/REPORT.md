# Shisa studying/writing candidate

Generated one static keypose on 2026-10-28 using the built-in image generator. Identity reference is the first 128px frame of the existing Codex minipet Shisa idle sheet, preserved as `idle_reference.png`. This is a game candidate reference, not official artwork. Raw output is preserved as `raw.png`; hashes and measurements are in `review.json`.

Prompt: preserve the reference Shisa's creamy round body, small rounded ears, orange curly side mane and forehead mark, tiny paws and feet. Show one seated upright Shisa attentively studying/writing, slightly right-facing, with one tiny pencil and small open notebook immediately in front of its belly. No table, desk, chair or furniture, because the game supplies them. Entire body visible, exactly two paws and two feet, closed connected contours. Flat pastel fills, thin dark brown lines, no gradient, shadow, text or background. One centered pose on real transparency. Game reconstruction, not official art.

Processing only cropped the alpha bounds, uniformly resized to fit 112×104px and placed the feet on baseline 114px within a 128px transparent cell. No anatomy or raw pixels were redrawn. Body height excluding ear decorations is 84px. The normalized pose was visually checked: identity, notebook/pencil, two paws and two feet read clearly; no furniture was generated. Self-evaluation is 84/100 against the temporary minimum 75.

Study uses the new pose first. Exam and sticker work explicitly reuse the same writing pose as representative candidates. This is a static keypose rather than a multi-frame hand animation. Actual scene furniture contact remains a GUI integration check.

`test_shisa_study_context.gd` and `test_action_clips.gd` passed headless. This worker did not run GUI or commit changes.
