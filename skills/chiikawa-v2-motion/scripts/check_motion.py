"""Read-only validation of the V2 resident motion sources and installed sheets."""
import argparse
import hashlib
import json
from pathlib import Path
import re
import struct
import sys


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def digest(path):
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


def check(root, names):
    root = root.resolve()
    game = root / "godot"
    data = game / "data/idle_game"
    personal = read_json(game / "assets/candidates/v2_personal_motion/SOURCE.json")
    cast = {}
    for file in ("village", "roster_additions"):
        for row in read_json(data / (file + ".json"))["residents"]:
            cast[row["id"]] = row
    unknown = set(names) - set(cast)
    if unknown:
        raise ValueError("unknown resident: " + ", ".join(sorted(unknown)))
    active = names or list(cast)
    failures = []
    verified = set()

    def local(path):
        resolved = path.resolve()
        if not resolved.is_relative_to(root):
            raise ValueError(f"outside project: {path}")
        return resolved

    def resource(path):
        if not path.startswith("res://"):
            raise ValueError(f"expected a Godot resource: {path}")
        return local(game / path[6:])

    def verify(path, expected):
        key = (local(path), expected)
        if key in verified:
            return
        if not path.is_file():
            failures.append(f"missing: {path}")
        elif digest(path) != expected:
            failures.append(f"changed: {path}")
        verified.add(key)

    total = gestures = frames = 0
    sheets = {item["path"]: item for item in personal["sprites"]}
    catalog = (game / "scripts/idle_game/idle_resident_habit_catalog.gd").read_text(encoding="utf-8")
    # Only registered profiles count. A detached source file must not mask a missing motion.
    registrations = re.findall(r'^\s*preload\("(res://scripts/idle_game/resident_habits/\w+\.gd)"\)', catalog, re.M)
    profiles = set()
    installed = set()
    for uri in registrations:
        profile = resource(uri)
        name = profile.stem
        text = profile.read_text(encoding="utf-8")
        ids = re.findall(r'^\s*id\s*=\s*"([^"]+)"', text, re.M)
        if name in profiles or ids != [name]:
            failures.append(f"duplicate or inconsistent resident ID in {uri}")
        profiles.add(name)
        for sheet in re.findall(r'"(res://assets/candidates/v2_personal_motion/[^"]+\.png)"', text):
            stem = Path(sheet).stem
            if stem != name and not stem.startswith(name + "_"):
                failures.append(f"{name} uses another resident's sheet: {sheet}")
            if sheet in installed:
                failures.append(f"duplicate motion sheet: {sheet}")
            installed.add(sheet)
    if profiles != set(cast):
        failures.append("profiles vs roster: " + ", ".join(sorted(profiles ^ set(cast))))
    if installed != set(sheets):
        failures.append("catalog vs SOURCE.json: " + ", ".join(sorted(installed ^ set(sheets))))
    for name in active:
        row = cast[name]
        index = resource(row["action_index"])
        source = index.parent / "SOURCE.md"
        record_pattern = r"^\| ([^|]+?) \| `([a-f0-9]{64})` \|"
        records = dict(re.findall(record_pattern, source.read_text(encoding="utf-8"), re.M))
        for path in [resource(row["walk"]), index]:
            key = path.relative_to(root).as_posix()
            if key not in records:
                failures.append(f"no source hash for {key}")
            else:
                verify(path, records[key])
        for stem in ("motions", "personal"):
            path = f"art/characters/{name}/solo_3d_v2/{stem}.blend"
            verify(root / path, personal["models"][path])
        clips = read_json(index)["clips"]
        for rel in clips:
            clip = local(index.parent / rel)
            item = read_json(clip)
            verify(clip.parent / item["sheet_path"], item["sheet_sha256"])
        total += len(clips)
        poses = [item for uri, item in sheets.items()
                 if Path(uri).stem == name or Path(uri).stem.startswith(name + "_")]
        if not poses:
            failures.append(f"no personal motion for {name}")
        for pose in poses:
            path = resource(pose["path"])
            verify(path, pose["sha256"])
            gestures += 1
            frames += pose["frames"]
            if path.is_file():
                with path.open("rb") as f:
                    header = f.read(24)
                cell = personal["frame_size"]
                if (not header.startswith(b"\x89PNG\r\n\x1a\n") or len(header) < 24 or
                        struct.unpack(">II", header[16:24]) != (cell * pose["frames"], cell)):
                    failures.append(f"unexpected frame geometry: {path}")
                config = Path(str(path) + ".import")
                if not config.is_file() or "mipmaps/generate=true" not in config.read_text(encoding="utf-8"):
                    failures.append(f"import with mipmaps first: {path}")
        print(f"{name}: {len(clips)} clips, {len(poses)} personal sheets")
    print(f"{total} clips, {gestures} personal sheets, {frames} personal frames, {len(failures)} problems")
    for problem in failures:
        print(problem, file=sys.stderr)
    return 1 if failures else 0


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("residents", nargs="*", help="resident IDs, defaults to all")
    parser.add_argument("--root", type=Path, default=Path.cwd(), help="V2 project root")
    args = parser.parse_args()
    try:
        raise SystemExit(check(args.root, list(dict.fromkeys(args.residents))))
    except (OSError, ValueError, KeyError, TypeError) as exc:
        parser.exit(1, f"Cannot verify this V2 project: {exc}\n")
