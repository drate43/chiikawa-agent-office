import { createHash } from "node:crypto";
import { access, readFile, readdir, stat, writeFile } from "node:fs/promises";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

import { collectIdleRuntimeDependencies } from "./asset_pipeline/idle_runtime_dependencies.mjs";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const godot = join(root, "godot");
const references = new Map();
const declaredHashes = new Map();

function add(path, source) {
  if (!path.startsWith("res://assets/")) return;
  if (!references.has(path)) references.set(path, new Set());
  references.get(path).add(source);
}

async function exists(path) {
  try { await access(path); return true; } catch { return false; }
}

const dependencies = await collectIdleRuntimeDependencies(godot);
if (dependencies.missing.length) {
  throw Error(`Missing runtime dependencies: ${dependencies.missing.join(", ")}`);
}
for (const [asset, sources] of dependencies.assets) {
  for (const source of sources) add(`res://${asset}`, `godot/${source}`);
  // Track both the Godot crop and its underlying texture, as the local bundle does.
  if (asset.endsWith(".tres") && await exists(join(godot, asset))) {
    const atlas = await readFile(join(godot, asset), "utf8");
    for (const [, texture] of atlas.matchAll(/path="(res:\/\/assets\/[^"]+)"/g)) add(texture, `godot/${asset}`);
  }
}

// Copying an unchanged generated preview into candidates preserves this link.
const previewRecords = new Map();
for (const report of ["docs/VILLAGE_CANON_RESEARCH.md", "docs/VILLAGE_CANON_STYLE_PASS.md",
  "docs/evidence/ramen_counter_room_20261128/REPORT.md"]) {
  const text = await readFile(join(root, report), "utf8");
  for (const [hash] of text.matchAll(/\b[a-f0-9]{64}\b/g)) previewRecords.set(hash, report);
}
const previews = join(root, "art/previews");
for (const entry of (await readdir(previews, { withFileTypes: true })).sort((a, b) => a.name.localeCompare(b.name))) {
  if (!entry.isDirectory()) continue;
  const report = join(previews, entry.name, "REPORT.md");
  if (!await exists(report)) continue;
  const source = await readFile(report, "utf8");
  for (const [hash] of source.matchAll(/\b[a-f0-9]{64}\b/g)) {
    if (!previewRecords.has(hash)) previewRecords.set(hash, relative(root, report));
  }
}

// IdleResident loads only the clip IDs selected by the scene content.
const village = JSON.parse(await readFile(join(root, "godot/data/idle_game/village.json"), "utf8"));
const additions = JSON.parse(await readFile(join(root, "godot/data/idle_game/roster_additions.json"), "utf8"));
const baseResidentIds = new Set(village.residents.map(resident => resident.id));
for (const resident of [...village.residents, ...additions.residents]) {
  const clipIds = [...village.action_clip_ids, ...(resident.action_clip_ids ?? [])];
  const generatedIndex = `res://assets/generated/${resident.id}_action_clips/index.json`;
  const index = resident.action_index ?? (await exists(join(godot, generatedIndex.slice(6))) ? generatedIndex : `res://assets/candidates/${resident.id}_action_clips/index.json`);
  const indexFile = join(godot, index.slice(6));
  if (!await exists(indexFile)) throw Error(`Missing action index: ${index}`);
  const clips = JSON.parse(await readFile(indexFile, "utf8")).clips;
  const selected = new Set();
  for (const clip of clips) {
    if (!clipIds.includes(clip.split("/")[0])) continue;
    selected.add(clip.split("/")[0]);
    const manifestFile = join(dirname(indexFile), clip);
    const manifest = JSON.parse(await readFile(manifestFile, "utf8"));
    const sheet = String(manifest.sheet_path);
    const sheetPath = sheet.startsWith("res://") ? sheet : `res://${relative(godot, join(dirname(manifestFile), sheet))}`;
    add(sheetPath, `godot/${relative(godot, manifestFile)}`);
    declaredHashes.set(sheetPath, manifest.sheet_sha256);
  }
  // Shared base actions may use another pose on optional V1 cast; their own
  // declared additions must exist in that character's candidate index.
  const requiredClips = baseResidentIds.has(resident.id) ? clipIds : resident.action_clip_ids ?? [];
  const missingClips = requiredClips.filter(id => !selected.has(id));
  if (missingClips.length) throw Error(`${resident.id}: missing selected action clips: ${missingClips.join(", ")}`);
}

