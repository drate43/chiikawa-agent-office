import { readFile } from "node:fs/promises";
import { join } from "node:path";

const runtimeReference = /res:\/\/((?:scripts\/[\w./-]+\.gd|(?:scenes|world)\/[\w./-]+\.(?:tscn|tres)|data\/[\w./-]+\.json))(?=["'#])/g;
const assetReference = /res:\/\/(assets\/[\w.%/-]+)(?=["'#])/g;

export async function collectIdleRuntimeDependencies(project) {
  const pending = new Set(["scenes/idle_village.tscn", "data/idle_game/village.json"]);
  const files = new Map();
  const missing = [];
  const assets = new Map();
  for (const path of pending) {
    let source;
    try {
      source = await readFile(join(project, path), "utf8");
    } catch {
      missing.push(path);
      continue;
    }
    files.set(path, source);
    for (const [, dependency] of source.matchAll(runtimeReference)) pending.add(dependency);
    for (const [, asset] of source.matchAll(assetReference)) {
      if (asset.endsWith("/")) continue;
      if (!assets.has(asset)) assets.set(asset, new Set());
      assets.get(asset).add(path);
    }
  }
  return { files, missing, assets };
}
