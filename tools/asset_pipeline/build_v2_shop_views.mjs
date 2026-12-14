// Render the same editable stall geometry as the village. All actors remain live.
import { execFileSync } from "node:child_process";
import { createHash } from "node:crypto";
import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

const root = fileURLToPath(new URL("../../", import.meta.url));
const candidates = join(root, "godot/assets/candidates");
const output = "v2_interior_models";
const generator = "art/environment/interiors/rooms.py";
const folder = join(candidates, output);
const sha = file => createHash("sha256").update(readFileSync(file)).digest("hex");

if (!process.argv.includes("--check")) {
  execFileSync(process.env.BLENDER || "blender",
    ["-b", "--factory-startup", "-t", "7", "--python-exit-code", "1", "-P", generator],
    { cwd: root, stdio: "inherit" });
}
const data = JSON.parse(readFileSync(join(folder, "SOURCE.json"), "utf8"));
for (const [base, entries] of [[root, data.source_hashes], [candidates, data.inputs]]) {
  for (const [file, expected] of Object.entries(entries)) {
    if (sha(join(base, file)) !== expected) throw Error("Rebuild after changes to " + file);
  }
}
const residents = ["chiikawa", "hachiware", "usagi", "momonga", "kani", "rakko", "shisa", "kurimanju"];
const pending = new Set(["ramen", "pochette", "labor", "exam_study", "bookshop_visit",
  ...residents.flatMap(id => [id + "_room", id + "_room_night"])]
  .map(key => "res://assets/candidates/" + output + "/" + key + ".png"));
for (const {path, sha256} of data.sprites) {
  if (!pending.delete(path)) throw Error("Duplicate or unknown plate " + path);
  const file = join(root, "godot", path.slice("res://".length));
  const header = readFileSync(file);
  if (header.readUInt32BE(16) !== 504 * data.density || header.readUInt32BE(20) !== 300 * data.density
      || data.density < 3 || sha(file) !== sha256) throw Error("Invalid room " + path);
}
if (pending.size) throw Error("Missing room " + [...pending].join(", "));
console.log("Checked " + data.sprites.length + " V2 Blender room plates");
