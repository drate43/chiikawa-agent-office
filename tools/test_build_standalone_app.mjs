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
      "bridge/node_modules/ws", "references"];
    for (const dir of dirs) await mkdir(join(temporary, dir), { recursive: true });
    await cp(join(root, "tools/build_standalone_app.mjs"), join(temporary, "tools/build_standalone_app.mjs"));
    await mkdir(join(temporary, "tools/asset_pipeline"), { recursive: true });
    await cp(join(root, "tools/asset_pipeline/action_release_gate.mjs"), join(temporary, "tools/asset_pipeline/action_release_gate.mjs"));
    await cp(join(root, "tools/asset_pipeline/idle_runtime_dependencies.mjs"), join(temporary, "tools/asset_pipeline/idle_runtime_dependencies.mjs"));
    await cp(join(root, "tools/standalone_launcher.mjs"), join(temporary, "tools/standalone_launcher.mjs"));
    await writeFile(join(temporary, "godot/project.godot"), '[application]\nconfig/name="Fixture"\n');
    await writeFile(join(temporary, "godot/scripts/main.gd"), "extends Node\n");
    await writeFile(join(temporary, "godot/scripts/action_clips.gd"), 'static var roots: Array = ["res://assets/generated/", "res://assets/candidates/"]\n');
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
    await writeFile(join(temporary, "references/walk.png"), sheet);
    const review = {
      version: 1, reviews: {}, sheet_path: "res://assets/generated/chiikawa/walk.png",
      reference_path: "references/walk.png", reference_hash: sheetHash,
      manual_approved: true, stale: false, official_reference_exists: true,
      sheet_hash: sheetHash
    };
    await writeFile(reviewPath, JSON.stringify({ ...review, sheet_hash: "wrong" }));
    const mismatched = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(mismatched.status, 1);
    assert.match(mismatched.stderr, /일치하는 승인 시트 해시가 없습니다/);
    for (const invalid of [{ kind: "idle_asset" }, { sheet_path: "res://assets/generated/other/walk.png" },
      { reference_hash: "0".repeat(64) }]) {
      await writeFile(reviewPath, JSON.stringify({ ...review, ...invalid }));
      const refused = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
        cwd: temporary, encoding: "utf8"
      });
      assert.equal(refused.status, 1, JSON.stringify(invalid));
      assert.match(refused.stderr, /일치하는 승인 시트 해시가 없습니다/);
    }
    await writeFile(reviewPath, JSON.stringify(review));
    const clipDir = join(temporary, "godot/assets/generated/chiikawa_action_clips");
    const actionDir = join(clipDir, "hunting");
    await mkdir(actionDir, { recursive: true });
    const actionSheet = join(actionDir, "sheet.png");
    await cp(join(root, "godot/tests/fixtures/action_clips/chiikawa_action_clips/hunting/sheet.png"), actionSheet);
    const actionHash = createHash("sha256").update(await readFile(actionSheet)).digest("hex");
    await writeFile(join(clipDir, "index.json"), JSON.stringify({ version: 1, character_id: "chiikawa", clips: ["hunting/action.json"] }));
    const action = { version: 1, character_id: "chiikawa", action_id: "hunting", behavior: "hunting",
      directions: ["S"], frames_per_direction: 2, fps: 8, frame_size: 128, foot_pivot: [64, 114],
      loop_policy: "loop", canon_status: "inspired", sheet_path: "sheet.png", sheet_sha256: actionHash,
      distribution_allowed: true };
    await writeFile(join(actionDir, "action.json"), JSON.stringify(action));
    const unapprovedClip = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(unapprovedClip.status, 1);
    assert.match(unapprovedClip.stderr, /일치하는 행동 클립 승인 기록이 없습니다/);
    const actionReviewPath = join(temporary, "reviews/approved/chiikawa_hunting.json");
    await mkdir(join(temporary, "references"), { recursive: true });
    await cp(actionSheet, join(temporary, "references/fixture.png"));
    const actionReview = { version: 1, kind: "action_clip", character_id: "chiikawa", action_id: "hunting",
      sheet_path: "res://assets/generated/chiikawa_action_clips/hunting/sheet.png", sheet_hash: actionHash,
      reference_path: "references/fixture.png", reference_hash: actionHash,
      official_reference_exists: true, manual_approved: true, stale: false };
    await writeFile(actionReviewPath, JSON.stringify({ ...actionReview, stale: true }));
    const staleClip = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(staleClip.status, 1);
    assert.match(staleClip.stderr, /일치하는 행동 클립 승인 기록이 없습니다/);
    await writeFile(actionReviewPath, JSON.stringify(actionReview));
    await writeFile(join(actionDir, "action.json"), JSON.stringify({ ...action, distribution_allowed: false }));
    const noRights = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(noRights.status, 1);
    assert.match(noRights.stderr, /행동 클립 계약 또는 배포 권한/);
    await writeFile(join(actionDir, "action.json"), JSON.stringify(action));
    await writeFile(actionReviewPath, JSON.stringify({ ...actionReview, reference_hash: "0".repeat(64) }));
    const wrongReference = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(wrongReference.status, 1);
    assert.match(wrongReference.stderr, /Reference 파일 또는 해시/);
    await writeFile(actionReviewPath, JSON.stringify(actionReview));
    const approvedClip = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(approvedClip.status, 0, approvedClip.stderr);
    await writeFile(join(temporary, "bridge/server.ts"), "console.log('fixture')\n");
    await writeFile(join(temporary, "bridge/package.json"), '{"type":"module"}\n');
    await writeFile(join(temporary, "bridge/node_modules/ws/package.json"), '{"name":"ws"}\n');
    const fakeGodot = join(temporary, "godot-export");
    await writeFile(fakeGodot, `#!/usr/bin/env node\nconst fs=require('node:fs');const path=require('node:path');const stage=process.argv[process.argv.indexOf('--path')+1];if(fs.existsSync(path.join(stage,'assets/candidates'))||!fs.existsSync(path.join(stage,'assets/generated/chiikawa/walk.png'))||!fs.existsSync(path.join(stage,'assets/generated/chiikawa_action_clips/hunting/sheet.png'))||fs.readFileSync(path.join(stage,'scripts/action_clips.gd'),'utf8').includes('assets/candidates'))process.exit(2);const out=process.argv.at(-1);fs.mkdirSync(path.join(out,'Contents/MacOS'),{recursive:true});fs.writeFileSync(path.join(out,'Contents/MacOS/Game'),'#!/bin/sh\\nexit 0\\n');\n`);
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

    await rm(app, { recursive: true });
    await writeFile(join(temporary, "godot/project.godot"), '[application]\nrun/main_scene="res://scenes/main.tscn"\n');
    await writeFile(join(temporary, "godot/scenes/idle_village.tscn"), '[gd_scene format=3]\n[ext_resource type="Script" path="res://scripts/idle.gd" id="1"]\n[ext_resource type="Resource" path="res://world/idle_layout.tres" id="2"]\n');
    await writeFile(join(temporary, "godot/world/idle_layout.tres"), '[gd_resource type="Resource" format=3]\n');
    await writeFile(join(temporary, "godot/scripts/idle.gd"), 'extends Node\nconst Clips = preload("res://scripts/action_clips.gd")\nconst Roster = "res://data/idle_game/roster_additions.json"\nconst Events = "res://data/idle_game/expanded_world_events.json"\n');
    await mkdir(join(temporary, "godot/data/idle_game"), { recursive: true });
    await writeFile(join(temporary, "godot/data/idle_game/expanded_world_events.json"),
      '{"events":[],"nested":"res://data/idle_game/weather.json"}');
    await writeFile(join(temporary, "godot/data/idle_game/weather.json"), '{}');
    await writeFile(join(temporary, "godot/data/idle_game/village.json"), JSON.stringify({
      residents: [{ id: "chiikawa", walk: "res://assets/generated/chiikawa/walk.res" }],
      action_clip_ids: ["hunting"],
      visual_assets: { ground: "res://assets/generated/ground.png" }
    }));
    const rosterPath = join(temporary, "godot/data/idle_game/roster_additions.json");
    await writeFile(rosterPath, JSON.stringify({ residents: [] }));
    const ground = "approved-ground";
    await writeFile(join(temporary, "godot/assets/generated/ground.png"), ground);
    await writeFile(join(temporary, "godot/assets/generated/ground.png.import"), "[remap]\n");
    await writeFile(join(temporary, "references/ground.png"), ground);
    const groundReview = {
      version: 1, kind: "idle_asset",
      manual_approved: true, stale: false, official_reference_exists: true,
      distribution_allowed: true, reference_path: "references/ground.png",
      reference_hash: createHash("sha256").update(ground).digest("hex"),
      sheet_path: "res://assets/generated/ground.png",
      sheet_hash: createHash("sha256").update(ground).digest("hex")
    };
    await writeFile(join(temporary, "reviews/approved/ground.json"), JSON.stringify({
      ...groundReview, distribution_allowed: false
    }));
    const noGroundRights = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(noGroundRights.status, 1);
    assert.match(noGroundRights.stderr, /파일 해시와 일치하는 수동 승인 기록이 없습니다/);
    await writeFile(join(temporary, "reviews/approved/ground.json"), JSON.stringify(groundReview));
    const weatherPath = join(temporary, "godot/data/idle_game/weather.json");
    await rm(weatherPath);
    const missingDependency = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(missingDependency.status, 1);
    assert.match(missingDependency.stderr, /weather.json: 새 마을 런타임 파일이 없습니다/);
    await writeFile(weatherPath, "{}");
    const idleCheck = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(idleCheck.status, 0, idleCheck.stderr);
    await writeFile(rosterPath, JSON.stringify({ residents: [{ id: "hachiware", walk: "res://assets/generated/hachiware/walk.res" }] }));
    const missingResidentApproval = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(missingResidentApproval.status, 1);
    assert.match(missingResidentApproval.stderr, /hachiware: 승인된 캐릭터 manifest가 없습니다/);
    assert.match(missingResidentApproval.stderr, /hachiware_action_clips\/index.json: 승인 행동 클립 의존성/);
    await writeFile(rosterPath, JSON.stringify({ residents: [] }));
    const villagePath = join(temporary, "godot/data/idle_game/village.json");
    const village = JSON.parse(await readFile(villagePath, "utf8"));
    await writeFile(villagePath, JSON.stringify({ ...village, residents: [] }));
    await writeFile(rosterPath, JSON.stringify({ residents: [{ ...village.residents[0], action_clip_ids: ["resting"] }] }));
    const missingRosterClip = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp", "--check"], {
      cwd: temporary, encoding: "utf8"
    });
    assert.equal(missingRosterClip.status, 1);
    assert.match(missingRosterClip.stderr, /필수 행동 클립 resting이 없습니다/);
    await writeFile(rosterPath, JSON.stringify({ residents: village.residents }));
    const fakeIdleGodot = join(temporary, "idle-godot-export");
    await writeFile(fakeIdleGodot, `#!/usr/bin/env node\nconst fs=require('node:fs');const path=require('node:path');const stage=process.argv[process.argv.indexOf('--path')+1];const present=p=>fs.existsSync(path.join(stage,p));if(!present('scenes/idle_village.tscn')||!present('scripts/idle.gd')||!present('data/idle_game/expanded_world_events.json')||!present('data/idle_game/weather.json')||!present('assets/generated/ground.png')||!present('assets/generated/chiikawa/walk.png')||!present('assets/generated/chiikawa_action_clips/hunting/sheet.png')||present('scenes/main.tscn')||!present('world/idle_layout.tres')||present('world/layout.tres')||present('assets/candidates')||fs.readFileSync(path.join(stage,'scripts/action_clips.gd'),'utf8').includes('assets/candidates')||!fs.readFileSync(path.join(stage,'project.godot'),'utf8').includes('run/main_scene="res://scenes/idle_village.tscn"'))process.exit(2);const out=process.argv.at(-1);fs.mkdirSync(path.join(out,'Contents/MacOS'),{recursive:true});fs.writeFileSync(path.join(out,'Contents/MacOS/Game'),'#!/bin/sh\\nexit 0\\n');\n`);
    await chmod(fakeIdleGodot, 0o755);
    const idleResult = spawnSync(process.execPath, ["tools/build_standalone_app.mjs", "--idle-mvp"], {
      cwd: temporary, env: { ...process.env, CHIIKAWA_GODOT_BIN: fakeIdleGodot }, encoding: "utf8"
    });
    assert.equal(idleResult.status, 0, idleResult.stdout + idleResult.stderr);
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
  await new Promise((resolve, reject) => {
    probe.once("error", reject);
    probe.listen(0, "127.0.0.1", resolve);
  });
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