const rows = [];
const dynamicReferences = [];
for (const [asset, usedBy] of [...references].sort(([a], [b]) => a.localeCompare(b))) {
  const file = join(godot, asset.slice(6));
  const metadata = await stat(file).catch(error => {
    if (error.code === "ENOENT") return null;
    throw error;
  });
  if (asset.includes("%") || metadata?.isDirectory()) {
    dynamicReferences.push(asset);
    continue;
  }
  const present = metadata?.isFile() === true;
  const sha256 = present ? createHash("sha256").update(await readFile(file)).digest("hex") : "MISSING";
  const folder = dirname(file);
  const evidence = [folder, dirname(folder)].flatMap(dir =>
    ["REPORT.md", "SOURCE.md", "SOURCE.json", "README.md"].map(name => join(dir, name)));
  const sourceFile = (await Promise.all(evidence.map(exists))).findIndex(Boolean);
  const clipManifest = [...usedBy].find(path => path.endsWith("/action.json"));
  if (sourceFile >= 0 && evidence[sourceFile].endsWith("SOURCE.json")) {
    const source = JSON.parse(await readFile(evidence[sourceFile], "utf8"));
    const sprite = source.sprites?.find(entry => entry.path === asset);
    if (sprite?.sha256) declaredHashes.set(asset, sprite.sha256);
  }
  const record = sourceFile >= 0 ? relative(root, evidence[sourceFile]) : previewRecords.get(sha256) ?? clipManifest ?? "없음";
  const status = !present ? "파일 누락" : declaredHashes.has(asset) && declaredHashes.get(asset) !== sha256 ? "manifest 해시 불일치" : asset.startsWith("res://assets/generated/") ? "승인 기록 별도 확인 필요" : "로컬 후보·배포 불가";
  rows.push({ asset, sha256, record, status, usedBy: [...usedBy].sort() });
}

const blocked = rows.filter(row => row.status !== "승인 기록 별도 확인 필요");
const missing = rows.filter(row => row.sha256 === "MISSING");
const withoutRecord = rows.filter(row => row.record === "없음");
const lines = [
  "# 새 방치형 마을 에셋 릴리스 사전 감사",
  "",
  "`node tools/audit_idle_release_assets.mjs`로 재생성합니다. 파일 해시는 현재 런타임 입력의 SHA-256입니다. 후보 폴더의 기록은 출처 추적용이며 공식성·배포 승인이 아닙니다.",
  "",
  `참조 파일 ${rows.length}개, 후보·누락 ${blocked.length}개(실제 파일 누락 ${missing.length}개), 폴더 출처 기록 없음 ${withoutRecord.length}개. **릴리스 미통과**. 기존 배포 게이트는 \`node tools/build_standalone_app.mjs --idle-mvp --check\`입니다. 이 목록은 시각 검수나 승인 기록을 대체하지 않습니다.`,
  "",
  "| 런타임 파일 | SHA-256 | 후보 기록 | 상태 |",
  "| --- | --- | --- | --- |",
  ...rows.map(row => `| \`${row.asset}\` | \`${row.sha256}\` | ${row.record === "없음" ? "없음" : `[기록](../../../${row.record})`} | ${row.status} |`),
  "",
  `경로나 프레임 이름을 실행 중 조합하는 참조 ${dynamicReferences.length}개는 파일 집계에서 제외합니다.`,
  "",
  ...dynamicReferences.map(asset => `- \`${asset}\``),
  "",
  "마을 행동은 `village.json`과 `roster_additions.json`에서 선택합니다. 장소 확대용 그림은 `room_poses.json`으로 추적합니다. 이 목록의 파일도 아직 후보이며 개별 승인·권한 검수가 필요합니다. 행동 클립의 기술적 릴리스 게이트는 준비됐지만 실제 승인된 클립은 없습니다.",
  "",
];
const output = join(root, "docs/evidence/idle_game_20261105/asset_release_audit.md");
await writeFile(output, lines.join("\n"));
console.log(`Idle asset audit: ${rows.length} runtime files, ${blocked.length} candidate or missing; ${relative(root, output)}`);
