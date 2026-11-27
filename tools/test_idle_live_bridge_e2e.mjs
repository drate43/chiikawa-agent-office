import { spawn } from "node:child_process";
import { mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { delimiter, join, resolve } from "node:path";

const root = resolve(import.meta.dirname, "..");
const temporary = await mkdtemp(join(tmpdir(), "chiikawa-idle-bridge-"));
const freePort = await new Promise((resolvePort, reject) => {
  const probe = createServer();
  probe.once("error", reject);
  probe.listen(0, "127.0.0.1", () => {
    const port = probe.address().port;
    probe.close(() => resolvePort(port));
  });
});
const env = { ...process.env,
  CHIIKAWA_BRIDGE_PORT: String(freePort),
  CHIIKAWA_BRIDGE_TOKEN_PATH: join(temporary, "bridge.token"),
  CHIIKAWA_ORCA_PROJECT_PATH: temporary,
  CHIIKAWA_ORCA_HISTORY_PATH: join(temporary, "orca_history.json"),
  PATH: [temporary, process.env.PATH].filter(Boolean).join(delimiter),
  CHIIKAWA_CODEX_LOGS: "0", CHIIKAWA_CLAUDE_LOGS: "0" };
let bridge;
let godot;

try {
  // Use the CLI fixtures over the real Bridge boundary without reading the user's Orca registry.
  const fixture = JSON.parse(await readFile(join(root, "bridge/fixtures/orca.json"), "utf8"));
  for (const task of fixture.activeTasks.tasks) {
    task.spec = task.spec.replace("/Users/ymkim/Desktop/playground/chiikawa_agent_office", temporary);
  }
  const responses = {
    "run-list": fixture.runs, "task-list": fixture.activeTasks, "other-tasks": fixture.otherTasks,
    "worker-list": fixture.activeWorkers, "worker-show": fixture.workerShow,
    "worker-read": { source: "transcript", transcript: { messages: [] } },
  };
  await Promise.all(Object.entries(responses).map(([command, result]) =>
    writeFile(join(temporary, command), JSON.stringify({ ok: true, result }))));
  await writeFile(join(temporary, "orca"), `#!/bin/sh
set -eu
fixture="$(dirname "$0")"
if [ ! -f "$fixture/activate-orca" ]; then
  printf '%s\\n' '{"ok":true,"result":{"runs":[]}}'
  exit
fi
command="$2"
if [ "$command" = task-list ] && [ "$4" = run_other ]; then command=other-tasks; fi
cat "$fixture/$command"
`, { mode: 0o700 });
  await writeFile(env.CHIIKAWA_ORCA_HISTORY_PATH, JSON.stringify({ entries: [{
    entityType: "worker", runId: "run-idle-fixture", taskId: "task-idle-fixture",
    dispatchId: "dispatch-idle-fixture", lifecycle: "completed", workerState: "completed",
    outcome: "succeeded", receivedAt: "2026-11-18T00:00:00.000Z", rawPrompt: "private fixture prompt",
  }], pollingGaps: [] }));
  bridge = spawn(process.execPath, ["bridge/server.ts"], { cwd: root, env, stdio: ["ignore", "pipe", "pipe"] });
  let bridgeOutput = "";
  bridge.stdout.on("data", data => { bridgeOutput += data.toString(); });
  bridge.stderr.on("data", data => { bridgeOutput += data.toString(); });
  for (let attempt = 0; attempt < 100; attempt++) {
    if (bridgeOutput.includes("Agent bridge listening")) break;
    if (bridge.exitCode !== null) throw Error("Isolated Bridge exited: " + bridgeOutput);
    await new Promise(done => setTimeout(done, 50));
  }
  if (!bridgeOutput.includes("Agent bridge listening")) throw Error("Isolated Bridge did not start: " + bridgeOutput);
  godot = spawn(process.env.CHIIKAWA_GODOT_BIN ?? "godot",
    ["--headless", "--path", join(root, "godot"), "--log-file", join(temporary, "godot.log"),
      "--script", "res://tests/test_idle_live_bridge_e2e.gd"],
    { cwd: root, env, stdio: ["ignore", "pipe", "pipe"] });
  let gameOutput = "";
  godot.stdout.on("data", data => { gameOutput += data.toString(); });
  godot.stderr.on("data", data => { gameOutput += data.toString(); });
  let timeout;
  const result = await Promise.race([
    new Promise((done, reject) => {
      godot.once("error", reject);
      godot.once("exit", code => done(code));
    }),
    new Promise((_, reject) => {
      timeout = setTimeout(() => reject(Error("Godot integration timed out")), 120000);
    })
  ]).finally(() => clearTimeout(timeout));
  if (result !== 0 || !gameOutput.includes("IDLE LIVE BRIDGE E2E: PASS")) {
    throw Error(`Godot integration failed (${result}):\n${gameOutput.slice(-6000)}`);
  }
  console.log("IDLE LIVE BRIDGE E2E: PASS (isolated Bridge + Godot)");
} finally {
  if (godot && godot.exitCode === null) godot.kill("SIGTERM");
  if (bridge && bridge.exitCode === null) bridge.kill("SIGTERM");
  await rm(temporary, { recursive: true, force: true });
}
