import { createHash } from "node:crypto";
import { readFile } from "node:fs/promises";
import { basename, dirname, isAbsolute, join, relative } from "node:path";

const hash = bytes => createHash("sha256").update(bytes).digest("hex");
const directions = new Set(["N", "NE", "E", "SE", "S", "SW", "W", "NW"]);
const idPattern = /^[a-z0-9][a-z0-9_-]*$/;
const actionIdPattern = /^[a-z0-9][a-z0-9_]*$/;

export async function validateActionClips(root, files, reviewFiles) {
  const errors = [];
  const allowed = new Set();
  const records = [];
  for (const file of reviewFiles.filter(file => file.endsWith(".json"))) {
    try { records.push(JSON.parse(await readFile(file, "utf8"))); } catch { /* Invalid records cannot approve a clip. */ }
  }

  const folders = [...new Set(files.filter(file => file.includes("_action_clips/")).map(file => file.slice(0, file.indexOf("_action_clips/") + "_action_clips".length)))];
  for (const folder of folders) {
    const characterId = basename(folder).replace(/_action_clips$/, "");
    const indexFile = join(folder, "index.json");
    allowed.add(indexFile);
    let index;
    try { index = JSON.parse(await readFile(indexFile, "utf8")); }
    catch { errors.push(`${relative(root, indexFile)}: 행동 클립 index.json을 읽지 못했습니다.`); continue; }
    if (!idPattern.test(characterId) || index.version !== 1 || index.character_id !== characterId ||
        !Array.isArray(index.clips) || index.clips.length === 0 || new Set(index.clips).size !== index.clips.length) {
      errors.push(`${relative(root, indexFile)}: 행동 클립 인덱스 계약이 올바르지 않습니다.`);
      continue;
    }
    for (const entry of index.clips) {
      if (typeof entry !== "string" || !/^[a-z0-9][a-z0-9_-]*\/action\.json$/.test(entry)) {
        errors.push(`${relative(root, indexFile)}: 행동 클립 경로가 올바르지 않습니다: ${entry}`);
        continue;
      }
      const manifestFile = join(folder, entry);
      allowed.add(manifestFile);
      let manifest;
      try { manifest = JSON.parse(await readFile(manifestFile, "utf8")); }
      catch { errors.push(`${relative(root, manifestFile)}: 행동 클립 manifest를 읽지 못했습니다.`); continue; }
      const clipId = basename(dirname(manifestFile));
      const mirrors = manifest.mirrored_from ?? {};
      const mirrorValid = mirrors !== null && typeof mirrors === "object" && !Array.isArray(mirrors) &&
        Object.entries(mirrors).every(([target, source]) => manifest.directions?.includes(target) &&
          manifest.directions?.includes(source) && !Object.hasOwn(mirrors, source));
      const drawn = Array.isArray(manifest.directions) && mirrorValid
        ? manifest.directions.filter(direction => !Object.hasOwn(mirrors, direction)) : [];
      if (manifest.version !== 1 || manifest.character_id !== characterId ||
          !idPattern.test(clipId) || typeof manifest.action_id !== "string" || !actionIdPattern.test(manifest.action_id) ||
          typeof manifest.behavior !== "string" || !actionIdPattern.test(manifest.behavior) ||
          !Array.isArray(manifest.directions) || !manifest.directions.length ||
          new Set(manifest.directions).size !== manifest.directions.length || !manifest.directions.every(direction => directions.has(direction)) ||
          !mirrorValid || !drawn.length || !Number.isInteger(manifest.frames_per_direction) || manifest.frames_per_direction < 1 || manifest.frames_per_direction > 16 ||
          !(manifest.fps > 0) || manifest.frame_size !== 128 || JSON.stringify(manifest.foot_pivot) !== "[64,114]" ||
          !["loop", "once", "hold_last"].includes(manifest.loop_policy) ||
          !["verified", "inspired", "invented"].includes(manifest.canon_status) ||
          manifest.sheet_path !== "sheet.png" || !/^[a-f0-9]{64}$/.test(manifest.sheet_sha256 ?? "") ||
          manifest.distribution_allowed !== true) {
        errors.push(`${relative(root, manifestFile)}: 행동 클립 계약 또는 배포 권한이 올바르지 않습니다.`);
        continue;
      }
      const sheet = join(dirname(manifestFile), "sheet.png");
      allowed.add(sheet);
      let sheetHash;
      let image;
      try { image = await readFile(sheet); sheetHash = hash(image); }
      catch { errors.push(`${relative(root, sheet)}: 행동 클립 시트가 없습니다.`); continue; }
      if (sheetHash !== manifest.sheet_sha256) errors.push(`${relative(root, sheet)}: 행동 클립 시트 해시가 manifest와 다릅니다.`);
      if (image.length < 24 || image.subarray(0, 8).toString("hex") !== "89504e470d0a1a0a" ||
          image.readUInt32BE(16) !== manifest.frames_per_direction * 128 || image.readUInt32BE(20) !== drawn.length * 128) {
        errors.push(`${relative(root, sheet)}: 행동 클립 시트의 PNG 크기가 manifest와 다릅니다.`);
      }
      const expectedPath = `res://assets/generated/${characterId}_action_clips/${clipId}/sheet.png`;
      const approval = records.find(record => record.version === 1 && record.kind === "action_clip" && record.character_id === characterId &&
        record.action_id === manifest.action_id && record.sheet_path === expectedPath && record.sheet_hash === sheetHash &&
        record.manual_approved === true && record.stale === false && record.official_reference_exists === true &&
        typeof record.reference_path === "string" && record.reference_path.length > 0 &&
        /^[a-f0-9]{64}$/.test(record.reference_hash ?? ""));
      if (!approval) {
        errors.push(`${relative(root, sheet)}: 일치하는 행동 클립 승인 기록이 없습니다.`);
      } else {
        const reference = approval.reference_path.startsWith("res://")
          ? join(root, "godot", approval.reference_path.slice(6))
          : isAbsolute(approval.reference_path) ? approval.reference_path : join(root, approval.reference_path);
        try {
          if (hash(await readFile(reference)) !== approval.reference_hash) throw Error("reference hash mismatch");
        } catch { errors.push(`${relative(root, sheet)}: 행동 클립 Reference 파일 또는 해시가 올바르지 않습니다.`); }
      }
    }
  }
  for (const file of files.filter(file => file.includes("_action_clips/"))) {
    if (!allowed.has(file) && !/\.(?:uid|import)$/.test(file)) {
      errors.push(`${relative(root, file)}: 행동 클립 인덱스에 없는 파일입니다.`);
    }
  }
  return errors;
}
