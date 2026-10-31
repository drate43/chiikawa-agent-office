import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw


CLI = Path(__file__).resolve().parents[1] / "sprite_studio.py"


class SpriteStudioTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.workspace = Path(self.temp.name)
        self.run_cli("init-character", "--character", "sample")
        animation_dir = self.workspace / "animations"
        animation_dir.mkdir()
        (animation_dir / "walk.json").write_text(json.dumps({
            "id": "walk", "directions": ["S"], "frame_count": 4, "key_poses": [], "fps": 6,
            "loop_mode": "loop", "anchor_policy": "foot", "transition_rules": {}, "character_overrides": {}
        }))

    def run_cli(self, *args, success=True):
        result = subprocess.run([sys.executable, str(CLI), "--workspace", str(self.workspace), *args], capture_output=True, text=True)
        if success:
            self.assertEqual(result.returncode, 0, result.stderr)
        else:
            self.assertNotEqual(result.returncode, 0, result.stdout)
        return result

    def png(self, index, *, opaque=False, width=192, height=192):
        path = self.workspace / "imports" / f"sample__walk__S__{index:02d}.png"
        path.parent.mkdir(parents=True, exist_ok=True)
        image = Image.new("RGBA", (width, height), "white" if opaque else (0, 0, 0, 0))
        draw = ImageDraw.Draw(image)
        draw.ellipse((55 + index, 38, 133 + index, 151), fill=(120 + index, 110, 110, 255))
        image.save(path)
        return path

    def populate(self, count=4):
        sources = [self.png(index) for index in range(count)]
        self.run_cli("ingest", "--character", "sample")
        batch = next((self.workspace / "batches").glob("*.json"))
        return sources, batch

    def test_end_to_end_and_source_preservation(self):
        sources, record_path = self.populate()
        original = [p.read_bytes() for p in sources]
        self.run_cli("ingest")  # idempotent
        self.assertEqual(len(list((self.workspace / "batches").glob("*.json"))), 1)
        self.run_cli("validate")
        record = json.loads(record_path.read_text())
        self.assertIn(record["approval_status"], ("validated", "review_required"))
        self.run_cli("preview")
        self.assertTrue((self.workspace / "previews" / record["batch_id"] / "animation.gif").exists())
        self.run_cli("approve", "--batch-id", record["batch_id"], "--reviewer", "test_fixture")
        self.run_cli("build")
        self.run_cli("export-godot", "--character", "sample")
        exported = self.workspace / "exports" / "sample" / record["batch_id"]
        with Image.open(exported / "walk_s.png") as sheet:
            self.assertEqual(sheet.size, (512, 128))
            self.assertEqual(sheet.mode, "RGBA")
        manifest = json.loads((exported.parent / "godot_manifest.json").read_text())
        self.assertEqual(manifest["approval_status"], "approved")
        self.assertEqual([x["frame_index"] for x in record["source_files"]], list(range(4)))
        self.assertEqual(len(manifest["animations"][0]["frames"]), 4)
        self.assertEqual([p.read_bytes() for p in sources], original)
        self.run_cli("build", success=False)  # approved output cannot be replaced
        self.run_cli("export-godot", "--character", "sample")  # identical handoff is reusable

    def test_export_godot_invokes_and_checks_resource(self):
        self.populate()
        self.run_cli("validate")
        record = json.loads(next((self.workspace / "batches").glob("*.json")).read_text())
        self.run_cli("approve", "--batch-id", record["batch_id"], "--reviewer", "test_fixture")
        self.run_cli("build")
        project = self.workspace / "godot"
        project.mkdir()
        (project / "project.godot").write_text("[application]\n")
        fake = self.workspace / "fake_godot"
        fake.write_text(f"#!{sys.executable}\nimport pathlib,sys\na=sys.argv\nassert a[1:4] == ['--headless','--path',str(pathlib.Path({str(project.resolve())!r}))]\nassert a[a.index('--script')+1] == 'res://scripts/sprite_studio/export_sprite_frames.gd'\nout=pathlib.Path(a[a.index('--path')+1]) / a[-1].removeprefix('res://')\nout.parent.mkdir(parents=True,exist_ok=True)\nout.write_bytes(b'godot fixture')\n")
        os.chmod(fake, 0o755)
        output = "res://assets/candidates/sprite_studio/sample/sprite_frames.tres"
        self.run_cli("export-godot", "--character", "sample", "--godot-project", str(project), "--godot-output", output, "--godot-bin", str(fake))
        self.assertTrue((project / output.removeprefix("res://")).exists())
        self.run_cli("export-godot", "--character", "sample", "--godot-project", str(project), "--godot-output", output, "--godot-bin", str(fake), success=False)

    def test_corrupt_and_opaque_png(self):
        sources, record_path = self.populate()
        record = json.loads(record_path.read_text())
        copy = Path(record["source_files"][0]["path"])
        copy.write_bytes(b"not a png")
        self.run_cli("validate", success=False)
        report = json.loads((self.workspace / "reports" / f"{record['batch_id']}.json").read_text())
        self.assertTrue(any("changed source" in e for e in report["errors"]))

        # An already corrupt import with a matching hash must fail the decoder too.
        record["source_files"][0]["sha256"] = __import__("hashlib").sha256(copy.read_bytes()).hexdigest()
        record_path.write_text(json.dumps(record))
        self.run_cli("validate", success=False)
        report = json.loads((self.workspace / "reports" / f"{record['batch_id']}.json").read_text())
        self.assertTrue(any("not a PNG" in e for e in report["errors"]))

        # Separate workspace state: an opaque source is valid PNG but fails background validation.
        copy.write_bytes(sources[0].read_bytes())
        with Image.open(copy) as image:
            Image.new("RGBA", image.size, "white").save(copy)
        record["source_files"][0]["sha256"] = __import__("hashlib").sha256(copy.read_bytes()).hexdigest()
        record_path.write_text(json.dumps(record))
        self.run_cli("validate", success=False)
        report = json.loads((self.workspace / "reports" / f"{record['batch_id']}.json").read_text())
        self.assertTrue(any("opaque background" in e for e in report["errors"]))

    def test_low_alpha_noise_does_not_expand_sprite_bounds(self):
        for index in range(4):
            path = self.png(index)
            with Image.open(path) as image:
                rgba = image.convert("RGBA")
            rgba.putpixel((0, 0), (120, 110, 110, 8))
            rgba.save(path)
        sources = sorted((self.workspace / "imports").glob("*.png"))
        original = [path.read_bytes() for path in sources]
        self.run_cli("ingest")
        self.run_cli("validate")
        record = json.loads(next((self.workspace / "batches").glob("*.json")).read_text())
        report = json.loads((self.workspace / "reports" / f"{record['batch_id']}.json").read_text())
        self.assertFalse(any("image boundary" in warning for warning in report["warnings"]))
        self.assertEqual([frame["ignored_low_alpha_pixels"] for frame in report["frames"]], [1] * 4)
        self.assertTrue(all(frame["bbox"][0] > 0 and frame["bbox"][1] > 0 for frame in report["frames"]))
        self.run_cli("approve", "--batch-id", record["batch_id"], "--reviewer", "test_fixture")
        self.run_cli("build")
        exported = self.workspace / "exports" / "sample" / record["batch_id"] / "frames" / "walk_s_00.png"
        with Image.open(exported) as image:
            self.assertEqual(image.convert("RGBA").getpixel((0, 0))[3], 0)
        self.assertEqual([path.read_bytes() for path in sources], original)

    def test_missing_frames_and_canon_mismatch(self):
        self.populate(3)
        self.run_cli("validate", success=False)
        record_path = next((self.workspace / "batches").glob("*.json"))
        record = json.loads(record_path.read_text())
        record["canon_version"] = "old"
        record_path.write_text(json.dumps(record))
        self.run_cli("validate", success=False)
        report = json.loads((self.workspace / "reports" / f"{record['batch_id']}.json").read_text())
        self.assertTrue(any("Canon version mismatch" in e for e in report["errors"]))
        self.assertTrue(any("missing/extra" in e for e in report["errors"]))

    def test_ambiguous_name_and_duplicate_frame_index(self):
        path = self.workspace / "imports" / "unclear.png"
        path.parent.mkdir(parents=True)
        path.write_bytes(b"x")
        self.run_cli("ingest", success=False)
        review = json.loads((self.workspace / "reports" / "import_review.json").read_text())
        self.assertEqual(review["status"], "review_required")
        path.unlink()
        one = self.png(0)
        two = self.png(1)
        (path.parent / "manifest.json").write_text(json.dumps({
            "character_id": "sample", "action": "walk", "direction": "S",
            "frames": [{"file": one.name, "frame_index": 0}, {"file": two.name, "frame_index": 0}]
        }))
        self.run_cli("ingest", success=False)

    def test_manifest_canon_mismatch(self):
        one = self.png(0)
        (one.parent / "manifest.json").write_text(json.dumps({
            "character_id": "sample", "canon_version": "wrong", "action": "walk", "direction": "S",
            "frames": [{"file": one.name, "frame_index": 0}]
        }))
        self.run_cli("ingest", success=False)
        self.assertEqual(list((self.workspace / "batches").glob("*.json")), [])

    def test_variable_resolution_uses_one_scale_and_anchor(self):
        for index in range(4):
            self.png(index, width=192 + index * 16, height=192 + index * 16)
        self.run_cli("ingest")
        self.run_cli("validate")
        record = json.loads(next((self.workspace / "batches").glob("*.json")).read_text())
        self.run_cli("approve", "--batch-id", record["batch_id"], "--reviewer", "test_fixture")
        self.run_cli("build")
        metadata = json.loads((self.workspace / "exports" / "sample" / record["batch_id"] / "metadata.json").read_text())
        self.assertEqual(len(metadata["positions"]), 4)
        self.assertEqual({tuple(row["anchor"]) for row in metadata["positions"]}, {(64, 115)})


if __name__ == "__main__":
    unittest.main()
