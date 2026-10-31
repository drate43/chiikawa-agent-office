#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Normalize five explicitly selected ambient art candidates; never redraw source art."""

import hashlib
import json
import statistics
import sys
from collections import deque
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
REFERENCE = ROOT / "art/runtime_references/20261029"
JOBS = [
    ("chiikawa", "sing", "ambient_sing_20261029/raw/sing_2x2_source.png", (80, 170, 560, 370), (0, 45, 160, 100), 3.0),
    ("usagi", "bundle", "ambient_closed_bundle_20261029/raw/bundle_2x2_source.png", (150, 220, 560, 390), (30, 68, 130, 108), 3.0),
    ("hachiware", "listen", "ambient_listen_20261029/raw/listen_2x2_source.png", (110, 250, 570, 400), (40, 65, 120, 110), 2.5),
    ("rakko", "coffee", "ambient_coffee_20261029/raw/coffee_2x2_source.png", (100, 170, 550, 330), (35, 55, 125, 100), 2.5),
    ("gray", "walk_e", "", None, None, 5.0),
    *[("gray", "walk_" + direction, "", None, None, 5.0) for direction in ("s", "n", "se", "ne")],
]


def sha(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def clean_alpha(image):
    """Keep the main connected alpha component, dropping only transparent noise."""
    alpha = image.getchannel("A").point(lambda a: a if a > 16 else 0)
    pixels = alpha.load()
    remaining = {(x, y) for y in range(image.height) for x in range(image.width) if pixels[x, y]}
    largest = set()
    while remaining:
        seed = remaining.pop()
        component = {seed}
        queue = deque([seed])
        while queue:
            x, y = queue.popleft()
            for neighbor in ((x-1, y), (x+1, y), (x, y-1), (x, y+1)):
                if neighbor in remaining:
                    remaining.remove(neighbor)
                    component.add(neighbor)
                    queue.append(neighbor)
        if len(component) > len(largest):
            largest = component
    mask = Image.new("L", image.size)
    target = mask.load()
    for x, y in largest:
        target[x, y] = pixels[x, y]
    result = image.copy()
    result.putalpha(mask)
    return result


def face_run(image, roi, character):
    """Longest contiguous face-color span in a reviewed head-only ROI."""
    pixels = image.load()
    best = (0, 0, 0)
    for y in range(roi[1], roi[3]):
        run = 0
        for x in range(roi[0], roi[2]):
            r, g, b, a = pixels[x, y]
            pale = r > 215 and g > 205 and b > 195
            cream = r > 210 and g > 185 and b > 120 and r > b + 8
            match = a > 128 and (pale if character in ("chiikawa", "hachiware") else cream)
            run = run + 1 if match else 0
            if run > best[0]:
                best = (run, (x + 1 + x + 1 - run) / 2, y)
    if not best[0]:
        raise ValueError("No face-color run in reviewed ROI")
    # Eyes/mouth can split a color run; anchor to the full face span on that row.
    face_x = []
    for x in range(roi[0], roi[2]):
        r, g, b, a = pixels[x, best[2]]
        pale = r > 215 and g > 205 and b > 195
        cream = r > 210 and g > 185 and b > 120 and r > b + 8
        if a > 128 and (pale if character in ("chiikawa", "hachiware") else cream):
            face_x.append(x)
    return best[0], (min(face_x) + max(face_x) + 1) / 2, best[2]


def build(job):
    character, action, relative, face_roi, ref_roi, fps = job
    if character == "gray":
        direction = action.removeprefix("walk_")
        folder = f"ambient_gray_walk_{direction}_20261029"
        filename = "walk_e_source_v2.png" if direction == "e" else f"walk_{direction}_source.png"
        source = ROOT / "art/characters/residents" / folder / filename
        art_dir = source.parent
    else:
        source = ROOT / "art/characters" / character / relative
        art_dir = source.parent.parent
        folder = f"ambient_{character}_{action}_20261029"
    before = sha(source)
    output = ROOT / "godot/assets/candidates" / folder
    output.mkdir(parents=True, exist_ok=True)
    atlas = Image.open(source).convert("RGBA")
    assert atlas.size == (1254, 1254), atlas.size
    cells = [clean_alpha(atlas.crop((i % 2 * 627, i // 2 * 627, (i % 2 + 1) * 627, (i // 2 + 1) * 627))) for i in range(4)]
    boxes = [cell.getchannel("A").getbbox() for cell in cells]
    reference_info = None
    if character == "gray":
        # Faceless mob: use its actual body silhouette, not the old 55px preview.
        scale = 77.0 / statistics.median(box[3] - box[1] for box in boxes)
        anchors = [(box[0] + box[2]) / 2 for box in boxes]
        source_face_widths = None
        target_face_width = None
    else:
        ref_path = REFERENCE / f"{character}-idle-S.png"
        reference = Image.open(ref_path).convert("RGBA")
        ref_scale = json.loads((REFERENCE / "source.json").read_text())[character]["display_scale"]
        ref_run = face_run(reference, ref_roi, character)
        runs = [face_run(cell, face_roi, character) for cell in cells]
        source_face_widths = [run[0] for run in runs]
        target_face_width = ref_run[0] * ref_scale
        scale = target_face_width / statistics.median(source_face_widths)
        anchors = [run[1] for run in runs]
        reference_info = {"path": str(ref_path.relative_to(ROOT)), "sha256": sha(ref_path), "display_scale": ref_scale, "face_roi": ref_roi, "face_color_run_px": ref_run[0], "runtime_face_color_run_px": target_face_width}
    strip = Image.new("RGBA", (640, 160))
    contact = Image.new("RGBA", (800, 194), "#dceacb")
    draw = ImageDraw.Draw(contact)
    draw.line((0, 138, 800, 138), fill="#7f9472")
    if reference_info:
        ref = Image.open(ROOT / reference_info["path"]).convert("RGBA")
        factor = reference_info["display_scale"]
        ref = ref.resize((round(ref.width * factor), round(ref.height * factor)), Image.Resampling.LANCZOS)
        # Reference pivot is the current 160px runtime frame's (80,130).
        contact.alpha_composite(ref, (round(80 - 80 * factor), round(138 - 130 * factor)))
    draw.text((8, 170), character + " reference", fill="#263426")
    frames = []
    normalized = []
    for i, (cell, bounds, anchor) in enumerate(zip(cells, boxes, anchors)):
        crop = cell.crop(bounds)
        size = (round(crop.width * scale), round(crop.height * scale))
        resized = crop.resize(size, Image.Resampling.LANCZOS)
        x = round(80 - (anchor - bounds[0]) * scale)
        y = 130 - (size[1] - 1)
        assert x >= 0 and y >= 0 and x + size[0] <= 160 and y + size[1] <= 160, (character, i, size, x, y)
        frame = Image.new("RGBA", (160, 160))
        frame.alpha_composite(resized, (x, y))
        target = output / f"frame_{i:02d}.png"
        frame.save(target)
        normalized.append(frame)
        strip.alpha_composite(frame, (160 * i, 0))
        contact.alpha_composite(frame, (160 * (i + 1), 8))
        draw.text((160 * (i + 1) + 8, 170), f"{action} {i}", fill="#263426")
        frames.append({"index": i, "path": target.name, "sha256": sha(target), "source_cell": [i % 2 * 627, i // 2 * 627, (i % 2 + 1) * 627, (i // 2 + 1) * 627], "source_alpha_crop": bounds, "source_face_color_run_px": None if source_face_widths is None else source_face_widths[i], "source_anchor_x": anchor, "normalized_bbox": frame.getchannel("A").getbbox(), "normalized_alpha128_bbox": frame.getchannel("A").point(lambda a: 255 if a > 128 else 0).getbbox(), "resized_size": size, "paste_xy": [x, y], "uniform_scale": scale})
    sheet = output / "sheet.png"
    strip.save(sheet)
    contact.save(output / "contact.png")
    # Review loop is a derivative only; each RGBA PNG remains authoritative.
    normalized[0].save(output / "loop.gif", save_all=True, append_images=normalized[1:], duration=round(1000 / fps), loop=0, disposal=2, transparency=0)
    data = {"character_id": character, "action_id": f"ambient_{character}_{action}", "status": "unapproved_temporary_candidate", "approved_asset": False, "distribution_allowed": False, "canon_status": "game_reconstruction", "source_path": str(source.relative_to(ROOT)), "source_sha256": before, "source_grid": [2, 2], "source_cell_size": 627, "sheet_path": "res://assets/candidates/" + folder + "/sheet.png", "sheet_sha256": sha(sheet), "columns": 4, "cell_size": 160, "frame_count": 4, "fps": fps, "foot_pivot": [80, 130], "display_scale": 1.0, "source_to_frame_uniform_scale": scale, "face_roi": face_roi, "target_runtime_face_color_run_px": target_face_width, "reference": reference_info, "alpha_cleanup": "Keep alpha>16 main connected component; no painted pixels or RGB edits", "frame_scale_policy": "One uniform scalar per clip; independent crop/pivot translation only", "gui_review": "pending_root", "frames": frames, "derivatives": {name: sha(output / name) for name in ("contact.png", "loop.gif")}}
    (output / "frame_metrics.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    (output / "source.json").write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    assert sha(source) == before, "Source changed during build"
    # Separate report preserves another artist's original production record.
    report = art_dir / "NORMALIZATION_REPORT.md"
    report.write_text(f"# {character} {action} 후보 정규화\n\n원본 PNG는 변경하지 않았습니다. 후보 경로는 `{output.relative_to(ROOT)}`이며 기술 측정 원본은 해당 폴더의 `frame_metrics.json`입니다.\n\n네 프레임에 공통 균일 배율 {scale:.9f} 하나를 적용했습니다. 프레임마다 크기를 따로 맞추거나 가로세로를 변형하지 않았습니다. 알파 16 이하 잔여물과 주 피사체에 연결되지 않은 알파 조각만 제거했습니다. 정규화 캔버스는 160×160, 발 피벗은 (80,130), 가로 시트는 4열입니다. 표시 배율 제안은 1.0입니다.\n\n`contact.png`는 현재 정지 기준과 새 네 프레임을 실제 표시 배율로 나란히 놓은 정적 검수물입니다. `loop.gif`는 검토용 파생물이며 PNG가 원본입니다.\n\n원작에서 직접 확인한 개별 포즈가 아닌 게임 재구성·미승인 임시 후보입니다. 원화의 몸통 비율, 손발, 소품 접촉, 보행 교대의 한계는 정규화로 고치지 않았습니다. 게임 배율 실제 재생·원화 최종 판정·월드 연결은 root 검수 대기입니다.\n", encoding="utf-8")
    print(character, "scale", round(scale, 6), "bboxes", [f["normalized_alpha128_bbox"] for f in frames], "sheet", sheet.relative_to(ROOT))


def mirror_gray(direction, original):
    base = ROOT / "godot/assets/candidates" / f"ambient_gray_walk_{original}_20261029"
    output = base.parent / f"ambient_gray_walk_{direction}_20261029"
    output.mkdir(parents=True, exist_ok=True)
    data = json.loads((base / "source.json").read_text())
    frames, metrics = [], []
    strip = Image.new("RGBA", (640, 160))
    for i in range(4):
        input_path = base / f"frame_{i:02d}.png"
        original_frame = Image.open(input_path).convert("RGBA")
        frame = Image.new("RGBA", (160, 160))
        # Canvas flip maps pivot x80 to79: translate one pixel to retain x80.
        frame.alpha_composite(original_frame.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (1, 0))
        target = output / input_path.name
        frame.save(target)
        frames.append(frame)
        strip.alpha_composite(frame, (160 * i, 0))
        metrics.append({"index": i, "path": target.name, "sha256": sha(target), "mirrored_input_path": str(input_path.relative_to(ROOT)), "mirrored_input_sha256": sha(input_path), "normalized_bbox": frame.getchannel("A").getbbox(), "uniform_scale": data["source_to_frame_uniform_scale"]})
    strip.save(output / "sheet.png")
    contact = Image.new("RGBA", (640, 160), "#dceacb")
    contact.alpha_composite(strip)
    contact.save(output / "contact.png")
    frames[0].save(output / "loop.gif", save_all=True, append_images=frames[1:], duration=200, loop=0, disposal=2, transparency=0)
    data.update({"action_id": f"ambient_gray_walk_{direction}", "directions": [direction.upper()], "mirrored_from": original.upper(), "independent_direction_art": False, "mirror_transform": "horizontal flip plus x+1 translation preserving pivot (80,130)", "sheet_path": f"res://assets/candidates/ambient_gray_walk_{direction}_20261029/sheet.png", "sheet_sha256": sha(output / "sheet.png"), "frames": metrics, "derivatives": {name: sha(output / name) for name in ("contact.png", "loop.gif")}})
    for name in ("source.json", "frame_metrics.json"):
        (output / name).write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")
    print("mirror", direction, "from", original, "sheet", data["sheet_path"])


def gray_contacts():
    base = ROOT / "godot/assets/candidates"
    reference_path = base / "ambient_gray_walk_e_20261029/frame_00.png"
    if not reference_path.exists():
        return
    reference = Image.open(reference_path).convert("RGBA")
    for direction in ("s", "n", "se", "ne", "e"):
        output = base / f"ambient_gray_walk_{direction}_20261029"
        if not (output / "contact.png").exists():
            continue
        contact = Image.open(output / "contact.png").convert("RGBA")
        contact.paste(Image.new("RGBA", (160, 194), "#dceacb"), (0, 0))
        contact.alpha_composite(reference, (0, 8))
        draw = ImageDraw.Draw(contact)
        draw.line((0, 138, 160, 138), fill="#7f9472")
        draw.text((8, 170), "gray E baseline", fill="#263426")
        contact.save(output / "contact.png")
        for filename in ("source.json", "frame_metrics.json"):
            target = output / filename
            data = json.loads(target.read_text())
            data["derivatives"]["contact.png"] = sha(output / "contact.png")
            data["contact_reference"] = {"path": str(reference_path.relative_to(ROOT)), "sha256": sha(reference_path), "display_scale": 1.0}
            data["directions"] = [direction.upper()]
            data["independent_direction_art"] = True
            target.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n")


if __name__ == "__main__":
    for job in JOBS:
        if len(sys.argv) == 1 or job[1] in sys.argv[1:]:
            build(job)
    if "gray_mirrors" in sys.argv:
        for direction, original in (("w", "e"), ("nw", "ne"), ("sw", "se")):
            mirror_gray(direction, original)
    gray_contacts()
