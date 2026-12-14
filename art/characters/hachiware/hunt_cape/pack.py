"""Pack only the new costume; use the existing contour pass in an isolated project."""
from pathlib import Path
import hashlib
import json
import shutil
import subprocess
import sys
import tempfile

root = Path.cwd()
here = Path(__file__).resolve().parent
out = Path(sys.argv[1]).resolve()
source = root/"godot/assets/candidates/hachiware_toon_v2"
target = out/"hachiware_hunt_v2"
with tempfile.TemporaryDirectory() as folder:
    project = Path(folder)
    (project/"project.godot").write_text("config_version=5\n")
    (project/"scripts").mkdir()
    shutil.copyfile(root/"godot/scripts/frame_geometry.gd",project/"scripts/frame_geometry.gd")
    shutil.copyfile(root/"art/characters/turns/pack_toon.gd",project/"pack_toon.gd")
    shutil.copyfile(here/"pack.gd",project/"pack.gd")
    subprocess.run(["godot","--headless","--path",folder,"--log-file",str(out/"pack.log"),
                    "--script","res://pack.gd","--",str(out),str(source)],check=True,timeout=90)


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


prefix = Path("art/characters/hachiware/hunt_cape")
manifest = {
    "character_id": "hachiware",
    "approval": "local_candidate",
    "distribution_allowed": False,
    "base": {str(path.relative_to(root)): sha(path) for path in (
        root/"art/characters/hachiware/solo_3d_v2/motions.blend",
        root/"art/characters/turns/pack_toon.gd",root/"godot/scripts/frame_geometry.gd",
        source/"walk.res",source/"hunting/action.json",source/"hunting/sheet.png")},
    "model": {str(prefix/"hunt_cape.blend"): sha(out/"hunt_cape.blend")},
    "build": {str(prefix/name):sha(here/name) for name in ("build.py","pack.gd","pack.py")},
    "assets": {name:sha(target/name) for name in
               ("walk.res","index.json","hunting/action.json","hunting/sheet.png")},
    "visual_review_only": {
        "https://www.anime-chiikawa.jp/images/episodes/217.jpg": "White mantle and two slanted tied ends below the chin.",
        "https://www.anime-chiikawa.jp/images/episodes/332.jpg": "Narrow band at the shoulders.",
        "https://www.anime-chiikawa.jp/images/episodes/343.jpg": "Flared white hem with short crease strokes."
    },
    "staging": "Mantle drape in profile and back, tail tuck and hem timing are local interpretations. No downloaded textures or frames."
}
(target/"SOURCE.json").write_text(json.dumps(manifest,indent=2)+"\n")
