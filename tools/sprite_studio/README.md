# Sprite Studio (candidate pipeline)

`sprite_studio.py` takes one GPT generated PNG per frame, preserves the inputs, and creates review material and Godot handoff data. It never grants canon or distribution rights. The existing Canon Inspector and release gate remain authoritative for `godot/assets/generated/`.

Requires Python 3.9+ and Pillow. Uses only the Python standard library otherwise. JSON contracts are in `contracts/schemas/sprite_studio/`.

```sh
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio init-character --character my_character --name 'My Character'
```

Edit `art/sprite_studio/definitions/my_character.json` with the character canon, master image paths, source references and anchor geometry. Add `art/sprite_studio/animations/walk.json`:

```json
{"id":"walk","directions":["S"],"frame_count":4,"key_poses":[],"fps":6,"loop_mode":"loop","anchor_policy":"foot","transition_rules":{},"character_overrides":{}}
```

Place individual GPT PNGs in `art/sprite_studio/imports/` named `my_character__walk__S__00.png` through `03.png`. Alternatively place an `imports/manifest.json` with explicit file names and indices:

```json
{"character_id":"my_character","canon_version":"1","action":"walk","direction":"S","frames":[{"file":"frame_a.png","frame_index":0},{"file":"frame_b.png","frame_index":1},{"file":"frame_c.png","frame_index":2},{"file":"frame_d.png","frame_index":3}],"generation_metadata":{"model":"GPT image","prompt_id":"local-review-id"}}
```

Run the stages. The `--workspace` argument precedes the command. `--character`, `--action`, `--direction`, and `--batch-id` filter stage inputs. `approve` and `reject` require one `--batch-id` so an unrelated batch is never reviewed accidentally.

```sh
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio ingest --character my_character
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio validate --character my_character
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio preview --character my_character
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio status --character my_character
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio approve --batch-id BATCH_ID --reviewer HUMAN_NAME
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio build --character my_character
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio export-godot --character my_character
```

The command above creates a handoff manifest only. To generate a Godot 4 `SpriteFrames` resource in one command, specify the project and a new candidate output path:

```sh
python3 tools/sprite_studio/sprite_studio.py --workspace art/sprite_studio export-godot --character my_character --godot-project godot --godot-output res://assets/candidates/sprite_studio/my_character/sprite_frames.tres
```

This invokes `godot/scripts/sprite_studio/export_sprite_frames.gd` through the installed `godot` CLI (override with `--godot-bin`). It propagates Godot errors and confirms the `.tres` file exists. If Godot is unavailable, the handoff manifest remains available, but the command exits with an error and reports that SpriteFrames was not generated.

`sources/` stores untouched source copies with SHA-256. `reports/` stores JSON and HTML validation reports. `previews/` stores GIF, contact, overlays, and background checks. `exports/` stores normalized 128×128 frames, an action/direction sheet, metadata, and `godot_manifest.json`. The manifest contains absolute PNG paths plus action/direction/FPS/loop/duration. All these files are candidate material until the project's independent release gate passes. Re-running `build` refuses to overwrite existing output; `export-godot` reuses an identical manifest but refuses to overwrite a `.tres` file.

Automated checks cover PNG decoding, alpha, clipping suspicion, size/anchor variation, frame order/completeness, and duplicate or nearly identical frames. Source PNGs stay byte-for-byte unchanged. Validation, previews, and builds ignore alpha values 1–16 when finding the silhouette or placing the sprite; reports record the number of ignored pixels per frame. Appearance, anatomy, style, provenance, and rights remain human review items. `approve` is an explicit **batch candidate approval**, not permission to distribute a character image.

Test with `PYTHONPYCACHEPREFIX=/private/tmp/chiikawa_sprite_pycache python3 -m unittest discover -s tools/sprite_studio/tests -v`. Tests create synthetic drawings in a temporary directory; they are not GPT art or release assets. When `godot` is installed, the integration test creates one synthetic master and 14 frames (idle 2, walk 4, run 4, sleep 4), passes them through this CLI and the real headless Godot exporter, and reloads the saved SpriteFrames resource. Without `godot`, that integration test is explicitly skipped.

The local `art/sprite_studio/` workspace also contains an actual GPT handoff from the existing gray mob candidate: one Idle PNG and one first Walk PNG. The originals remain in `art/characters/residents/gray_mob_gpt_v1/`. Import and preview ran successfully. Idle requires review for a boundary warning. The original Walk batch fails completeness validation because its definition requires four frames and only frame 0 exists; that pose was also judged too subtle at game size.

A separate four-frame Walk S candidate, batch `gray_mob_walk_s_f2f75bdecb70`, passed technical validation with zero errors and warnings. Its source, motion references, game-size comparison, and review boundary are recorded in `art/characters/residents/gray_mob_gpt_v2/REPORT.md`. The current `imports/manifest.json` describes this batch. It has not been approved or built by Sprite Studio. For local visual review only, `build_gray_mob_village_preview.py` places 55px frames in `godot/assets/candidates/gray_mob_gpt_v2_runtime/`, and `CHIIKAWA_GRAY_MOB_PREVIEW=1` displays them on the first temporary resident while moving. `godot/tests/preview_gray_mob_village.gd` supplies a synthetic resident so the preview can be opened without a live Worker.
