import { spawn } from "node:child_process";
import { mkdtemp, rm } from "node:fs/promises";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { join, resolve } from "node:path";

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
  CHIIKAWA_ORCA_HISTORY_PATH: join(temporary, "orca_history.json"),
  CHIIKAWA_CODEX_LOGS: "0", CHIIKAWA_CLAUDE_LOGS: "0" };
let bridge;
let godot;

try {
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
    ["--headless", "--path", join(root, "godot"), "--script", "res://tests/test_idle_live_bridge_e2e.gd"],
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
