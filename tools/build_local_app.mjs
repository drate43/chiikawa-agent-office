import { spawnSync } from "node:child_process";
import { chmod, mkdir, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const app = resolve(root, "dist/Chiikawa Agent Office Dev.app");
const macOS = resolve(app, "Contents/MacOS");
const executable = resolve(macOS, "Chiikawa Agent Office Dev");
const node = process.execPath;
const godot = process.env.CHIIKAWA_GODOT_BIN ?? spawnSync("which", ["godot"], { encoding: "utf8" }).stdout.trim();

if (!godot) throw Error("Godot must be installed and available on PATH (or set CHIIKAWA_GODOT_BIN).");

const shellQuote = value => `'${value.replaceAll("'", "'\\''")}'`;

await mkdir(macOS, { recursive: true });
await writeFile(resolve(app, "Contents/Info.plist"), `<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
  <key>CFBundleIdentifier</key><string>local.chiikawa-agent-office.dev</string>
  <key>CFBundleName</key><string>Chiikawa Dev</string>
  <key>CFBundleDisplayName</key><string>Chiikawa Agent Office Dev</string>
  <key>CFBundleExecutable</key><string>Chiikawa Agent Office Dev</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleVersion</key><string>1</string>
</dict></plist>
`);
await writeFile(executable, `#!/bin/sh
set -eu
project_dir=$(CDPATH= cd -- "$(dirname -- "$0")/../../../.." && pwd -P)
if [ -z "\${CHIIKAWA_NODE_BIN:-}" ]; then CHIIKAWA_NODE_BIN=${shellQuote(node)}; fi
if [ -z "\${CHIIKAWA_GODOT_BIN:-}" ]; then CHIIKAWA_GODOT_BIN=${shellQuote(godot)}; fi
export CHIIKAWA_NODE_BIN CHIIKAWA_GODOT_BIN
exec "$CHIIKAWA_NODE_BIN" "$project_dir/tools/launch_local.mjs" "$@"
`);
await chmod(executable, 0o755);
console.log(`Built local project launcher: ${app}`);
