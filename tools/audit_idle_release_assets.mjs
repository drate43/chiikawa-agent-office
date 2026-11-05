import { createHash } from "node:crypto";
import { access, readFile, writeFile } from "node:fs/promises";
import { dirname, join, relative, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const godot = join(root, "godot");
const sources = [
  "godot/scenes/idle_village.tscn",
  "godot/scripts/idle_game/idle_village.gd",
  "godot/data/idle_game/village.json",
];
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

for (const source of sources) {
  const content = await readFile(join(root, source), "utf8");
  for (const match of content.matchAll(/res:\/\/assets\/[a-zA-Z0-9_./-]+/g)) add(match[0], source);
}

// IdleResident loads every clip in each resident's index, including its image sheet.
const village = JSON.parse(await readFile(join(root, "godot/data/idle_game/village.json"), "utf8"));
for (const resident of village.residents) {
  const generatedIndex = `res://assets/generated/${resident.id}_action_clips/index.json`;
  const index = await exists(join(godot, generatedIndex.slice(6))) ? generatedIndex : `res://assets/candidates/${resident.id}_action_clips/index.json`;
  const indexFile = join(godot, index.slice(6));
  if (!await exists(indexFile)) throw Error(`Missing action index: ${index}`);
  const clips = JSON.parse(await readFile(indexFile, "utf8")).clips;
  for (const clip of clips) {
    const manifestFile = join(dirname(indexFile), clip);
    const manifest = JSON.parse(await readFile(manifestFile, "utf8"));
    const sheet = String(manifest.sheet_path);
    const sheetPath = sheet.startsWith("res://") ? sheet : `res://${relative(godot, join(dirname(manifestFile), sheet))}`;
    add(sheetPath, `godot/${relative(godot, manifestFile)}`);
    declaredHashes.set(sheetPath, manifest.sheet_sha256);
  }
}

const rows = [];
for (const [asset, usedBy] of [...references].sort(([a], [b]) => a.localeCompare(b))) {
  const file = join(godot, asset.slice(6));
  const present = await exists(file);
  const sha256 = present ? createHash("sha256").update(await readFile(file)).digest("hex") : "MISSING";
  const folder = dirname(file);
  const evidence = ["REPORT.md", "SOURCE.md", "README.md"].map(name => join(folder, name));
  const sourceFile = (await Promise.all(evidence.map(exists))).findIndex(Boolean);
  const clipManifest = [...usedBy].find(path => path.endsWith("/action.json"));
  const record = sourceFile >= 0 ? relative(root, evidence[sourceFile]) : clipManifest ?? "없음";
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
  `참조 파일 ${rows.length}개, 후보·누락 ${blocked.length}개(실제 파일 누락 ${missing.length}개), 폴더 출처 기록 없음 ${withoutRecord.length}개. **릴리스 미통과**. 기존 배포 게이트는 \`node tools/build_standalone_app.mjs --check\`입니다. 이 목록은 시각 검수나 승인 기록을 대체하지 않습니다.`,
  "",
  "| 런타임 파일 | SHA-256 | 후보 기록 | 상태 |",
  "| --- | --- | --- | --- |",
  ...rows.map(row => `| \`${row.asset}\` | \`${row.sha256}\` | ${row.record === "없음" ? "없음" : `[기록](../../../${row.record})`} | ${row.status} |`),
  "",
  "행동 클립은 `action_clips.gd`가 캐릭터별 index의 모든 manifest를 로드하므로 각 시트를 포함했습니다. 개별 manifest의 배포 권한은 별도 승인 대상입니다. 현재 배포 빌드는 행동 클립용 승인 경로가 없어 generated 클립도 차단합니다.",
  "",
];
const output = join(root, "docs/evidence/idle_game_20261105/asset_release_audit.md");
await writeFile(output, lines.join("\n"));
console.log(`Idle asset audit: ${rows.length} runtime files, ${blocked.length} candidate or missing; ${relative(root, output)}`);
