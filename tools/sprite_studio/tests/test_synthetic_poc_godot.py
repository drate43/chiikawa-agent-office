"""Synthetic 14-frame PoC through the real Godot headless exporter.

No generated drawing is canon art. All inputs and exported resources live in a
temporary project and are removed with the test fixture.
"""

import json
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

from PIL import Image, ImageDraw


REPO = Path(__file__).resolve().parents[3]
CLI = REPO / "tools" / "sprite_studio" / "sprite_studio.py"
EXPORTER = REPO / "godot" / "scripts" / "sprite_studio" / "export_sprite_frames.gd"


class SyntheticPocGodotTest(unittest.TestCase):
    def test_master_idle_walk_run_sleep_and_real_godot_export(self):
        godot = shutil.which("godot")
        if godot is None:
            self.skipTest("Godot CLI unavailable")
        with tempfile.TemporaryDirectory() as temp:
            base = Path(temp)
            workspace = base / "studio"
            project = base / "godot"
            project.mkdir()
            (project / "project.godot").write_text("config_version=5\n[application]\nconfig/name=\"Sprite Studio Fixture\"\n")
            exporter = project / "scripts" / "sprite_studio" / "export_sprite_frames.gd"
            exporter.parent.mkdir(parents=True)
            shutil.copy2(EXPORTER, exporter)

            def cli(*args):
                result = subprocess.run([sys.executable, str(CLI), "--workspace", str(workspace), *args], capture_output=True, text=True)
                self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
                return result.stdout

            cli("init-character", "--character", "synthetic_mob")
            definition_path = workspace / "definitions" / "synthetic_mob.json"
            definition = json.loads(definition_path.read_text())
            definition["name"] = "Synthetic fixture only"
            definition["reference_sources"] = ["synthetic_test_fixture_no_canon_reference"]
            master_path = workspace / "master.png"
            self._draw(master_path, 0, "idle")
            definition["master_images"] = {"S": str(master_path)}
            definition_path.write_text(json.dumps(definition))

            actions = {"idle": 2, "walk": 4, "run": 4, "sleep": 4}
            animation_dir = workspace / "animations"
            animation_dir.mkdir()
            for action, count in actions.items():
                (animation_dir / f"{action}.json").write_text(json.dumps({
                    "id": action, "directions": ["S"], "frame_count": count, "key_poses": [],
                    "fps": 6 if action == "walk" else 9 if action == "run" else 2,
                    "loop_mode": "loop", "anchor_policy": "foot", "transition_rules": {}, "character_overrides": {}
                }))
                for index in range(count):
                    self._draw(workspace / "imports" / f"synthetic_mob__{action}__S__{index:02d}.png", index, action)
            cli("ingest", "--character", "synthetic_mob")
            cli("validate", "--character", "synthetic_mob")
            cli("preview", "--character", "synthetic_mob")
            batches = sorted((workspace / "batches").glob("*.json"))
            self.assertEqual(len(batches), 4)
            for path in batches:
                batch = json.loads(path.read_text())
                self.assertIn(batch["approval_status"], ("validated", "review_required"))  # never canon approval
                cli("approve", "--batch-id", batch["batch_id"], "--reviewer", "synthetic_fixture_test")
            cli("build", "--character", "synthetic_mob")
            output = "res://assets/candidates/sprite_studio/synthetic_mob/sprite_frames.tres"
            result = cli("export-godot", "--character", "synthetic_mob", "--godot-project", str(project), "--godot-output", output, "--godot-bin", godot)
            self.assertIn("SPRITE STUDIO EXPORT PASS", result)
            self.assertTrue((project / output.removeprefix("res://")).is_file())
            manifest = json.loads((workspace / "exports" / "synthetic_mob" / "godot_manifest.json").read_text())
            self.assertEqual(len(manifest["animations"]), 4)
            self.assertEqual(sum(len(a["frames"]) for a in manifest["animations"]), 14)
            self.assertEqual(manifest["release_status"], "candidate_only")
            self.assertTrue(master_path.is_file())

    @staticmethod
    def _draw(path, index, action):
        path.parent.mkdir(parents=True, exist_ok=True)
        image = Image.new("RGBA", (192, 192), (0, 0, 0, 0))
        draw = ImageDraw.Draw(image)
        if action == "sleep":
            draw.ellipse((42 + index, 78, 148 + index, 138), fill=(115, 115, 120, 255))
        else:
            draw.ellipse((55 + index * 2, 38, 133 + index * 2, 151), fill=(115, 115, 120, 255))
        image.save(path)


if __name__ == "__main__":
    unittest.main()
