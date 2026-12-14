import { collectIdleRuntimeDependencies } from "./asset_pipeline/idle_runtime_dependencies.mjs";
import { spawnSync } from "node:child_process";
import { access, chmod, cp, mkdir, readdir, readFile, realpath, rm, stat, utimes, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const godotDir = resolve(root, "godot");
const args = process.argv.slice(2);
if (args.some(arg => arg !== "--idle-mvp")) {
  throw Error("Local PoC usage: node tools/build_local_app.mjs [--idle-mvp]. For release checks use tools/build_standalone_app.mjs --idle-mvp --check.");
}
const idleMvp = args.includes("--idle-mvp");
const appName = `Chiikawa Agent Office ${idleMvp ? "V2" : "Dev"}`;
const bundleNode = idleMvp && process.env.CHIIKAWA_BUNDLE_NODE === "1";
const app = resolve(root, `dist/${appName}.app`);
const zip = resolve(root, `dist/${appName}.zip`);
const contents = resolve(app, "Contents");
const macOS = resolve(contents, "MacOS");
const resources = resolve(contents, "Resources");
const executable = resolve(macOS, appName);
const godot = process.env.CHIIKAWA_GODOT_BIN ?? spawnSync("which", ["godot"], { encoding: "utf8" }).stdout.trim();

if (!godot) throw Error("Godot must be installed and available on PATH (or set CHIIKAWA_GODOT_BIN).");

async function exists(path) {
  try { await access(path); return true; } catch { return false; }
}

async function isFile(path) {
  try { return (await stat(path)).isFile(); } catch { return false; }
}

await rm(app, { recursive: true, force: true });
await rm(zip, { force: true });
await mkdir(macOS, { recursive: true });
await mkdir(resources, { recursive: true });

// 1. Bundle Godot.app thinned to current architecture and stripped of debug symbols (~161 MB vs 339 MB).
const realGodot = await realpath(godot);
const godotAppDir = resolve(dirname(realGodot), "../..");
const bundledGodotApp = resolve(resources, "Godot.app");
const bundledGodotBin = resolve(bundledGodotApp, "Contents/MacOS/Godot");
if (godotAppDir.endsWith(".app") && await exists(resolve(godotAppDir, "Contents/Info.plist"))) {
  await cp(godotAppDir, bundledGodotApp, { recursive: true });
} else {
  await mkdir(dirname(bundledGodotBin), { recursive: true });
  await cp(realGodot, bundledGodotBin);
}
await chmod(bundledGodotBin, 0o755);
const arch = process.arch === "arm64" ? "arm64" : "x86_64";
const thinOut = `${bundledGodotBin}.${arch}`;
if (spawnSync("lipo", ["-thin", arch, bundledGodotBin, "-output", thinOut]).status === 0) {
  await rm(bundledGodotBin, { force: true });
  await cp(thinOut, bundledGodotBin);
  await rm(thinOut, { force: true });
}
spawnSync("strip", ["-x", bundledGodotBin]);
spawnSync("codesign", ["--force", "--sign", "-", bundledGodotApp]);

// 2. Collect exact runtime-used assets and classify raw FileAccess vs ResourceLoader (.import + .ctex).
const rawOnlyFiles = new Set(idleMvp ? [] : [
  "assets/candidates/chiikawa_idle_front_v1/chiikawa_idle_S_00.png",
  "assets/candidates/codex_minipet_pack/manifest.json",
  "assets/candidates/usagi_codex_side_scale_v1/manifest.json",
]);

if (!idleMvp) {
for (const m of (await readFile(resolve(godotDir, "data/world_events.json"), "utf8")).matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
  rawOnlyFiles.add(m[1]);
}

const ambientTxt = await readFile(resolve(godotDir, "data/ambient_villagers.json"), "utf8");
for (const m of ambientTxt.matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
  const rel = m[1];
  rawOnlyFiles.add(rel);
  if (rel.endsWith(".json") && await isFile(resolve(godotDir, rel))) {
    const manifest = JSON.parse(await readFile(resolve(godotDir, rel), "utf8"));
    for (const anim of Object.values(manifest.animations ?? {})) {
      for (const frame of anim.frames ?? []) {
        rawOnlyFiles.add(join(dirname(rel), frame));
      }
    }
  }
}

for (const m of (await readFile(resolve(godotDir, "scripts/guest_visitors.gd"), "utf8")).matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
  rawOnlyFiles.add(m[1]);
}

const cast8 = ["chiikawa", "hachiware", "usagi", "momonga", "kurimanju", "rakko", "shisa", "kani"];
for (const character of cast8) {
  for (const file of ["idle.png", "running_right.png", "running_left.png"]) {
    rawOnlyFiles.add(join("assets/candidates/codex_minipet_pack", character, file));
  }
}

for (const dirRel of [
  "assets/candidates/usagi_codex_side_scale_v1",
  "assets/candidates/momonga_ground_walk_context_v1",
  "assets/candidates/momonga_front_back_walk_context_v1",
  "assets/candidates/rakko_front_back_walk_context_v1",
  "assets/candidates/shisa_side_walk_context_v2",
]) {
  for (const file of await readdir(resolve(godotDir, dirRel))) {
    if ((file.endsWith(".png") || file.endsWith(".json")) && !file.includes("source_spritesheet") && !file.includes("contact")) {
      rawOnlyFiles.add(join(dirRel, file));
    }
  }
}

for (const dir of await readdir(resolve(godotDir, "assets/candidates"))) {
  if (!dir.endsWith("_action_clips")) continue;
  const idxRel = join("assets/candidates", dir, "index.json");
  const idxFull = resolve(godotDir, idxRel);
  if (!await isFile(idxFull)) continue;
  rawOnlyFiles.add(idxRel);
  const idx = JSON.parse(await readFile(idxFull, "utf8"));
  for (const rel of idx.clips ?? []) {
    const clipRel = join("assets/candidates", dir, rel);
    const clipFull = resolve(godotDir, clipRel);
    if (await isFile(clipFull)) {
      rawOnlyFiles.add(clipRel);
      const clip = JSON.parse(await readFile(clipFull, "utf8"));
      if (clip.sheet_path) {
        const sheetRel = clip.sheet_path.startsWith("res://")
          ? clip.sheet_path.slice("res://".length)
          : join(dirname(clipRel), clip.sheet_path);
        rawOnlyFiles.add(sheetRel);
      }
    }
  }
}
}

const importedFiles = new Set();
if (idleMvp) {
  const village = JSON.parse(await readFile(resolve(godotDir, "data/idle_game/village.json"), "utf8"));
  const rosterAdditions = JSON.parse(await readFile(resolve(godotDir, "data/idle_game/roster_additions.json"), "utf8"));
  const runtime = await collectIdleRuntimeDependencies(godotDir);
  if (runtime.missing.length) throw Error(`Missing idle dependencies: ${runtime.missing.join(", ")}`);
  for (const rel of runtime.files.keys()) rawOnlyFiles.add(rel);
  for (const rel of runtime.assets.keys()) {
    // CastArt formats its direction filenames at runtime. Momonga uses the
    // generated names below; the other cast members load embedded walk.res.
    if (!rel.includes("%") && /\.(png|jpg|webp|svg|res|tres)$/.test(rel)) importedFiles.add(rel);
  }
  // Runtime paths assembled from a model ID or outfit folder have no literal file reference.
  for (const folder of ["v2_gray_passers", "v2_ticket_flight"]) {
    const rel = join("assets/candidates", folder);
    for (const name of await readdir(resolve(godotDir, rel))) {
      if (name.endsWith(".png")) importedFiles.add(join(rel, name));
    }
  }
  for (const resident of [...village.residents, ...rosterAdditions.residents]) {
    importedFiles.add(`assets/candidates/v2_interior_models/${resident.id}_room.png`);
  }
  const hunt = "assets/candidates/hachiware_hunt_v2";
  importedFiles.add(join(hunt, "walk.res"));
  rawOnlyFiles.add(join(hunt, "index.json"));
  rawOnlyFiles.add(join(hunt, "hunting/action.json"));
  importedFiles.add(join(hunt, "hunting/sheet.png"));
  // Text resources can point to an atlas outside the scene's own dependencies.
  for (const rel of importedFiles) {
    if (!rel.endsWith(".tres")) continue;
    const source = await readFile(resolve(godotDir, rel), "utf8");
    for (const [, texture] of source.matchAll(/path="res:\/\/(assets\/[^"]+)"/g)) importedFiles.add(texture);
  }
  for (const side of ["left", "right"]) {
    rawOnlyFiles.add(`assets/candidates/momonga_ground_walk_context_v1/${side}.png`);
  }
  for (const side of ["front", "back"]) {
    for (const frame of [0, 1]) {
      rawOnlyFiles.add(`assets/candidates/momonga_front_back_walk_context_v1/${side}_${frame}.png`);
    }
  }

  const ambientArt = JSON.parse(await readFile(resolve(godotDir, "data/ambient_villagers.json"), "utf8")).art;
  if (ambientArt.sprites_resource) importedFiles.add(ambientArt.sprites_resource.slice(6));
  for (const frames of Object.values(ambientArt.animations ?? {})) {
    for (const path of frames) rawOnlyFiles.add(path.slice(6));
  }
  for (const resident of [...village.residents, ...rosterAdditions.residents]) {
    const generatedIndex = `assets/generated/${resident.id}_action_clips/index.json`;
    const candidateIndex = `assets/candidates/${resident.id}_action_clips/index.json`;
    const indexRel = resident.action_index?.slice(6) ?? (await isFile(resolve(godotDir, generatedIndex)) ? generatedIndex : candidateIndex);
    const index = JSON.parse(await readFile(resolve(godotDir, indexRel), "utf8"));
    rawOnlyFiles.add(indexRel);
    const selected = new Set([...village.action_clip_ids, ...(resident.action_clip_ids ?? [])]);
    // These clips are selected by the village and resident scripts at spawn.
    if (resident.id === "shisa") selected.add("shisa_v1_serve");
    if (selected.has("grass_pull") && ["kani", "rakko", "kurimanju", "momonga"].includes(resident.id)) {
      selected.add(`${resident.id}_v1_field_work`);
    }
    for (const clip of index.clips ?? []) {
      if (!selected.has(clip.split("/")[0])) continue;
      const manifestRel = join(dirname(indexRel), clip);
      const manifest = JSON.parse(await readFile(resolve(godotDir, manifestRel), "utf8"));
      rawOnlyFiles.add(manifestRel);
      importedFiles.add(manifest.sheet_path.startsWith("res://")
        ? manifest.sheet_path.slice(6) : join(dirname(manifestRel), manifest.sheet_path));
    }
  }
}
async function scanForImported(dir) {
  for (const entry of await readdir(dir, { withFileTypes: true })) {
    const full = join(dir, entry.name);
    if (entry.isDirectory()) {
      if (full.endsWith("scripts/sprite_studio")) continue;
      await scanForImported(full);
    } else if (/\.(gd|tscn|tres)$/.test(entry.name)) {
      if (["action_clips.gd", "cast_director.gd", "guest_visitors.gd", "village_explorer_actor.gd", "village_world_events.gd", "ambient_villagers.gd"].includes(entry.name)) continue;
      const txt = await readFile(full, "utf8");
      for (const m of txt.matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
        if (await isFile(resolve(godotDir, m[1]))) importedFiles.add(m[1]);
      }
    }
  }
}
if (!idleMvp) {
await scanForImported(resolve(godotDir, "scripts"));
await scanForImported(resolve(godotDir, "scenes"));
await scanForImported(resolve(godotDir, "world"));

// Pictures named only in data files (shop and house interiors) never appear in a .gd, so scan them too.
for (const dataFile of ["district_scenery.json", "venues.json", "house_interiors.json", ...(idleMvp ? ["idle_game/village.json"] : [])]) {
  for (const m of (await readFile(resolve(godotDir, "data", dataFile), "utf8")).matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
    if (await isFile(resolve(godotDir, m[1]))) importedFiles.add(m[1]);
  }
}
for (const file of await readdir(resolve(godotDir, "assets/candidates/chiikawa_user_sheet"))) {
  if (/^(idle|walk)_[NESW]{1,2}\.png$/.test(file)) {
    importedFiles.add(join("assets/candidates/chiikawa_user_sheet", file));
  }
}
for (const rel of Array.from(importedFiles)) {
  const full = resolve(godotDir, rel);
  if (/\.(tres|tscn)$/.test(rel) && await isFile(full)) {
    const txt = await readFile(full, "utf8");
    for (const m of txt.matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
      if (await isFile(resolve(godotDir, m[1]))) importedFiles.add(m[1]);
    }
  }
}
}

// 3. Populate slimmed Contents/Resources/godot directory.
const bundledGodot = resolve(resources, "godot");
await mkdir(bundledGodot, { recursive: true });
const projectCfg = (await readFile(resolve(godotDir, "project.godot"), "utf8"))
  .replace(/\[editor_plugins\][\s\S]*?(?=\n\[|$)/, "")
  .replace('run/main_scene="res://scenes/main.tscn"',
    `run/main_scene="res://scenes/${idleMvp ? "idle_village" : "main"}.tscn"`);
await writeFile(resolve(bundledGodot, "project.godot"), projectCfg);

const ctexFiles = new Set();
if (await isFile(resolve(godotDir, "icon.svg"))) {
  await cp(resolve(godotDir, "icon.svg"), resolve(bundledGodot, "icon.svg"));
  if (await isFile(resolve(godotDir, "icon.svg.import"))) {
    const impPath = resolve(godotDir, "icon.svg.import");
    await cp(impPath, resolve(bundledGodot, "icon.svg.import"));
    for (const m of (await readFile(impPath, "utf8")).matchAll(/res:\/\/\.godot\/imported\/([^\s"'\)\]]+)/g)) {
      ctexFiles.add(m[1]);
    }
  }
}

if (!idleMvp) {
  for (const dir of ["scripts", "scenes", "world", "data"]) {
    const src = resolve(godotDir, dir);
    if (!await exists(src)) continue;
    await cp(src, resolve(bundledGodot, dir), {
      recursive: true,
      filter: path => !path.endsWith("/scripts/sprite_studio") && !path.includes("/scripts/sprite_studio/")
    });
  }
}

for (const rel of rawOnlyFiles) {
  const src = resolve(godotDir, rel);
  if (!await isFile(src)) {
    if (idleMvp) throw Error(`Missing idle runtime file: ${rel}`);
    continue;
  }
  const dst = resolve(bundledGodot, rel);
  await mkdir(dirname(dst), { recursive: true });
  await cp(src, dst);
  if (rel.endsWith(".gd") && await isFile(`${src}.uid`)) await cp(`${src}.uid`, `${dst}.uid`);
}

for (const rel of importedFiles) {
  const src = resolve(godotDir, rel);
  if (!await isFile(src)) {
    if (idleMvp) throw Error(`Missing idle runtime asset: ${rel}`);
    continue;
  }
  const dst = resolve(bundledGodot, rel);
  await mkdir(dirname(dst), { recursive: true });
  const impSrc = `${src}.import`;
  if (await isFile(impSrc)) {
    await cp(impSrc, `${dst}.import`);
    for (const m of (await readFile(impSrc, "utf8")).matchAll(/res:\/\/\.godot\/imported\/([^\s"'\)\]]+)/g)) {
      ctexFiles.add(m[1]);
    }
    if (idleMvp || !rel.endsWith(".png")) {
      await cp(src, dst);
    }
  } else {
    await cp(src, dst);
  }
}

const bundledImported = resolve(bundledGodot, ".godot/imported");
await mkdir(bundledImported, { recursive: true });
for (const meta of ["uid_cache.bin", "global_script_class_cache.cfg"]) {
  const src = resolve(godotDir, ".godot", meta);
  if (await isFile(src)) await cp(src, resolve(bundledGodot, ".godot", meta));
}
for (const ctex of ctexFiles) {
  const src = resolve(godotDir, ".godot/imported", ctex);
  if (await isFile(src)) await cp(src, resolve(bundledImported, ctex));
  else if (idleMvp) throw Error(`Missing imported idle texture: ${ctex}`);
}

// 4. Bundle Bridge and log forwarders.
await mkdir(resolve(resources, "bridge/node_modules"), { recursive: true });
for (const file of await readdir(resolve(root, "bridge"))) {
  if ((file.endsWith(".ts") && !file.startsWith("test_")) || file === "package.json") {
    await cp(resolve(root, "bridge", file), resolve(resources, "bridge", file));
  }
}
await cp(resolve(root, "bridge/node_modules/ws"), resolve(resources, "bridge/node_modules/ws"), { recursive: true });

await mkdir(resolve(resources, "tools"), { recursive: true });
const launcherFiles = ["launch_local.mjs", "forward_codex_logs.ts", "forward_claude_logs.ts"];
if (idleMvp) launcherFiles.push("resident_qwen.py", "resident_choices.npz");
for (const file of launcherFiles) {
  await cp(resolve(root, "tools", file), resolve(resources, "tools", file));
}

// Use a standalone Node distribution. Homebrew binaries depend on the build machine's dylibs.
if (bundleNode) {
  const node = process.execPath;
  const libraries = spawnSync("otool", ["-L", node], { encoding: "utf8" });
  const dependencies = libraries.stdout?.trim().split("\n").slice(1) ?? [];
  if (Number(process.versions.node.split(".")[0]) < 24 || libraries.status !== 0 ||
      dependencies.some(line => !/^\s+\/(System|usr\/lib)\//.test(line))) {
    throw Error("Run the bundler with standalone Node.js 24+ for macOS.");
  }
  await cp(resolve(dirname(node), "../LICENSE"), resolve(resources, "Node-LICENSE.txt"));
  await cp(node, resolve(macOS, "node"));
}

// Finder/Launchpad icon (art/app_icon/AppIcon.icns) and the picture the game sets as its Dock icon at run time.
await cp(resolve(root, "art/app_icon/AppIcon.icns"), resolve(resources, "AppIcon.icns"));
await cp(resolve(godotDir, "app_icon.png"), resolve(bundledGodot, "app_icon.png"));

await writeFile(resolve(contents, "Info.plist"), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.chiikawa-agent-office.${idleMvp ? "mvp" : "dev"}</string>
  <key>CFBundleName</key><string>Chiikawa ${idleMvp ? "V2" : "Dev"}</string>
  <key>CFBundleDisplayName</key><string>${appName}</string>
  <key>CFBundleExecutable</key><string>${appName}</string>
  <key>CFBundleIconFile</key><string>AppIcon</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  ${idleMvp ? "<key>CFBundleShortVersionString</key><string>0.1.0</string>" : ""}
  <key>CFBundleVersion</key><string>1</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
`);

await writeFile(executable, `#!/bin/sh
set -eu
export PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.volta/bin:$HOME/.asdf/shims:$PATH"
app_contents=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
repo_dir=""
${idleMvp ? '' : 'repo_dir=$(CDPATH= cd -- "$app_contents/../.." 2>/dev/null && pwd -P || true)'}
if [ -n "$repo_dir" ] && [ -f "$repo_dir/tools/launch_local.mjs" ] && [ -f "$repo_dir/godot/project.godot" ]; then
  project_dir="$repo_dir"
else
  project_dir="$app_contents/Resources"
  support_dir="$HOME/Library/Application Support/Chiikawa Agent Office Dev"
  mkdir -p "$support_dir"
  export CHIIKAWA_BRIDGE_TOKEN_PATH="\${CHIIKAWA_BRIDGE_TOKEN_PATH:-$support_dir/bridge.token}"
  export CHIIKAWA_ORCA_HISTORY_PATH="\${CHIIKAWA_ORCA_HISTORY_PATH:-$support_dir/orca_history.json}"
fi
${idleMvp ? 'export CHIIKAWA_RESIDENT_QWEN="${CHIIKAWA_RESIDENT_QWEN:-1}"' : ""}
${bundleNode ? 'export CHIIKAWA_NODE_BIN="$app_contents/MacOS/node"' : ""}
if [ -z "\${CHIIKAWA_GODOT_BIN:-}" ]; then
  if [ -x "$app_contents/Resources/Godot.app/Contents/MacOS/Godot" ]; then CHIIKAWA_GODOT_BIN="$app_contents/Resources/Godot.app/Contents/MacOS/Godot"; else CHIIKAWA_GODOT_BIN="godot"; fi
fi
if [ -z "\${CHIIKAWA_NODE_BIN:-}" ]; then
  if command -v node >/dev/null 2>&1; then
    CHIIKAWA_NODE_BIN=$(command -v node)
  elif [ -d "$HOME/.nvm/versions/node" ]; then
    latest_nvm=$(ls -1d "$HOME/.nvm/versions/node"/*/bin/node 2>/dev/null | tail -n 1 || true)
    if [ -n "$latest_nvm" ] && [ -x "$latest_nvm" ]; then CHIIKAWA_NODE_BIN="$latest_nvm"; fi
  fi
fi
export CHIIKAWA_NODE_BIN="\${CHIIKAWA_NODE_BIN:-}" CHIIKAWA_GODOT_BIN
if [ -n "$CHIIKAWA_NODE_BIN" ] && [ -x "$CHIIKAWA_NODE_BIN" ]; then
  exec "$CHIIKAWA_NODE_BIN" "$project_dir/tools/launch_local.mjs" "$@"${idleMvp ? ' res://scenes/idle_village.tscn' : ''}
else
  exec "$CHIIKAWA_GODOT_BIN" --path "$project_dir/godot" "$@"${idleMvp ? ' res://scenes/idle_village.tscn' : ''}
fi
`);
await chmod(executable, 0o755);
if (idleMvp) {
  for (const args of [["--force", "--sign", "-"], ["--verify", "--deep", "--strict"]]) {
    if (spawnSync("codesign", [...args, app], { stdio: "inherit" }).status !== 0) {
      throw Error("Failed to sign or verify the local V2 app.");
    }
  }
}
const now = new Date();
await utimes(app, now, now);
const archive = spawnSync("ditto", ["-c", "-k", "--sequesterRsrc", "--keepParent", app, zip], { stdio: "inherit" });
if (archive.status !== 0) throw Error("Could not archive the local app.");
console.log(`Built self-contained local app: ${app}`);
console.log(`Built local PoC archive: ${zip}`);
