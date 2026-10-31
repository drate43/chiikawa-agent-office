import assert from "node:assert/strict";
import { spawn, spawnSync } from "node:child_process";
import { createHash } from "node:crypto";
import { mkdtemp, readFile, writeFile, chmod, mkdir, cp, rm } from "node:fs/promises";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));

test("release build refuses unapproved project inputs", async () => {
  const result = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
    cwd: root, encoding: "utf8"
  });
  assert.equal(result.status, 1);
  assert.match(result.stderr, /godot\/assets\/generated\/에 승인 에셋이 없습니다/);
  assert.match(result.stderr, /res:\/\/assets\/candidates\//);
});

test("release packager copies only allowlisted project and Bridge files", async () => {
  const temporary = await mkdtemp(join(tmpdir(), "chiikawa-release-fixture-"));
  try {
    const dirs = ["tools", "godot/scripts", "godot/scenes", "godot/world", "godot/data",
      "godot/assets/generated/chiikawa", "godot/assets/candidates/secret", "reviews/approved",
      "bridge/node_modules/ws"];
    for (const dir of dirs) await mkdir(join(temporary, dir), { recursive: true });
    await cp(join(root, "tools/build_standalone_app.mjs"), join(temporary, "tools/build_standalone_app.mjs"));
    await cp(join(root, "tools/standalone_launcher.mjs"), join(temporary, "tools/standalone_launcher.mjs"));
    await writeFile(join(temporary, "godot/project.godot"), '[application]\nconfig/name="Fixture"\n');
    await writeFile(join(temporary, "godot/scripts/main.gd"), "extends Node\n");
    await writeFile(join(temporary, "godot/scenes/main.tscn"), '[gd_scene format=3]\n');
    await writeFile(join(temporary, "godot/world/layout.tres"), '[gd_resource type="Resource" format=3]\n');
    await writeFile(join(temporary, "godot/data/actions.json"), "{}\n");
    const sheet = "approved-by-fixture";
    const sheetHash = createHash("sha256").update(sheet).digest("hex");
    const generatedDir = join(temporary, "godot/assets/generated/chiikawa");
    await writeFile(join(generatedDir, "character.json"), JSON.stringify({
      version: 1, character_id: "chiikawa", display_name: "Fixture", distribution_allowed: true
    }));
    await writeFile(join(generatedDir, "animation.json"), JSON.stringify({
      version: 1, character_id: "chiikawa", animation_id: "walk",
      layout: "direction_rows_frame_columns", directions: ["N", "NE", "E", "SE", "S", "SW", "W", "NW"],
      frames_per_direction: 4, frame_size: 128,
      sheet_path: "res://assets/generated/chiikawa/walk.png", sheet_sha256: sheetHash
    }));
    await writeFile(join(generatedDir, "walk.res"), "fixture");
    await writeFile(join(generatedDir, "preview.tscn"), "fixture");
    await writeFile(join(temporary, "godot/assets/generated/chiikawa/walk.png"), sheet);
    await writeFile(join(temporary, "godot/assets/candidates/secret/source.png"), "unapproved");
    const reviewPath = join(temporary, "reviews/approved/chiikawa.json");
    const review = {
      manual_approved: true, stale: false, official_reference_exists: true,
      sheet_hash: sheetHash
    };
    await writeFile(reviewPath, JSON.stringify({ ...review, sheet_hash: "wrong" }));
    const mismatched = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(mismatched.status, 1);
    assert.match(mismatched.stderr, /일치하는 승인 시트 해시가 없습니다/);
    await writeFile(reviewPath, JSON.stringify(review));
    const clipDir = join(temporary, "godot/assets/generated/chiikawa_action_clips");
    await mkdir(clipDir, { recursive: true });
    await writeFile(join(clipDir, "index.json"), '{"version":1,"clips":[]}');
    const unapprovedClip = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(unapprovedClip.status, 1);
    assert.match(unapprovedClip.stderr, /행동 클립의 승인·배포 권한 검증 경로가 아직 없어/);
    await rm(clipDir, { recursive: true, force: true });
    await writeFile(join(temporary, "bridge/server.ts"), "console.log('fixture')\n");
    await writeFile(join(temporary, "bridge/package.json"), '{"type":"module"}\n');
    await writeFile(join(temporary, "bridge/node_modules/ws/package.json"), '{"name":"ws"}\n');
    const fakeGodot = join(temporary, "godot-export");
    await writeFile(fakeGodot, `#!/usr/bin/env node\nconst fs=require('node:fs');const path=require('node:path');const stage=process.argv[process.argv.indexOf('--path')+1];if(fs.existsSync(path.join(stage,'assets/candidates'))||!fs.existsSync(path.join(stage,'assets/generated/chiikawa/walk.png')))process.exit(2);const out=process.argv.at(-1);fs.mkdirSync(path.join(out,'Contents/MacOS'),{recursive:true});fs.writeFileSync(path.join(out,'Contents/MacOS/Game'),'#!/bin/sh\\nexit 0\\n');\n`);
    await chmod(fakeGodot, 0o755);
    const result = spawnSync(process.execPath, ["tools/build_standalone_app.mjs"], {
      cwd: temporary, env: { ...process.env, CHIIKAWA_GODOT_BIN: fakeGodot }, encoding: "utf8"
    });
    assert.equal(result.status, 0, result.stdout + result.stderr);
    const app = join(temporary, "dist/Chiikawa Agent Office.app");
    assert.equal(await readFile(join(app, "Contents/Resources/bridge/server.ts"), "utf8"), "console.log('fixture')\n");
    assert.equal(await readFile(join(app, "Contents/Resources/Game.app/Contents/MacOS/Game"), "utf8"), "#!/bin/sh\nexit 0\n");
    await assert.rejects(readFile(join(app, "Contents/Resources/Game.app/Contents/Resources/secret/source.png")), { code: "ENOENT" });
    await assert.rejects(readFile(join(app, "Contents/Resources/bridge/.agent_bridge_token")), { code: "ENOENT" });
  } finally {
    await rm(temporary, { recursive: true, force: true });
  }
});

