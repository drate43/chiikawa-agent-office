import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { randomBytes } from "node:crypto";
import { createServer } from "node:net";
import { mkdtemp, readFile, writeFile, chmod, rm } from "node:fs/promises";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";
import test from "node:test";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const launcher = resolve(root, "tools/launch_local.command");

async function freePort() {
  const server = createServer();
  await new Promise(resolve => server.listen(0, "127.0.0.1", resolve));
  const port = server.address().port;
  await new Promise(resolve => server.close(resolve));
  return port;
}

function run(command, args, env) {
  const child = spawn(command, args, { cwd: root, env: { ...process.env, ...env }, stdio: ["ignore", "pipe", "pipe"] });
  let output = "";
  child.stdout.on("data", data => { output += data; });
  child.stderr.on("data", data => { output += data; });
  return { child, output: () => output, finished: new Promise((resolve, reject) => {
    child.once("error", reject);
    child.once("exit", (code, signal) => resolve({ code, signal }));
  }) };
}

async function waitFor(predicate, label) {
  for (let attempt = 0; attempt < 80; attempt++) {
    if (await predicate()) return;
    await new Promise(resolve => setTimeout(resolve, 100));
  }
  throw Error(`Timed out waiting for ${label}`);
}

test("local launch lifecycle", { timeout: 60000 }, async () => {
  const temporary = await mkdtemp(join(tmpdir(), "chiikawa-launch-test-"));
  const tokenFile = join(temporary, "bridge.token");
  const status = async port => {
    try {
      const token = (await readFile(tokenFile, "utf8")).trim();
      return await fetch(`http://127.0.0.1:${port}/status`, {
        headers: { authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(500)
      });
    } catch { return null; }
  };
  const fakeGodot = join(temporary, "godot");
  const marker = join(temporary, "godot-started");
  const originalToken = randomBytes(24).toString("hex");
  await writeFile(tokenFile, originalToken);
  await writeFile(fakeGodot, `#!/usr/bin/env node\nrequire('node:fs').writeFileSync(${JSON.stringify(marker)}, String(process.pid));\nsetTimeout(() => process.exit(0), process.env.CHIIKAWA_TEST_HOLD === '1' ? 30000 : 200);\n`);
  await chmod(fakeGodot, 0o755);
  const port = await freePort();
  await writeFile(join(temporary, "orca"), `#!/bin/sh
echo '{"ok":true,"result":{"runs":[]}}'
`, { mode: 0o700 });
  const env = { CHIIKAWA_BRIDGE_PORT: String(port), CHIIKAWA_BRIDGE_TOKEN_PATH: tokenFile,
    CHIIKAWA_ORCA_HISTORY_PATH: join(temporary, "orca_history.json"),
    CLAUDE_CONFIG_DIR: temporary, CODEX_SESSIONS_DIR: temporary,
    PATH: temporary + ":" + process.env.PATH,
    CHIIKAWA_GODOT_BIN: fakeGodot, CHIIKAWA_CODEX_LOGS: "0", CHIIKAWA_CLAUDE_LOGS: "0" };
  try {
    for (let iteration = 0; iteration < 2; iteration++) {
      const launch = run(launcher, [], env);
      const result = await launch.finished;
      assert.equal(result.code, 0, launch.output());
      assert.match(launch.output(), /Owned Bridge is ready/);
      assert.match(launch.output(), /Godot closed \(0\)/);
      assert.equal((await status(port)), null, "owned Bridge must exit with Godot");
      assert.equal(await readFile(tokenFile, "utf8"), originalToken, "token must survive relaunch");
    }
    console.log("Owned Bridge exit and relaunch passed");

    const live = run(launcher, [], { ...env, CHIIKAWA_CODEX_LOGS: undefined, CODEX_SESSIONS_DIR: temporary, CHIIKAWA_TEST_HOLD: "1" });
    try {
      await waitFor(async () => (await status(port))?.status === 200, "Bridge with default Codex observation");
      assert.equal((await (await status(port)).json()).codexLogsEnabled, true);
    } finally {
      live.child.kill("SIGTERM");
      await live.finished;
    }
    await waitFor(async () => (await status(port)) === null, "Bridge after default observation test");
    console.log("Default Codex observation passed");

    const existing = run(process.execPath, ["bridge/server.ts"], env);
    try {
      await waitFor(async () => (await status(port))?.status === 200, "pre-existing Bridge");
      const launch = run(launcher, [], env);
      const result = await launch.finished;
      assert.equal(result.code, 0, launch.output());
      assert.match(launch.output(), /Using an existing authenticated Bridge/);
      assert.equal((await status(port))?.status, 200, "reused Bridge must remain alive");
      console.log("Existing Bridge reuse passed");
    } finally {
      existing.child.kill("SIGTERM");
      await existing.finished;
    }

    const bridgeWithoutLogs = run(process.execPath, ["bridge/server.ts"], { ...env, CHIIKAWA_CLAUDE_LOGS: "0" });
    try {
      await waitFor(async () => (await status(port))?.status === 200, "Bridge without log observers");
      const claudeOnly = run(launcher, [], { ...env, CHIIKAWA_CLAUDE_LOGS: "1" });
      const result = await claudeOnly.finished;
      assert.equal(result.code, 0, claudeOnly.output());
      assert.match(claudeOnly.output(), /Forwarding Claude log metadata/,
        "Claude observation must work when Codex observation is disabled");
      assert.doesNotMatch(claudeOnly.output(), /Forwarding Codex log metadata/);
      assert.equal((await status(port))?.status, 200, "reused Bridge remains alive after Claude-only launch");
      console.log("Claude-only observation with Codex disabled passed");
    } finally {
      bridgeWithoutLogs.child.kill("SIGTERM");
      await bridgeWithoutLogs.finished;
    }

    const unauthorizedSockets = new Set();
    await rm(marker, { force: true });
    const unauthorized = createServer(socket => {
      unauthorizedSockets.add(socket);
      socket.once("close", () => unauthorizedSockets.delete(socket));
      socket.on("error", () => {});
      socket.end("HTTP/1.1 403 Forbidden\r\nContent-Length: 0\r\n\r\n");
    });
    await new Promise(resolve => unauthorized.listen(port, "127.0.0.1", resolve));
    try {
      const launch = run(launcher, [], env);
      const result = await launch.finished;
      assert.equal(result.code, 1, launch.output());
      assert.match(launch.output(), /cannot authenticate/);
      assert.equal(unauthorized.listening, true);
      await assert.rejects(readFile(marker), { code: "ENOENT" }, "Godot must not start on an unauthorized port");
      console.log("Unauthorized port refusal passed");
    } finally {
      for (const socket of unauthorizedSockets) socket.destroy();
      await new Promise(resolve => unauthorized.close(resolve));
    }
    console.log("Unauthorized fixture closed");

    for (const signal of ["SIGTERM", "SIGHUP"]) {
      await rm(marker, { force: true });
      const held = run(launcher, [], { ...env, CHIIKAWA_TEST_HOLD: "1" });
      await waitFor(async () => (await status(port))?.status === 200, "owned Bridge before interrupt");
      await waitFor(async () => held.output().includes("Owned Bridge is ready"), "Godot start before interrupt");
      await waitFor(async () => readFile(marker, "utf8").then(() => true, () => false), "Godot process before interrupt");
      held.child.kill(signal);
      await held.finished;
      await waitFor(async () => (await status(port)) === null, "owned Bridge after interrupt");
      const godotPid = Number(await readFile(marker, "utf8"));
      assert.throws(() => process.kill(godotPid, 0), { code: "ESRCH" }, "owned Godot must exit on interrupt");
      assert.equal(await readFile(tokenFile, "utf8"), originalToken);
    }
    console.log("LAUNCH LIFECYCLE PASS: owned exit, relaunch, reused Bridge, Claude-only observation, unauthorized port, SIGTERM/SIGHUP, token retention");
  } finally {
    await rm(temporary, { recursive: true, force: true });
  }
});
