import { spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { access, cp, mkdir, mkdtemp, readFile, readdir, rm, writeFile, chmod } from "node:fs/promises";
import { tmpdir } from "node:os";
import { basename, dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { validateActionClips } from "./asset_pipeline/action_release_gate.mjs";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const godotProject = join(root, "godot");
const output = join(root, "dist", "Chiikawa Agent Office.app");
const checkOnly = process.argv.includes("--check");
const idleMvp = process.argv.includes("--idle-mvp");

async function exists(path) {
  try { await access(path); return true; } catch { return false; }
}

async function filesUnder(path, rejectSymlinks = true) {
  if (!await exists(path)) return [];
  const files = [];
  for (const entry of await readdir(path, { withFileTypes: true })) {
    const child = join(path, entry.name);
    if (entry.isSymbolicLink()) {
      if (rejectSymlinks) throw Error(`Symbolic link in release inputs: ${relative(root, child)}`);
      files.push(child);
    } else if (entry.isDirectory()) files.push(...await filesUnder(child, rejectSymlinks));
    else if (entry.isFile()) files.push(child);
  }
  return files;
}

const runtimeDirs = ["scripts", "scenes", "world", "data"];
const errors = [];
const generated = await filesUnder(join(godotProject, "assets/generated"));
const approved = await filesUnder(join(root, "reviews/approved"));
const idleRuntimeFiles = new Set(["scenes/idle_village.tscn", "data/idle_game/village.json"]);
const idleAssetFiles = new Set();
if (idleMvp) {
  const pending = ["scenes/idle_village.tscn"];
  while (pending.length) {
    const path = pending.pop();
    let source;
    try { source = await readFile(join(godotProject, path), "utf8"); }
    catch { errors.push(`${path}: 새 마을 런타임 파일이 없습니다.`); continue; }
    for (const match of source.matchAll(/res:\/\/((?:scripts|scenes)\/[^\s"']+\.(?:gd|tscn))/g)) {
      if (!idleRuntimeFiles.has(match[1])) { idleRuntimeFiles.add(match[1]); pending.push(match[1]); }
    }
  }
  let village;
  try { village = JSON.parse(await readFile(join(godotProject, "data/idle_game/village.json"), "utf8")); }
  catch { errors.push("data/idle_game/village.json: 새 마을 데이터를 읽지 못했습니다."); }
  if (village) {
    for (const match of JSON.stringify(village).matchAll(/res:\/\/(assets\/[^"\s]+)/g)) idleAssetFiles.add(match[1]);
    for (const resident of village.residents ?? []) {
      if (typeof resident.id !== "string" || !/^[a-z0-9][a-z0-9_-]*$/.test(resident.id)) {
        errors.push("data/idle_game/village.json: 주민 ID가 올바르지 않습니다.");
        continue;
      }
      if (!await exists(join(godotProject, `assets/generated/${resident.id}/character.json`))) {
        errors.push(`${resident.id}: 승인된 캐릭터 manifest가 없습니다.`);
      }
      if (resident.walk !== `res://assets/generated/${resident.id}/walk.res`) {
        errors.push(`${resident.id}: 승인된 캐릭터 walk.res 경로가 필요합니다.`);
      }
      if (resident.walk === `res://assets/generated/${resident.id}/walk.res`) {
        idleAssetFiles.add(`assets/generated/${resident.id}/walk.png`);
      }
      const indexRel = `assets/generated/${resident.id}_action_clips/index.json`;
      idleAssetFiles.add(indexRel);
      try {
        const index = JSON.parse(await readFile(join(godotProject, indexRel), "utf8"));
        const selected = new Set([...(village.action_clip_ids ?? []), ...(resident.action_clip_ids ?? [])]);
        const found = new Set();
        for (const clip of index.clips ?? []) {
          const id = clip.split("/")[0];
          if (!selected.has(id)) continue;
          found.add(id);
          const manifestRel = join(dirname(indexRel), clip);
          idleAssetFiles.add(manifestRel);
          const manifest = JSON.parse(await readFile(join(godotProject, manifestRel), "utf8"));
          idleAssetFiles.add(manifest.sheet_path.startsWith("res://")
            ? manifest.sheet_path.slice(6) : join(dirname(manifestRel), manifest.sheet_path));
        }
        for (const id of selected) if (!found.has(id)) errors.push(`${indexRel}: 필수 행동 클립 ${id}이 없습니다.`);
      } catch { errors.push(`${indexRel}: 승인 행동 클립 의존성을 읽지 못했습니다.`); }
    }
  }
  for (const path of idleRuntimeFiles) {
    if (path.endsWith(".json")) continue;
    try {
      const source = await readFile(join(godotProject, path), "utf8");
      const checkedSource = path === "scripts/action_clips.gd"
        ? source.replace('static var roots: Array = ["res://assets/generated/", "res://assets/candidates/"]', "")
        : source;
      for (const match of checkedSource.matchAll(/res:\/\/(assets\/[^\s"'\)\]]+)/g)) {
        if (!match[1].endsWith("/")) idleAssetFiles.add(match[1]);
      }
    } catch { /* Missing runtime files are reported above. */ }
  }
  for (const path of idleAssetFiles) {
    if (!path.startsWith("assets/generated/")) errors.push(`${path}: 새 마을 릴리스에는 승인 generated 에셋만 허용됩니다.`);
    else if (!await exists(join(godotProject, path))) errors.push(`${path}: 새 마을 릴리스 에셋이 없습니다.`);
  }
}
errors.push(...await validateActionClips(root, generated, approved));
const validReviews = [];
for (const path of approved.filter(path => path.endsWith(".json"))) {
  try {
    const review = JSON.parse(await readFile(path, "utf8"));
    if (review.kind !== "action_clip" && review.manual_approved === true && review.stale === false && review.official_reference_exists === true) validReviews.push(review);
  } catch { /* Invalid approval records do not satisfy the release gate. */ }
}
if (!validReviews.length) errors.push("reviews/approved/에 유효한 수동 승인 기록이 없습니다.");
const characterFiles = generated.filter(path => basename(path) === "character.json");
if (!characterFiles.length) errors.push("godot/assets/generated/에 승인 에셋이 없습니다.");
const approvedDirs = new Set(characterFiles.map(path => dirname(path)));
const allowedGenerated = new Set(["character.json", "animation.json", "walk.png", "walk.res", "preview.tscn"]);
for (const path of generated) {
  const name = basename(path);
  if (name === ".gitkeep") continue;
  if (path.includes("_action_clips/")) {
    continue;
  }
  const base = name.replace(/\.(?:uid|import)$/, "");
  const rel = relative(godotProject, path);
  if (idleMvp && (idleAssetFiles.has(rel) ||
      (/\.(?:uid|import)$/.test(rel) && idleAssetFiles.has(rel.replace(/\.(?:uid|import)$/, ""))))) continue;
  if (!approvedDirs.has(dirname(path)) || !allowedGenerated.has(base)) {
    errors.push(`${relative(root, path)}: 승인된 출력 형식에 없는 파일입니다.`);
  }
}
for (const path of characterFiles) {
  try {
    const manifest = JSON.parse(await readFile(path, "utf8"));
    const characterId = basename(dirname(path));
    if (manifest.version !== 1 || manifest.character_id !== characterId ||
        !/^[a-z0-9][a-z0-9_-]*$/.test(characterId) ||
        typeof manifest.display_name !== "string" || !manifest.display_name) {
      errors.push(`${relative(root, path)}: character.schema.json 필수 값이 올바르지 않습니다.`);
    }
    if (manifest.distribution_allowed !== true) errors.push(`${relative(root, path)}: 배포 권한이 없습니다.`);
    const sheet = join(dirname(path), "walk.png");
    const hash = createHash("sha256").update(await readFile(sheet)).digest("hex");
    if (!validReviews.some(review => review.sheet_hash === hash)) errors.push(`${relative(root, sheet)}: 일치하는 승인 시트 해시가 없습니다.`);
    const animationPath = join(dirname(path), "animation.json");
    const animation = JSON.parse(await readFile(animationPath, "utf8"));
    if (animation.version !== 1 || animation.character_id !== characterId ||
        animation.animation_id !== "walk" || animation.layout !== "direction_rows_frame_columns" ||
        JSON.stringify(animation.directions) !== JSON.stringify(["N", "NE", "E", "SE", "S", "SW", "W", "NW"]) ||
        animation.frames_per_direction !== 4 || animation.frame_size !== 128 ||
        animation.sheet_path !== `res://assets/generated/${characterId}/walk.png` ||
        animation.sheet_sha256 !== hash) {
      errors.push(`${relative(root, animationPath)}: animation.schema.json 또는 시트 해시와 맞지 않습니다.`);
    }
    for (const name of ["walk.res", "preview.tscn"]) {
      if (!await exists(join(dirname(path), name))) errors.push(`${relative(root, dirname(path))}: ${name}이 없습니다.`);
    }
  } catch { errors.push(`${relative(root, path)}: 배포 manifest 또는 시트를 읽지 못했습니다.`); }
}

for (const dir of runtimeDirs) {
  for (const path of idleMvp
    ? [...idleRuntimeFiles].filter(path => path.startsWith(`${dir}/`)).map(path => join(godotProject, path))
    : await filesUnder(join(godotProject, dir))) {
    if (!await exists(path)) continue;
    if (path.includes("/scripts/sprite_studio/")) continue;
    if (!/\.(gd|tscn|tres|json|cfg)$/.test(path)) continue;
    const source = await readFile(path, "utf8");
    // ActionClips checks generated first; candidate roots are useful in local PoC and absent from the release stage.
    const checkedSource = relative(godotProject, path) === "scripts/action_clips.gd"
      ? source.replace('static var roots: Array = ["res://assets/generated/", "res://assets/candidates/"]', "")
      : source;
    const match = checkedSource.match(/res:\/\/(?:assets\/(?:candidates|samples)|addons|tests)\//);
    if (match) errors.push(`${relative(root, path)}: 미승인 또는 개발 전용 경로 ${match[0]} 참조`);
  }
}

if (idleMvp) {
  for (const rel of idleAssetFiles) {
    if (!rel.startsWith("assets/generated/") || rel.includes("_action_clips/")) continue;
    const path = join(godotProject, rel);
    if (!await exists(path)) continue;
    // Walk resources are covered by character manifest and approved walk.png above.
    if (approvedDirs.has(dirname(path)) && (rel.endsWith("/walk.res") || rel.endsWith("/walk.png"))) continue;
    const hash = createHash("sha256").update(await readFile(path)).digest("hex");
    const review = validReviews.find(record => record.version === 1 && record.kind === "idle_asset" &&
      record.sheet_path === `res://${rel}` &&
      record.sheet_hash === hash && record.distribution_allowed === true &&
      typeof record.reference_path === "string" && /^[a-f0-9]{64}$/.test(record.reference_hash ?? ""));
    if (!review) {
      errors.push(`${rel}: 파일 해시와 일치하는 수동 승인 기록이 없습니다.`);
      continue;
    }
    const reference = review.reference_path.startsWith("res://")
      ? join(godotProject, review.reference_path.slice(6)) : resolve(root, review.reference_path);
    try {
      const referenceHash = createHash("sha256").update(await readFile(reference)).digest("hex");
      if (referenceHash !== review.reference_hash) throw Error("reference hash mismatch");
    } catch {
      errors.push(`${rel}: 승인 참고 파일 또는 해시가 올바르지 않습니다.`);
    }
  }
}

if (errors.length) {
  for (const error of errors) console.error(`BLOCKED: ${error}`);
  process.exitCode = 1;
} else if (checkOnly) {
  console.log("Release input check passed: approved files exist and runtime references contain no candidate, sample, addon, or test paths.");
} else {
  const godot = process.env.CHIIKAWA_GODOT_BIN || spawnSync("which", ["godot"], { encoding: "utf8" }).stdout.trim();
  if (!godot) throw Error("Godot 4.7 and matching macOS export templates are required.");
  if (Number(process.versions.node.split(".")[0]) < 24) throw Error("Bundled Bridge requires Node.js 24 or newer.");
  if (await exists(output)) throw Error(`Existing app is protected: ${output}`);

  const temporary = await mkdtemp(join(tmpdir(), "chiikawa-release-"));
  try {
    const stage = join(temporary, "project");
    const game = join(temporary, "Game.app");
    await mkdir(stage, { recursive: true });
    const projectText = await readFile(join(godotProject, "project.godot"), "utf8");
    // The Inspector is editor-only and cannot be a runtime export dependency.
    await writeFile(join(stage, "project.godot"), projectText
      .replace(/\n\[editor_plugins\][\s\S]*?(?=\n\[|$)/, "")
      .replace('run/main_scene="res://scenes/main.tscn"',
        `run/main_scene="res://scenes/${idleMvp ? "idle_village" : "main"}.tscn"`)
      .replace("[rendering]\n", "[rendering]\ntextures/vram_compression/import_etc2_astc=true\n"));
    for (const dir of idleMvp ? [] : runtimeDirs) {
      await cp(join(godotProject, dir), join(stage, dir), {
        recursive: true,
        filter: path => !path.includes("/scripts/sprite_studio/")
      });
    }
    if (idleMvp) {
      for (const rel of [...idleRuntimeFiles, ...idleAssetFiles]) {
        const source = join(godotProject, rel);
        const destination = join(stage, rel);
        await mkdir(dirname(destination), { recursive: true });
        await cp(source, destination);
      }
    }
    const stagedClips = join(stage, "scripts/action_clips.gd");
    if (await exists(stagedClips)) {
      const source = await readFile(stagedClips, "utf8");
      await writeFile(stagedClips, source.replace('static var roots: Array = ["res://assets/generated/", "res://assets/candidates/"]',
        'static var roots: Array = ["res://assets/generated/"]'));
    }
    await mkdir(join(stage, "assets"), { recursive: true });
    if (!idleMvp) await cp(join(godotProject, "assets/generated"), join(stage, "assets/generated"), { recursive: true });
    await writeFile(join(stage, "export_presets.cfg"), `[preset.0]\nname="macOS"\nplatform="macOS"\nrunnable=true\nadvanced_options=false\ncustom_features=""\nexport_filter="all_resources"\ninclude_filter="*.json"\nexclude_filter=""\nexport_path=""\nencryption_include_filters=""\nencryption_exclude_filters=""\nencrypt_pck=false\nencrypt_directory=false\n\n[preset.0.options]\nbinary_format/architecture="universal"\napplication/bundle_identifier="local.chiikawa-agent-office"\ncodesign/codesign=0\nnotarization/notarization=0\n`);

    const exported = spawnSync(godot, ["--headless", "--path", stage, "--export-release", "macOS", game], { encoding: "utf8" });
    if (exported.status !== 0 || !await exists(game)) {
      throw Error(`Godot export failed. Install matching export templates and fix project imports.\n${exported.stdout}${exported.stderr}`);
    }

    const macOS = join(output, "Contents/MacOS");
    const resources = join(output, "Contents/Resources");
    await mkdir(macOS, { recursive: true });
    await mkdir(resources, { recursive: true });
    await cp(game, join(resources, "Game.app"), { recursive: true });
    await cp(process.execPath, join(macOS, "node"));
    await chmod(join(macOS, "node"), 0o755);
    await cp(join(root, "tools/standalone_launcher.mjs"), join(resources, "standalone_launcher.mjs"));
    await mkdir(join(resources, "bridge/node_modules"), { recursive: true });
    for (const file of await readdir(join(root, "bridge"))) {
      if (file.endsWith(".ts") && !file.startsWith("test_")) {
        await cp(join(root, "bridge", file), join(resources, "bridge", file));
      }
    }
    await cp(join(root, "bridge/package.json"), join(resources, "bridge/package.json"));
    await cp(join(root, "bridge/node_modules/ws"), join(resources, "bridge/node_modules/ws"), { recursive: true });
    const launcher = join(macOS, "Chiikawa Agent Office");
    await writeFile(launcher, '#!/bin/sh\nset -eu\napp_dir=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)\nexec "$app_dir/MacOS/node" "$app_dir/Resources/standalone_launcher.mjs" "$@"\n');
    await chmod(launcher, 0o755);
    await writeFile(join(output, "Contents/Info.plist"), `<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict>\n<key>CFBundleIdentifier</key><string>local.chiikawa-agent-office</string>\n<key>CFBundleName</key><string>Chiikawa Agent Office</string>\n<key>CFBundleExecutable</key><string>Chiikawa Agent Office</string>\n<key>CFBundlePackageType</key><string>APPL</string>\n<key>CFBundleVersion</key><string>1</string>\n</dict></plist>\n`);
    const bundledFiles = await filesUnder(output, false);
    const forbidden = bundledFiles.filter(path => /(?:^|\/)(?:candidates|samples|references|reviews|art|tests|addons)(?:\/|$)|\.agent_bridge_token$/.test(path));
    if (forbidden.length) throw Error(`Forbidden files in app: ${forbidden.map(path => relative(output, path)).join(", ")}`);
    console.log(`Built unsigned local app: ${output}`);
  } catch (error) {
    await rm(output, { recursive: true, force: true });
    throw error;
  } finally {
    await rm(temporary, { recursive: true, force: true });
  }
}
