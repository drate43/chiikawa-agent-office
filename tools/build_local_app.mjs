import { spawnSync } from "node:child_process";
import { access, chmod, cp, mkdir, readdir, realpath, rm, utimes, writeFile } from "node:fs/promises";
import { dirname, join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const app = resolve(root, "dist/Chiikawa Agent Office Dev.app");
const contents = resolve(app, "Contents");
const macOS = resolve(contents, "MacOS");
const resources = resolve(contents, "Resources");
const executable = resolve(macOS, "Chiikawa Agent Office Dev");
const node = process.execPath;
const godot = process.env.CHIIKAWA_GODOT_BIN ?? spawnSync("which", ["godot"], { encoding: "utf8" }).stdout.trim();

if (!godot) throw Error("Godot must be installed and available on PATH (or set CHIIKAWA_GODOT_BIN).");

async function exists(path) {
  try { await access(path); return true; } catch { return false; }
}

await rm(app, { recursive: true, force: true });
await mkdir(macOS, { recursive: true });
await mkdir(resources, { recursive: true });

// Bundle Node and Godot binaries so the .app runs on another Mac without installing Node or Godot.
await cp(node, resolve(macOS, "node"));
await chmod(resolve(macOS, "node"), 0o755);
const realGodot = await realpath(godot);
const godotAppDir = resolve(dirname(realGodot), "../..");
if (godotAppDir.endsWith(".app") && await exists(resolve(godotAppDir, "Contents/Info.plist"))) {
  await cp(godotAppDir, resolve(resources, "Godot.app"), { recursive: true });
} else {
  await mkdir(resolve(resources, "Godot.app/Contents/MacOS"), { recursive: true });
  await cp(realGodot, resolve(resources, "Godot.app/Contents/MacOS/Godot"));
  await chmod(resolve(resources, "Godot.app/Contents/MacOS/Godot"), 0o755);
}

// Bundle runtime project files (excluding private tokens, raw sources, tests, and editor plugins).
const bundledGodot = resolve(resources, "godot");
await mkdir(bundledGodot, { recursive: true });
await cp(resolve(root, "godot/project.godot"), resolve(bundledGodot, "project.godot"));
if (await exists(resolve(root, "godot/icon.svg"))) {
  await cp(resolve(root, "godot/icon.svg"), resolve(bundledGodot, "icon.svg"));
  if (await exists(resolve(root, "godot/icon.svg.import"))) {
    await cp(resolve(root, "godot/icon.svg.import"), resolve(bundledGodot, "icon.svg.import"));
  }
}
for (const dir of ["scripts", "scenes", "world", "data", "assets", ".godot"]) {
  const src = resolve(root, "godot", dir);
  if (!await exists(src)) continue;
  await cp(src, resolve(bundledGodot, dir), {
    recursive: true,
    filter: path => !path.endsWith("/.agent_bridge_token") && !path.includes("/raw/") && !path.includes("/.godot/editor")
  });
}

// Bundle Bridge and log forwarders.
await mkdir(resolve(resources, "bridge/node_modules"), { recursive: true });
for (const file of await readdir(resolve(root, "bridge"))) {
  if ((file.endsWith(".ts") && !file.startsWith("test_")) || file === "package.json") {
    await cp(resolve(root, "bridge", file), resolve(resources, "bridge", file));
  }
}
await cp(resolve(root, "bridge/node_modules/ws"), resolve(resources, "bridge/node_modules/ws"), { recursive: true });

await mkdir(resolve(resources, "tools"), { recursive: true });
for (const file of ["launch_local.mjs", "forward_codex_logs.ts", "forward_claude_logs.ts"]) {
  await cp(resolve(root, "tools", file), resolve(resources, "tools", file));
}

await writeFile(resolve(contents, "Info.plist"), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.chiikawa-agent-office.dev</string>
  <key>CFBundleName</key><string>Chiikawa Dev</string>
  <key>CFBundleDisplayName</key><string>Chiikawa Agent Office Dev</string>
  <key>CFBundleExecutable</key><string>Chiikawa Agent Office Dev</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>NSHighResolutionCapable</key><true/>
</dict></plist>
`);

await writeFile(executable, `#!/bin/sh
set -eu
app_contents=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd -P)
repo_dir=$(CDPATH= cd -- "$app_contents/../.." 2>/dev/null && pwd -P || true)
if [ -n "$repo_dir" ] && [ -f "$repo_dir/tools/launch_local.mjs" ] && [ -f "$repo_dir/godot/project.godot" ]; then
  project_dir="$repo_dir"
else
  project_dir="$app_contents/Resources"
  support_dir="$HOME/Library/Application Support/Chiikawa Agent Office Dev"
  mkdir -p "$support_dir"
  export CHIIKAWA_BRIDGE_TOKEN_PATH="\${CHIIKAWA_BRIDGE_TOKEN_PATH:-$support_dir/bridge.token}"
  export CHIIKAWA_ORCA_HISTORY_PATH="\${CHIIKAWA_ORCA_HISTORY_PATH:-$support_dir/orca_history.json}"
fi
if [ -z "\${CHIIKAWA_NODE_BIN:-}" ]; then
  if [ -x "$app_contents/MacOS/node" ]; then CHIIKAWA_NODE_BIN="$app_contents/MacOS/node"; else CHIIKAWA_NODE_BIN="node"; fi
fi
if [ -z "\${CHIIKAWA_GODOT_BIN:-}" ]; then
  if [ -x "$app_contents/Resources/Godot.app/Contents/MacOS/Godot" ]; then CHIIKAWA_GODOT_BIN="$app_contents/Resources/Godot.app/Contents/MacOS/Godot"; else CHIIKAWA_GODOT_BIN="godot"; fi
fi
export CHIIKAWA_NODE_BIN CHIIKAWA_GODOT_BIN
exec "$CHIIKAWA_NODE_BIN" "$project_dir/tools/launch_local.mjs" "$@"
`);
await chmod(executable, 0o755);
const now = new Date();
await utimes(app, now, now);
console.log(`Built self-contained local app: ${app}`);