test("standalone launcher starts and stops its Bridge with an external token", { timeout: 20000 }, async () => {
  const temporary = await mkdtemp(join(tmpdir(), "chiikawa-standalone-test-"));
  const resources = join(temporary, "Contents/Resources");
  const gameDir = join(resources, "Game.app/Contents/MacOS");
  const bridgeDir = join(resources, "bridge");
  const marker = join(temporary, "game-started");
  const stopped = join(temporary, "bridge-stopped");
  const tokenPath = join(temporary, "user-data", "bridge.token");
  const probe = createServer();
  await new Promise(resolve => probe.listen(0, "127.0.0.1", resolve));
  const port = probe.address().port;
  await new Promise(resolve => probe.close(resolve));
  try {
    await mkdir(gameDir, { recursive: true });
    await mkdir(bridgeDir, { recursive: true });
    await cp(join(root, "tools/standalone_launcher.mjs"), join(resources, "standalone_launcher.mjs"));
    await writeFile(join(bridgeDir, "server.ts"), `import {createServer} from 'node:http';import {writeFileSync} from 'node:fs';writeFileSync(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH,'test-token\\n');const server=createServer((req,res)=>{if(req.headers.authorization==='Bearer test-token'){res.writeHead(200,{'content-type':'application/json'}).end(JSON.stringify({sessions:[],orcaRuns:[]}));}else{res.writeHead(403).end();}});server.listen(Number(process.env.CHIIKAWA_BRIDGE_PORT),'127.0.0.1');process.on('SIGTERM',()=>server.close(()=>{writeFileSync(${JSON.stringify(stopped)},'yes');process.exit(0)}));`);
    const game = join(gameDir, "Game");
    await writeFile(game, `#!/bin/sh\nprintf '%s' "$CHIIKAWA_BRIDGE_TOKEN_PATH" > ${JSON.stringify(marker)}\nexit 0\n`);
    await chmod(game, 0o755);
    const launcher = spawn(process.execPath, [join(resources, "standalone_launcher.mjs")], {
      cwd: temporary, env: { ...process.env, CHIIKAWA_BRIDGE_PORT: String(port),
        CHIIKAWA_BRIDGE_TOKEN_PATH: tokenPath }, stdio: ["ignore", "pipe", "pipe"]
    });
    let output = "";
    launcher.stdout.on("data", data => { output += data; });
    launcher.stderr.on("data", data => { output += data; });
    let timer;
    const code = await Promise.race([
      new Promise((resolve, reject) => { launcher.once("error", reject); launcher.once("exit", resolve); }),
      new Promise((_, reject) => { timer = setTimeout(() => { launcher.kill("SIGTERM"); reject(Error("launcher timed out")); }, 15000); })
    ]).finally(() => clearTimeout(timer));
    assert.equal(code, 0, output);
    assert.match(output, /Owned Bridge is ready/);
    assert.equal(await readFile(marker, "utf8"), tokenPath);
    assert.equal(await readFile(stopped, "utf8"), "yes");
    assert.equal(await readFile(tokenPath, "utf8"), "test-token\n");
  } finally {
    await rm(temporary, { recursive: true, force: true });
  }
});
