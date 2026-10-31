#!/usr/bin/env python3
"""Candidate-only GPT PNG pipeline. No automatic canon or distribution approval."""

from __future__ import annotations

import argparse
import hashlib
import html
import json
import re
import shutil
import subprocess
import sys
import tempfile
from collections import defaultdict
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageStat, UnidentifiedImageError


DIRECTIONS = ("S", "SW", "W", "NW", "N", "NE", "E", "SE")
STATUSES = ("pending", "validated", "review_required", "approved", "rejected", "failed")
ALPHA_NOISE_FLOOR = 16
NAME = re.compile(r"^(?P<character>[a-z0-9][a-z0-9_-]*)__(?P<action>[a-z0-9][a-z0-9_-]*)__(?P<direction>S|SW|W|NW|N|NE|E|SE)__(?P<index>\d+)\.png$")
IDENTIFIER = re.compile(r"^[a-z0-9][a-z0-9_-]*$")


def read_json(path: Path) -> dict:
    result = json.loads(path.read_text(encoding="utf-8"))
    if not isinstance(result, dict):
        raise ValueError(f"JSON object expected: {path}")
    return result


def write_json(path: Path, data: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


def digest(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def safe_id(value: str, label: str) -> str:
    if not IDENTIFIER.fullmatch(value):
        raise ValueError(f"{label} must match {IDENTIFIER.pattern}: {value!r}")
    return value


def definition(workspace: Path, character: str) -> dict:
    value = read_json(workspace / "definitions" / f"{character}.json")
    if value.get("id") != character or not value.get("canon_version"):
        raise ValueError("CharacterDefinition id/canon_version mismatch")
    frame_size = value.get("default_frame_size")
    if not isinstance(frame_size, list) or len(frame_size) != 2 or any(not isinstance(n, int) or n < 1 for n in frame_size):
        raise ValueError("CharacterDefinition default_frame_size must be two positive integers")
    anchor = value.get("anchor_config", {})
    if not all(isinstance(anchor.get(k), (int, float)) for k in ("x", "y", "max_width", "max_height")):
        raise ValueError("CharacterDefinition anchor_config incomplete")
    return value


def animation(workspace: Path, action: str) -> dict:
    value = read_json(workspace / "animations" / f"{action}.json")
    if value.get("id") != action or value.get("loop_mode") not in ("loop", "once") or not isinstance(value.get("frame_count"), int) or value["frame_count"] < 1:
        raise ValueError("AnimationDefinition id/frame_count/loop_mode invalid")
    if not value.get("directions") or any(d not in DIRECTIONS for d in value["directions"]):
        raise ValueError("AnimationDefinition directions invalid")
    if not isinstance(value.get("fps"), (int, float)) or value["fps"] <= 0:
        raise ValueError("AnimationDefinition fps invalid")
    return value


def batch_paths(workspace: Path, args: argparse.Namespace) -> list[Path]:
    paths = sorted((workspace / "batches").glob("*.json"))
    result = []
    for path in paths:
        data = read_json(path)
        if args.batch_id and data["batch_id"] != args.batch_id:
            continue
        if args.character and data["character_id"] != args.character:
            continue
        if args.action and data["action"] != args.action:
            continue
        if args.direction and data["direction"] != args.direction:
            continue
        result.append(path)
    return result


def init_character(workspace: Path, args: argparse.Namespace) -> None:
    character = safe_id(args.character, "character")
    target = workspace / "definitions" / f"{character}.json"
    if target.exists():
        raise ValueError(f"definition already exists: {target}")
    write_json(target, {
        "id": character, "name": args.name or character, "canon_version": "1",
        "master_images": {}, "appearance_rules": [], "color_palette": [],
        "expected_anatomy": {}, "symmetry_rules": {}, "default_frame_size": [128, 128],
        "anchor_config": {"x": 0.5, "y": 0.9, "max_width": 0.72, "max_height": 0.78},
        "reference_sources": []
    })
    print(target)


def ingest(workspace: Path, args: argparse.Namespace) -> None:
    incoming = workspace / "imports"
    manifest_path = incoming / "manifest.json"
    groups: dict[tuple[str, str, str], list[tuple[int, Path]]] = defaultdict(list)
    metadata = {}
    try:
        if manifest_path.exists():
            manifest = read_json(manifest_path)
            metadata = manifest.get("generation_metadata", {})
            if not isinstance(metadata, dict):
                raise ValueError("generation_metadata must be an object")
            character = safe_id(manifest["character_id"], "character_id")
            action = safe_id(manifest["action"], "action")
            direction = manifest["direction"]
            if direction not in DIRECTIONS:
                raise ValueError("direction invalid")
            for item in manifest["frames"]:
                if not isinstance(item["frame_index"], int) or item["frame_index"] < 0:
                    raise ValueError("frame_index invalid")
                source = (incoming / item["file"]).resolve()
                if not source.is_relative_to(incoming.resolve()) or source.suffix.lower() != ".png" or not source.is_file():
                    raise ValueError(f"input file missing or outside imports: {item['file']}")
                groups[(character, action, direction)].append((item["frame_index"], source))
        else:
            for source in sorted(incoming.glob("*.png")):
                match = NAME.fullmatch(source.name)
                if not match:
                    raise ValueError(f"Review Required: ambiguous filename {source.name}; expected character__action__DIRECTION__00.png")
                value = match.groupdict()
                groups[(value["character"], value["action"], value["direction"])].append((int(value["index"]), source))
        if not groups:
            raise ValueError("no PNG files in imports")
        prepared = []
        for (character, action, direction), frames in groups.items():
            if args.character and args.character != character or args.action and args.action != action or args.direction and args.direction != direction:
                continue
            config = definition(workspace, character)
            animation(workspace, action)
            if manifest_path.exists() and manifest.get("canon_version", config["canon_version"]) != config["canon_version"]:
                raise ValueError(f"Review Required: Canon version mismatch for {character}")
            indices = [number for number, _ in frames]
            if len(set(indices)) != len(indices):
                raise ValueError(f"Review Required: duplicate frame index in {character}/{action}/{direction}")
            hashes = [(number, source, digest(source)) for number, source in frames]
            if len(set(h for _, _, h in hashes)) != len(hashes):
                raise ValueError("Review Required: identical source files used for multiple frame indices")
            batch_hash = hashlib.sha256(json.dumps([character, config["canon_version"], action, direction, sorted((n, h) for n, _, h in hashes)]).encode()).hexdigest()[:12]
            batch_id = f"{character}_{action}_{direction.lower()}_{batch_hash}"
            prepared.append((character, action, direction, config, hashes, batch_id))
        if not prepared:
            raise ValueError("no input groups matched filters")
        for character, action, direction, config, hashes, batch_id in prepared:
            record_path = workspace / "batches" / f"{batch_id}.json"
            if record_path.exists():
                print(f"already imported: {batch_id}")
                continue
            source_files = []
            for number, source, sha in sorted(hashes):
                target = workspace / "sources" / batch_id / f"{number:03d}_{sha[:12]}.png"
                target.parent.mkdir(parents=True, exist_ok=True)
                if target.exists() and digest(target) != sha:
                    raise ValueError(f"source destination conflict: {target}")
                if not target.exists():
                    shutil.copy2(source, target)
                source_files.append({"path": str(target.resolve()), "sha256": sha, "frame_index": number, "input_name": source.name})
            write_json(record_path, {
                "batch_id": batch_id, "character_id": character, "canon_version": config["canon_version"],
                "action": action, "direction": direction, "source_files": source_files,
                "frame_indices": sorted(n for n, _, _ in hashes), "generation_metadata": metadata,
                "validation_results": {}, "approval_status": "pending"
            })
            print(f"imported: {batch_id}")
    except (KeyError, TypeError, ValueError, json.JSONDecodeError) as error:
        write_json(workspace / "reports" / "import_review.json", {"status": "review_required", "reason": str(error)})
        raise ValueError(f"Review Required: {error}") from error


def image_metrics(path: Path) -> tuple[dict, Image.Image | None]:
    info = {"path": str(path), "errors": [], "warnings": []}
    try:
        if path.read_bytes()[:8] != b"\x89PNG\r\n\x1a\n":
            raise ValueError("not a PNG file")
        with Image.open(path) as image:
            image.load()
            if image.format != "PNG":
                raise ValueError("PNG decode mismatch")
            info["size"] = list(image.size)
            info["mode"] = image.mode
            if image.mode not in ("RGB", "RGBA"):
                info["errors"].append("unsupported mode: expected RGB/RGBA")
            rgba = image.convert("RGBA")
            alpha = rgba.getchannel("A")
            info["has_alpha"] = image.mode == "RGBA"
            info["alpha_range"] = list(alpha.getextrema())
            if alpha.getextrema()[0] == 255:
                info["errors"].append("opaque background / no effective transparency")
            info["ignored_low_alpha_pixels"] = sum(alpha.histogram()[1:ALPHA_NOISE_FLOOR + 1])
            alpha = alpha.point(lambda value: 0 if value <= ALPHA_NOISE_FLOOR else value)
            rgba.putalpha(alpha)
            bbox = alpha.getbbox()
            info["bbox"] = list(bbox) if bbox else None
            if bbox is None:
                info["errors"].append("fully transparent image")
            elif bbox[0] == 0 or bbox[1] == 0 or bbox[2] == image.width or bbox[3] == image.height:
                info["warnings"].append("alpha silhouette touches image boundary; possible clipping")
            if bbox and alpha.getextrema()[0] == 255:
                # Opaque alternating corner colors are a checkerboard suspicion, never canon proof.
                corners = [rgba.getpixel(p)[:3] for p in ((0, 0), (image.width - 1, 0), (0, image.height - 1), (image.width - 1, image.height - 1))]
                if len(set(corners)) <= 2:
                    info["warnings"].append("opaque corner pattern: inspect background/checkerboard manually")
            return info, rgba
    except (OSError, ValueError, UnidentifiedImageError) as error:
        info["errors"].append(str(error))
        return info, None


def assess(workspace: Path, batch: dict) -> dict:
    config = definition(workspace, batch["character_id"])
    action = animation(workspace, batch["action"])
    errors, warnings, frames = [], [], []
    if batch["canon_version"] != config["canon_version"]:
        errors.append("Canon version mismatch")
    if batch["direction"] not in action["directions"]:
        errors.append("direction not declared in AnimationDefinition")
    expected = list(range(action["frame_count"]))
    if batch["frame_indices"] != expected:
        errors.append(f"missing/extra frame indices: expected {expected}, got {batch['frame_indices']}")
    loaded = []
    for frame in sorted(batch["source_files"], key=lambda x: x["frame_index"]):
        path = Path(frame["path"])
        if not path.is_file() or digest(path) != frame["sha256"]:
            errors.append(f"missing or changed source: {path}")
            continue
        result, image = image_metrics(path)
        result["frame_index"] = frame["frame_index"]
        frames.append(result)
        errors.extend(f"frame {frame['frame_index']}: {message}" for message in result["errors"])
        warnings.extend(f"frame {frame['frame_index']}: {message}" for message in result["warnings"])
        if image is not None:
            loaded.append((frame["frame_index"], image, result))
    if len(loaded) > 1:
        sizes = [r["bbox"] for _, _, r in loaded if r["bbox"]]
        if sizes:
            heights = [box[3] - box[1] for box in sizes]
            if max(heights) / max(1, min(heights)) > 1.2:
                warnings.append("relative silhouette height varies over 20%")
            bottoms = [box[3] / r["size"][1] for _, _, r in loaded if r["bbox"] for box in [r["bbox"]]]
            if max(bottoms) - min(bottoms) > 0.1:
                warnings.append("relative foot anchor varies over 10%")
        for i, (number, image, _) in enumerate(loaded):
            for prior_number, prior, _ in loaded[:i]:
                if image.size != prior.size:
                    continue
                difference = ImageChops.difference(image, prior)
                if difference.getbbox() is None:
                    warnings.append(f"frames {prior_number} and {number} are identical")
                elif max(ImageStat.Stat(ImageChops.difference(image.resize((32, 32)), prior.resize((32, 32))).convert("RGB")).mean) < 1.5:
                    warnings.append(f"frames {prior_number} and {number} look identical at 32px")
    status = "failed" if errors else "review_required" if warnings else "validated"
    return {"status": status, "errors": errors, "warnings": warnings, "frames": frames,
            "human_review": "Original appearance, anatomy, line style and rights require a person; automated validation does not approve them."}


def report_html(path: Path, batch: dict, result: dict) -> None:
    rows = "".join(f"<tr><td>{html.escape(str(f['frame_index']))}</td><td>{html.escape(str(f.get('size')))}</td><td>{html.escape(str(f.get('bbox')))}</td><td>{html.escape('; '.join(f['errors'] + f['warnings']))}</td></tr>" for f in result["frames"])
    body = f"<!doctype html><meta charset='utf-8'><title>{html.escape(batch['batch_id'])}</title><h1>{html.escape(batch['batch_id'])}</h1><p>Status: {html.escape(result['status'])}</p><p>{html.escape(result['human_review'])}</p><ul>" + "".join(f"<li>{html.escape(s)}</li>" for s in result["errors"] + result["warnings"]) + f"</ul><table border='1'><tr><th>frame</th><th>size</th><th>alpha bbox</th><th>issues</th></tr>{rows}</table>"
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(body, encoding="utf-8")


def validate(workspace: Path, args: argparse.Namespace) -> None:
    paths = batch_paths(workspace, args)
    if not paths:
        raise ValueError("no batches matched")
    invalid = False
    for path in paths:
        batch = read_json(path)
        result = assess(workspace, batch)
        batch["validation_results"] = result
        if batch["approval_status"] == "approved" and result["status"] in ("failed", "review_required"):
            batch["approval_status"] = result["status"]
        elif batch["approval_status"] not in ("approved", "rejected"):
            batch["approval_status"] = result["status"]
        write_json(path, batch)
        write_json(workspace / "reports" / f"{batch['batch_id']}.json", result)
        report_html(workspace / "reports" / f"{batch['batch_id']}.html", batch, result)
        print(f"{batch['batch_id']}: {result['status']} ({len(result['errors'])} errors, {len(result['warnings'])} warnings)")
        invalid |= bool(result["errors"])
    if invalid:
        raise ValueError("validation failed; see reports")


def set_approval(workspace: Path, args: argparse.Namespace, status: str) -> None:
    paths = batch_paths(workspace, args)
    if not paths:
        raise ValueError("no batches matched")
    if not args.batch_id:
        raise ValueError("--batch-id is required for review decisions")
    for path in paths:
        batch = read_json(path)
        if status == "approved":
            result = assess(workspace, batch)
            if result["status"] == "failed":
                raise ValueError("cannot approve a batch with validation errors")
            if not args.reviewer:
                raise ValueError("--reviewer is required for explicit human approval")
            batch["validation_results"] = result
            batch["reviewer"] = args.reviewer
            batch["approval_scope"] = "candidate_only_not_distribution_permission"
        else:
            batch["rejection_reason"] = args.reason or "rejected by reviewer"
        batch["approval_status"] = status
        write_json(path, batch)
        print(f"{batch['batch_id']}: {status}")


def normalize_batch(workspace: Path, batch: dict, output: Path) -> list[dict]:
    config = definition(workspace, batch["character_id"])
    action = animation(workspace, batch["action"])
    width, height = config["default_frame_size"]
    anchor = config["anchor_config"]
    images = []
    for frame in sorted(batch["source_files"], key=lambda x: x["frame_index"]):
        source = Path(frame["path"])
        if digest(source) != frame["sha256"]:
            raise ValueError(f"approved source changed: {source}")
        with Image.open(source) as image:
            rgba = image.convert("RGBA")
        alpha = rgba.getchannel("A").point(lambda value: 0 if value <= ALPHA_NOISE_FLOOR else value)
        rgba.putalpha(alpha)
        bbox = rgba.getchannel("A").getbbox()
        if bbox is None:
            raise ValueError("empty frame")
        images.append((frame["frame_index"], rgba, bbox))
    if len(images) != action["frame_count"] or [n for n, _, _ in images] != list(range(action["frame_count"])):
        raise ValueError("animation incomplete")
    max_source_width = max(box[2] - box[0] for _, _, box in images)
    max_source_height = max(box[3] - box[1] for _, _, box in images)
    scale = min(width * anchor["max_width"] / max_source_width, height * anchor["max_height"] / max_source_height)
    filter_name = config.get("downscale_filter", "lanczos").lower()
    resample = Image.Resampling.NEAREST if filter_name == "nearest" else Image.Resampling.LANCZOS
    positions = []
    frames = []
    output.mkdir(parents=True, exist_ok=True)
    for number, rgba, box in images:
        crop = rgba.crop(box)
        scaled_size = (max(1, round(crop.width * scale)), max(1, round(crop.height * scale)))
        crop = crop.resize(scaled_size, resample)
        frame = Image.new("RGBA", (width, height))
        offset = action.get("frame_offsets", {}).get(str(number), [0, 0])
        x = round(width * anchor["x"] - crop.width / 2 + offset[0])
        y = round(height * anchor["y"] - crop.height + offset[1]) if action.get("anchor_policy") == "foot" else round(height * 0.5 - crop.height * 0.5 + offset[1])
        if x < 0 or y < 0 or x + crop.width > width or y + crop.height > height:
            raise ValueError(f"normalized frame {number} would clip; adjust CharacterDefinition")
        frame.alpha_composite(crop, (x, y))
        target = output / f"{batch['action']}_{batch['direction'].lower()}_{number:02d}.png"
        if target.exists():
            raise ValueError(f"existing approved output protected: {target}")
        frame.save(target)
        frames.append({"path": str(target.resolve()), "sha256": digest(target), "frame_index": number, "duration": 1.0})
        positions.append({"frame_index": number, "bbox": list(frame.getchannel("A").getbbox() or ()), "anchor": [round(width * anchor["x"]), round(height * anchor["y"])]})
    return frames, positions


def build(workspace: Path, args: argparse.Namespace) -> None:
    paths = batch_paths(workspace, args)
    if not paths:
        raise ValueError("no batches matched")
    count = 0
    for path in paths:
        batch = read_json(path)
        if batch["approval_status"] != "approved":
            continue
        current = assess(workspace, batch)
        if current["status"] == "failed":
            raise ValueError(f"approved batch is now invalid: {batch['batch_id']}")
        target = workspace / "exports" / batch["character_id"] / batch["batch_id"]
        if target.exists():
            raise ValueError(f"export exists; explicit replacement required: {target}")
        target.parent.mkdir(parents=True, exist_ok=True)
        with tempfile.TemporaryDirectory(prefix="sprite_build_", dir=target.parent) as staging_name:
            staging = Path(staging_name)
            frames, positions = normalize_batch(workspace, batch, staging / "frames")
            config = definition(workspace, batch["character_id"])
            action = animation(workspace, batch["action"])
            frame_images = [Image.open(item["path"]).convert("RGBA") for item in frames]
            width, height = config["default_frame_size"]
            sheet = Image.new("RGBA", (width * len(frame_images), height))
            for index, frame in enumerate(frame_images):
                sheet.alpha_composite(frame, (index * width, 0))
            sheet_name = f"{batch['action']}_{batch['direction'].lower()}.png"
            sheet.save(staging / sheet_name)
            final_frames = [{**frame, "path": str((target / "frames" / Path(frame["path"]).name).resolve())} for frame in frames]
            write_json(staging / "metadata.json", {
                "character_id": batch["character_id"], "canon_version": batch["canon_version"], "batch_id": batch["batch_id"],
                "action": batch["action"], "direction": batch["direction"], "fps": action["fps"], "loop": action["loop_mode"] == "loop",
                "frame_size": [width, height], "frames": final_frames, "positions": positions,
                "sheet_path": str((target / sheet_name).resolve()), "sheet_sha256": digest(staging / sheet_name), "approval_status": "approved",
                "release_status": "candidate_only"
            })
            staging.rename(target)
        print(f"built: {target}")
        count += 1
    if not count:
        raise ValueError("no approved batches to build")


def preview(workspace: Path, args: argparse.Namespace) -> None:
    paths = batch_paths(workspace, args)
    if not paths:
        raise ValueError("no batches matched")
    for path in paths:
        batch = read_json(path)
        config = definition(workspace, batch["character_id"])
        target = workspace / "previews" / batch["batch_id"]
        target.mkdir(parents=True, exist_ok=True)
        images = []
        for item in sorted(batch["source_files"], key=lambda x: x["frame_index"]):
            metric, image = image_metrics(Path(item["path"]))
            if image is None or metric["bbox"] is None:
                raise ValueError(f"unreadable preview source: {item['path']}")
            canvas = Image.new("RGBA", tuple(config["default_frame_size"]))
            crop = image.crop(metric["bbox"])
            crop.thumbnail((canvas.width - 16, canvas.height - 16), Image.Resampling.LANCZOS)
            canvas.alpha_composite(crop, ((canvas.width - crop.width) // 2, (canvas.height - crop.height) // 2))
            images.append(canvas)
            overlay = canvas.copy()
            draw = ImageDraw.Draw(overlay)
            draw.rectangle(overlay.getchannel("A").getbbox(), outline="#e83e50", width=1)
            draw.line((canvas.width // 2, 0, canvas.width // 2, canvas.height), fill="#2c7cff")
            overlay.save(target / f"overlay_{item['frame_index']:02d}.png")
        if not images:
            raise ValueError("no preview frames")
        contact = Image.new("RGBA", (images[0].width * len(images), images[0].height))
        for index, image in enumerate(images):
            contact.alpha_composite(image, (index * image.width, 0))
            for background, color in (("light", "#ffffff"), ("dark", "#252525"), ("transparent", "#00000000")):
                backdrop = Image.new("RGBA", image.size, color)
                backdrop.alpha_composite(image)
                backdrop.save(target / f"{background}_{index:02d}.png")
            if index:
                ImageChops.difference(images[index - 1], image).save(target / f"diff_{index:02d}.png")
        contact.save(target / "contact.png")
        master_path = config.get("master_images", {}).get(batch["direction"])
        if master_path:
            master = Path(master_path)
            if not master.is_absolute():
                master = workspace / master
            master_info, master_image = image_metrics(master)
            if master_image is not None and master_info["bbox"]:
                compare = Image.new("RGBA", (images[0].width * 2, images[0].height))
                master_crop = master_image.crop(master_info["bbox"])
                master_crop.thumbnail((images[0].width - 16, images[0].height - 16), Image.Resampling.LANCZOS)
                compare.alpha_composite(master_crop, ((images[0].width - master_crop.width) // 2, (images[0].height - master_crop.height) // 2))
                compare.alpha_composite(images[0], (images[0].width, 0))
                compare.save(target / "master_comparison.png")
        images[0].save(target / "animation.gif", save_all=True, append_images=images[1:], duration=round(1000 / animation(workspace, batch["action"])["fps"]), loop=0, disposal=2)
        result = batch.get("validation_results") or assess(workspace, batch)
        report_html(target / "review.html", batch, result)
        print(f"preview: {target}")


def export_godot(workspace: Path, args: argparse.Namespace) -> None:
    if not args.character:
        raise ValueError("--character required")
    character = safe_id(args.character, "character")
    config = definition(workspace, character)
    animations = []
    for path in sorted((workspace / "exports" / character).glob("*/metadata.json")):
        item = read_json(path)
        if item.get("canon_version") != config["canon_version"] or item.get("approval_status") != "approved":
            raise ValueError(f"stale or unapproved build: {path}")
        if args.action and item["action"] != args.action or args.direction and item["direction"] != args.direction or args.batch_id and item["batch_id"] != args.batch_id:
            continue
        batch = read_json(workspace / "batches" / f"{item['batch_id']}.json")
        if batch["approval_status"] != "approved" or assess(workspace, batch)["status"] == "failed":
            raise ValueError(f"source no longer approved/valid: {item['batch_id']}")
        for frame in item["frames"]:
            if not Path(frame["path"]).is_file() or digest(Path(frame["path"])) != frame["sha256"]:
                raise ValueError(f"built frame changed: {frame['path']}")
        animations.append({"action": item["action"], "direction": item["direction"], "fps": item["fps"], "loop": item["loop"], "frames": [{"path": frame["path"], "duration": frame["duration"]} for frame in item["frames"]]})
    if not animations:
        raise ValueError("no approved built animations matched")
    target = workspace / "exports" / character / "godot_manifest.json"
    payload = {"character_id": character, "canon_version": config["canon_version"], "approval_status": "approved", "release_status": "candidate_only", "animations": animations}
    if target.exists():
        if read_json(target) != payload:
            raise ValueError(f"existing manifest differs; refusing overwrite: {target}")
    else:
        write_json(target, payload)
    if args.godot_project is None and args.godot_output is None:
        print(f"manifest only (SpriteFrames not generated): {target}")
        return
    if args.godot_project is None or args.godot_output is None:
        raise ValueError("--godot-project and --godot-output must be supplied together")
    project = args.godot_project.resolve()
    if not (project / "project.godot").is_file():
        raise ValueError(f"Godot project.godot missing: {project}")
    output = args.godot_output
    if not output.startswith("res://assets/candidates/") or not output.endswith(".tres") or ".." in output:
        raise ValueError("--godot-output must be a new res://assets/candidates/*.tres path")
    destination = project / output.removeprefix("res://")
    if destination.exists():
        raise ValueError(f"existing SpriteFrames protected: {destination}")
    executable = shutil.which(args.godot_bin)
    if executable is None:
        raise ValueError(f"Godot executable unavailable ({args.godot_bin}); manifest retained at {target}")
    command = [executable, "--headless", "--path", str(project), "--script", "res://scripts/sprite_studio/export_sprite_frames.gd", "--", str(target.resolve()), output]
    result = subprocess.run(command, capture_output=True, text=True)
    if result.stdout:
        print(result.stdout.rstrip())
    if result.stderr:
        print(result.stderr.rstrip(), file=sys.stderr)
    if result.returncode:
        raise ValueError(f"Godot SpriteFrames export failed ({result.returncode}); manifest retained at {target}")
    if not destination.is_file():
        raise ValueError(f"Godot reported success but SpriteFrames file is missing: {destination}")
    print(f"SpriteFrames created: {destination}")


def status(workspace: Path, args: argparse.Namespace) -> None:
    for path in batch_paths(workspace, args):
        item = read_json(path)
        built = (workspace / "exports" / item["character_id"] / item["batch_id"] / "metadata.json").exists()
        print(f"{item['batch_id']} {item['approval_status']} frames={item['frame_indices']} built={built}")


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--workspace", type=Path, default=Path("art/sprite_studio"))
    sub = parser.add_subparsers(dest="command", required=True)
    for command in ("init-character", "ingest", "validate", "preview", "approve", "reject", "build", "export-godot", "status"):
        item = sub.add_parser(command)
        item.add_argument("--character")
        item.add_argument("--action")
        item.add_argument("--direction", choices=DIRECTIONS)
        item.add_argument("--batch-id")
        if command == "init-character":
            item.add_argument("--name")
        if command == "approve":
            item.add_argument("--reviewer")
        if command == "reject":
            item.add_argument("--reason")
        if command == "export-godot":
            item.add_argument("--godot-project", type=Path)
            item.add_argument("--godot-output")
            item.add_argument("--godot-bin", default="godot")
    args = parser.parse_args(argv)
    workspace = args.workspace.resolve()
    try:
        {"init-character": init_character, "ingest": ingest, "validate": validate, "preview": preview,
         "approve": lambda w, a: set_approval(w, a, "approved"), "reject": lambda w, a: set_approval(w, a, "rejected"),
         "build": build, "export-godot": export_godot, "status": status}[args.command](workspace, args)
        return 0
    except (OSError, ValueError, KeyError, json.JSONDecodeError) as error:
        print(f"sprite-studio: {error}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
