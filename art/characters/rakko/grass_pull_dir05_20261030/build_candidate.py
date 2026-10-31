"""DIR-05: existing Sprite Studio alpha crop / uniform fit / pivot only."""
import importlib.util
import json
from pathlib import Path
import sys

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[4]
WORK = Path(__file__).resolve().parent
OUT = ROOT / "godot/assets/candidates/rakko_grass_pull_dir05_20261030"
spec = importlib.util.spec_from_file_location("sprite_studio", ROOT / "tools/sprite_studio/sprite_studio.py")
studio = importlib.util.module_from_spec(spec)
sys.dont_write_bytecode = True
spec.loader.exec_module(studio)

def save_json(path, value):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(value, ensure_ascii=False, indent=2) + "\n")

def main():
    raw = OUT / "attempt_01_raw.png"
    master = ROOT / "godot/assets/candidates/rakko_front_back_walk_context_v1/walk_S_0.png"
    save_json(WORK / "definitions/rakko.json", {
        "id": "rakko", "canon_version": "local-unapproved-dir05", "default_frame_size": [128, 128],
        "anchor_config": {"x": 0.5, "y": 114 / 128, "max_width": 0.85, "max_height": 79 / 128},
        "downscale_filter": "lanczos"
    })
    save_json(WORK / "animations/grass_pull.json", {
        "id": "grass_pull", "directions": ["S"], "frame_count": 1, "fps": 1,
        "loop_mode": "once", "anchor_policy": "foot"
    })
    batch = {"character_id": "rakko", "action": "grass_pull", "direction": "S",
             "source_files": [{"path": str(raw), "sha256": studio.digest(raw), "frame_index": 0}]}
    frame_path = OUT / "grass_pull_s_00.png"
    if frame_path.exists():
        frames = [{"path": str(frame_path.resolve()), "sha256": studio.digest(frame_path), "frame_index": 0, "duration": 1.0}]
        positions = [{"frame_index": 0, "bbox": list(Image.open(frame_path).getchannel("A").getbbox()), "anchor": [64, 114]}]
    else:
        frames, positions = studio.normalize_batch(WORK, batch, OUT)
    pose = Image.open(frames[0]["path"]).convert("RGBA")
    padded = Image.new("RGBA", (160, 160))
    padded.alpha_composite(pose, (16, 16))
    padded.save(OUT / "grass_pull_S_preview_160.png")
    idle = Image.open(master).convert("RGBA")
    old_sheet = Image.open(ROOT / "godot/assets/candidates/rakko_action_clips/rakko_v1_field_work/sheet.png").convert("RGBA")
    old = Image.new("RGBA", (160, 160))
    old.alpha_composite(old_sheet.crop((0, 0, 128, 128)), (16, 16))
    gathering = Image.open(ROOT / "godot/assets/candidates/rakko_gathering_gpt_20261030/gathering_S_128.png").convert("RGBA")
    gather_pad = Image.new("RGBA", (160, 160))
    gather_pad.alpha_composite(gathering, (16, 16))
    panels = [("current idle", idle, 77 / 81), ("current pull", old, 0.917869),
              ("DIR-05 candidate", padded, 77 / 81), ("current gathering", gather_pad, 0.917869)]
    canvas = Image.new("RGBA", (640, 180), "#deedc7")
    draw = ImageDraw.Draw(canvas)
    for index, (label, image, scale) in enumerate(panels):
        scaled = image.resize((round(image.width * scale), round(image.height * scale)), Image.Resampling.LANCZOS)
        canvas.alpha_composite(scaled, (round(index * 160 + 80 - 80 * scale), round(145 - 130 * scale)))
        draw.text((index * 160 + 8, 10), label, fill="#304235")
    canvas.save(OUT / "comparison_1x.png")
    canvas.resize((1280, 360), Image.Resampling.NEAREST).save(OUT / "comparison_2x.png")
    checks = {"status": "unapproved_visual_review_pending", "canon_status": "invented", "distribution_allowed": False,
              "reference": {"path": str(master.relative_to(ROOT)), "sha256": studio.digest(master)},
              "suggested_display_scale": 77 / 81, "normalization": "Sprite Studio normalize_batch; alpha<=16 ignored, uniform scale, foot pivot",
              "positions": positions, "frames": frames, "files": {}}
    for path in sorted(OUT.glob("*.png")):
        if path.name.startswith("comparison_"):
            info = {"path": str(path), "role": "opaque presentation comparison, not runtime sprite", "size": list(Image.open(path).size)}
        else:
            info, _ = studio.image_metrics(path)
        info["sha256"] = studio.digest(path)
        checks["files"][path.name] = info
    save_json(OUT / "checks.json", checks)
    print(json.dumps({"files": list(checks["files"]), "frames": frames, "positions": positions}, indent=2))

if __name__ == "__main__":
    main()
