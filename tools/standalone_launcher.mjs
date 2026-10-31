import { spawn } from "node:child_process";
import { readFile, readdir, mkdir } from "node:fs/promises";
import { homedir } from "node:os";
import { connect } from "node:net";
import { dirname, isAbsolute, join } from "node:path";
import { fileURLToPath } from "node:url";

const resources = dirname(fileURLToPath(import.meta.url));
const gameApp = join(resources, "Game.app");
const support = join(homedir(), "Library/Application Support/Chiikawa Agent Office");
const tokenPath = process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? join(support, "bridge.token");
if (!isAbsolute(tokenPath)) throw Error("CHIIKAWA_BRIDGE_TOKEN_PATH must be absolute.");
await mkdir(support, { recursive: true });
await mkdir(dirname(tokenPath), { recursive: true });
const port = Number(process.env.CHIIKAWA_BRIDGE_PORT ?? 8765);
const env = { ...process.env, CHIIKAWA_BRIDGE_TOKEN_PATH: tokenPath,
  CHIIKAWA_ORCA_HISTORY_PATH: join(support, "orca_history.json") };
let bridge;
let game;
let stopping = false;

function occupied() {
  return new Promise((resolve, reject) => {
    const socket = connect({ host: "127.0.0.1", port });
    socket.once("connect", () => { socket.destroy(); resolve(true); });
    socket.once("error", error => error.code === "ECONNREFUSED" ? resolve(false) : reject(error));
  });
}

async function authenticated() {
  try {
    const token = (await readFile(tokenPath, "utf8")).trim();
    const response = await fetch(`http://127.0.0.1:${port}/status`, {
      headers: { authorization: `Bearer ${token}` }, signal: AbortSignal.timeout(1000)
    });
    if (!response.ok) return false;
    const status = await response.json();
    return Array.isArray(status.sessions) && Array.isArray(status.orcaRuns);
  } catch { return false; }
}

function exited(child) { return !child || child.exitCode !== null || child.signalCode !== null; }

async function stop(child) {
  if (exited(child)) return;
  const done = new Promise(resolve => child.once("exit", resolve));
  child.kill("SIGTERM");
  const timer = setTimeout(() => child.kill("SIGKILL"), 3000);
  try { await done; } finally { clearTimeout(timer); }
}

async function shutdown() {
  if (stopping) return;
  stopping = true;
  await stop(game);
  await stop(bridge);
}

for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"]) {
  process.on(signal, () => { void shutdown(); });
}

try {
  if (await occupied()) {
    if (!await authenticated()) throw Error(`Port ${port} is occupied by a Bridge this app cannot authenticate. Leaving it untouched.`);
    console.log(`Using an existing authenticated Bridge on 127.0.0.1:${port}.`);
  } else {
    bridge = spawn(process.execPath, [join(resources, "bridge/server.ts")], { env, cwd: support, stdio: "inherit" });
    for (let attempt = 0; attempt < 100 && !stopping; attempt++) {
      if (exited(bridge)) throw Error("Bridge exited before becoming ready.");
      if (await authenticated()) break;
      await new Promise(resolve => setTimeout(resolve, 100));
    }
    if (!await authenticated()) throw Error("Bridge did not become authenticated and ready.");
    console.log(`Owned Bridge is ready on 127.0.0.1:${port}.`);
  }
  const gameBins = await readdir(join(gameApp, "Contents/MacOS"));
  if (gameBins.length !== 1) throw Error("Expected one Godot game executable in the exported app.");
  game = spawn(join(gameApp, "Contents/MacOS", gameBins[0]), process.argv.slice(2), {
    cwd: support, env, stdio: "inherit"
  });
  const result = await new Promise((resolve, reject) => {
    game.once("error", reject);
    game.once("exit", (code, signal) => resolve({ code, signal }));
  });
  if (!stopping) console.log(`Godot closed (${result.signal ?? result.code}).`);
  process.exitCode = result.code ?? (stopping ? 0 : 1);
} catch (error) {
  console.error(error.message);
  process.exitCode = 1;
} finally {
  await shutdown();
}
