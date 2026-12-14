// Run after render_room_poses.py and pack_toon.gd -- rooms for all eight residents.
import { readFileSync, readdirSync, writeFileSync } from "node:fs";
import { createHash } from "node:crypto";
import { fileURLToPath } from "node:url";
import { join } from "node:path";

const root = fileURLToPath(new URL("../../../", import.meta.url));
const data = join(root, "godot/data/idle_game");
const assets = "assets/candidates/v2_venue_poses";
const dir = join(root, "godot", assets);
const sheets = {};
const source = {
  distribution_allowed: false,
  status: "local_candidate",
  renderer: "art/characters/turns/render_room_poses.py",
  packer: "art/characters/turns/pack_toon.gd",
  frame_size: 512,
  foot_pivot: [256, 456],
  models: {},
  sprites: []
};
const hash = bytes => createHash("sha256").update(bytes).digest("hex");
const check = process.argv.includes("--check");
const cast = ["village", "roster_additions"].flatMap(file =>
  JSON.parse(readFileSync(join(data, file + ".json"), "utf8")).residents);

for (const { id } of cast) {
  const model = `art/characters/${id}/solo_3d_v2/motions.blend`;
  source.models[model] = hash(readFileSync(join(root, model)));
  if (["kani", "kurimanju"].includes(id)) {
    const meal = `art/characters/${id}/solo_3d_v2/ramen.blend`;
    source.models[meal] = hash(readFileSync(join(root, meal)));
  }
  const resident = sheets[id] = {};
  for (const file of readdirSync(join(dir, id)).filter(s => s.endsWith(".png")).sort()) {
    const name = file.slice(0, -4);
    const png = readFileSync(join(dir, id, file));
    const frames = name.startsWith("idle_") ? 4 : 8;
    if (png.readUInt32BE(16) !== source.frame_size * frames || png.readUInt32BE(20) !== source.frame_size) {
      throw Error(`Invalid tile bounds in ${id}/${file}`);
    }
    const path = `res://${assets}/${id}/${file}`;
    source.sprites.push({ path, frames, sha256: hash(png) });
    resident[name] = path;
  }
  for (const name of ["idle_S", "idle_NW", "clip_context_sleeping_S", "clip_studying_S"]) {
    if (!resident[name]) throw Error(`Missing ${id} ${name}`);
  }
}

function store(file, value) {
  const text = JSON.stringify(value, null, 2) + "\n";
  if (!check) writeFileSync(file, text);
  else if (readFileSync(file, "utf8") !== text) throw Error("Stale room poses " + file);
}
store(join(dir, "SOURCE.json"), source);
store(join(data, "room_poses.json"), sheets);
console.log(`${cast.length} residents, ${source.sprites.length} animations, ${source.sprites.reduce((n, s) => n + s.frames, 0)} frames`);
