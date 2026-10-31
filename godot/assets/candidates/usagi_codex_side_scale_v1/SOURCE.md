# Usagi Codex side-view size candidate

This local runtime candidate copies the Usagi `running_right` and `running_left` rows from `codex_minipet_pack/usagi/` and enlarges each 128px frame uniformly by 1.15x. The frames are placed on 160×160 transparent cells around the source foot pivot `(64, 114)`, moved to `(80, 130)` so the existing centered-sprite offset keeps the feet on the same ground point.

`manifest.json` records source paths, source SHA-256 hashes, output hashes, frame count, cell size, pivot, and scale. The source files remain unchanged. This is an unapproved local candidate (`distribution_allowed: false`), not official Chiikawa art.

`cast_director.gd` uses these enlarged cells only for Usagi's east/west and diagonal Codex walk poses. It normalizes the body height while retaining the 160×160 canvas, so the larger side silhouette is not clipped by the former 128×128 frame. All other runtime animation frames receive transparent padding to the same 160×160 canvas without changing the source 128×128 asset contract.
