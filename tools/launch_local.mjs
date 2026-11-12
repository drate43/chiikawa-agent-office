import { spawn } from "node:child_process";
import { readFile } from "node:fs/promises";
import { connect } from "node:net";
import { fileURLToPath } from "node:url";
import { resolve } from "node:path";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const port = Number(process.env.CHIIKAWA_BRIDGE_PORT ?? 8765);
const node = process.env.CHIIKAWA_NODE_BIN ?? process.execPath;
const godot = process.env.CHIIKAWA_GODOT_BIN ?? "godot";
const observeCodexLogs = process.env.CHIIKAWA_CODEX_LOGS !== "0";
const observeClaudeLogs = process.env.CHIIKAWA_CLAUDE_LOGS !== "0";
const tokenPath = resolve(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? resolve(root, "godot/.agent_bridge_token"));
let bridge;
let game;
let codexForwarder;
let claudeForwarder;
let stopping = false;

function occupied() {
  return new Promise((resolve, reject) => {
    const socket = connect({ host: "127.0.0.1", port });
    socket.once("connect", () => { socket.destroy(); resolve(true); });
    socket.once("error", error => error.code === "ECONNREFUSED" ? resolve(false) : reject(error));
  });
}

async function authenticated() {
  let token;
  try { token = (await readFile(tokenPath, "utf8")).trim(); } catch { return false; }
  if (!token) return false;
  try {
    const response = await fetch(`http://127.0.0.1:${port}/status`, {
      headers: { authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(1000)
    });
    if (!response.ok) return false;
    const status = await response.json();
    return Array.isArray(status.sessions) && Array.isArray(status.orcaRuns) && status.received !== undefined;
  } catch { return false; }
}

function exited(child) {
  return child.exitCode !== null || child.signalCode !== null;
}

async function stop(child) {
  if (!child || exited(child)) return;
  const done = new Promise(resolve => child.once("exit", resolve));
  child.kill("SIGTERM");
  const timer = setTimeout(() => child.kill("SIGKILL"), 3000);
  try { await done; } finally { clearTimeout(timer); }
}

async function shutdown() {
  if (stopping) return;
  stopping = true;
  await stop(game);
  await stop(codexForwarder);
  await stop(claudeForwarder);
  await stop(bridge);
}

for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
  process.on(signal, () => { void shutdown(); });
}

try {
  if (await occupied()) {
    if (!await authenticated()) throw Error(`Port ${port} is occupied by a Bridge this project cannot authenticate. Leaving it untouched.`);
    console.log(`Using an existing authenticated Bridge on 127.0.0.1:${port}.`);
    if (observeCodexLogs || observeClaudeLogs) {
      const token = (await readFile(tokenPath, "utf8")).trim();
      const response = await fetch(`http://127.0.0.1:${port}/status`, { headers: { authorization: `Bearer ${token}` } });
      const status = await response.json();
      if (observeCodexLogs && !status.codexLogsEnabled) {
        codexForwarder = spawn(node, ["tools/forward_codex_logs.ts"], { cwd: root, env: process.env, stdio: "inherit" });
        console.log("Forwarding Codex log metadata to the existing Bridge.");
      }
      if (observeClaudeLogs && !status.claudeLogsEnabled) {
        claudeForwarder = spawn(node, ["tools/forward_claude_logs.ts"], { cwd: root, env: process.env, stdio: "inherit" });
        console.log("Forwarding Claude log metadata to the existing Bridge.");
      }
    }
  } else {
    bridge = spawn(node, ["bridge/server.ts"], { cwd: root, env: { ...process.env,
      CHIIKAWA_CODEX_LOGS: observeCodexLogs ? "1" : "0", CHIIKAWA_CLAUDE_LOGS: observeClaudeLogs ? "1" : "0" }, stdio: ["ignore", "pipe", "inherit"] });
    let listening = false;
    bridge.stdout.setEncoding("utf8");
    bridge.stdout.on("data", data => {
      process.stdout.write(data);
      if (data.includes(`Agent bridge listening on 127.0.0.1:${port}`)) listening = true;
    });
    for (let attempt = 0; attempt < 100 && !stopping; attempt++) {
      if (exited(bridge)) throw Error("Bridge exited before becoming ready.");
      if (listening && await authenticated()) break;
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    if (stopping) throw Error("Launch interrupted.");
    if (exited(bridge) || !listening || !await authenticated()) throw Error("Bridge did not become authenticated and ready.");
    bridge.on("exit", () => {
      if (!stopping && game && !exited(game)) console.error("Bridge disconnected. Godot remains open and will retry the connection.");
    });
    console.log(`Owned Bridge is ready on 127.0.0.1:${port}.`);
  }
  if (!stopping) {
    game = spawn(godot, ["--path", resolve(root, "godot"), ...process.argv.slice(2)], { cwd: root, stdio: "inherit" });
    const result = await new Promise((resolve, reject) => {
      game.once("error", reject);
      game.once("exit", (code, signal) => resolve({ code, signal }));
    });
    if (!stopping) console.log(`Godot closed (${result.signal ?? result.code}).`);
    process.exitCode = result.code ?? (stopping ? 0 : 1);
  }
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  await shutdown();
}
