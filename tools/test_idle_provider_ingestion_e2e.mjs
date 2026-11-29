import { spawn } from "node:child_process";
import { once } from "node:events";
import { appendFile, mkdir, mkdtemp, readFile, rm, writeFile } from "node:fs/promises";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { delimiter, join, resolve } from "node:path";

const root = resolve(import.meta.dirname, "..");
const temporary = await mkdtemp(join(tmpdir(), "idle-provider-ingestion-"));
const reportPath = join(tmpdir(), `idle-provider-ingestion-${process.pid}.json`);
const logPath = join(tmpdir(), `idle-provider-ingestion-${process.pid}.log`);
const probe = createServer();
probe.listen(0, "127.0.0.1");
await once(probe, "listening");
const port = probe.address().port;
probe.close();
await once(probe, "close");
const sessionId = "11111111-2222-4333-8444-555555555555";
const now = new Date();
const logDir = join(temporary, "codex", String(now.getFullYear()), String(now.getMonth() + 1).padStart(2, "0"), String(now.getDate()).padStart(2, "0"));
await mkdir(logDir, { recursive: true });
const rollout = join(logDir, `rollout-${sessionId}.jsonl`);
const secret = "SYNTHETIC_PRIVATE_BODY_INGESTION";
const privatePath = "/synthetic-private-input/transcript.jsonl";
const env = { ...process.env, CHIIKAWA_BRIDGE_PORT: String(port),
  CHIIKAWA_BRIDGE_TOKEN_PATH: join(temporary, "token"),
  CHIIKAWA_ORCA_HISTORY_PATH: join(temporary, "history.json"), CHIIKAWA_ORCA_PROJECT_PATH: temporary,
  CHIIKAWA_CODEX_LOGS: "0", CHIIKAWA_CLAUDE_LOGS: "0", CODEX_SESSIONS_DIR: join(temporary, "codex"),
  CHIIKAWA_PROVIDER_E2E_DIR: temporary, CHIIKAWA_WEATHER: "clear",
  PATH: [temporary, process.env.PATH].filter(Boolean).join(delimiter) };
const children = [];
let output = "";
let gameOutput = "";
const delivered = [];
const delay = ms => new Promise(done => setTimeout(done, ms));
function launch(args, binary = process.execPath) {
  const child = spawn(binary, args, { cwd: root, env, stdio: ["pipe", "pipe", "pipe"] });
  children.push(child);
  child.stdout.on("data", data => { output += data; });
  child.stderr.on("data", data => { output += data; });
  return child;
}
async function hook(name, extra = {}) {
  const child = launch(["bridge/claude_hook.ts"]);
  const finished = once(child, "exit");
  child.stdin.end(JSON.stringify({ session_id: "provider-ingestion-claude", hook_event_name: name,
    cwd: join(temporary, "fixture-project"), prompt: secret, transcript_path: privatePath,
    tool_input: { command: "npm test " + secret, content: secret, file_path: privatePath }, ...extra }));
  const [code] = await finished;
  if (code !== 0) throw Error(`Claude hook exited ${code}`);
}
async function logRecord(type, payload) {
  await appendFile(rollout, JSON.stringify({ timestamp: new Date().toISOString(), type, payload }) + "\n");
}
async function deliver(stage) {
  switch (stage) {
    case "claude_work": case "claude_after_approval": case "claude_resume":
      return hook("PreToolUse", { tool_name: "Edit", tool_use_id: stage });
    case "claude_approval": return hook("PermissionRequest");
    case "claude_input": return hook("PreToolUse", { tool_name: "AskUserQuestion", tool_use_id: stage });
    case "claude_failed": return hook("PostToolUseFailure", { tool_name: "Bash", tool_use_id: stage });
    case "claude_completed": return hook("Stop");
    case "codex_work":
      await logRecord("session_meta", { id: sessionId, cwd: privatePath });
      return logRecord("response_item", { type: "function_call", name: "apply_patch", arguments: secret });
    case "codex_input": case "codex_approval": case "codex_cancel_wait":
      return logRecord("response_item", { type: "function_call", name: stage === "codex_input" ? "request_user_input" : "request_approval", arguments: secret });
    case "codex_resume": case "codex_after_input": case "codex_second":
      return logRecord("response_item", { type: "function_call", name: "apply_patch", arguments: secret });
    case "codex_completed": return logRecord("event_msg", { type: "task_complete", last_agent_message: secret });
    case "codex_interrupted": return logRecord("event_msg", { type: "turn_aborted", reason: secret });
    default: throw Error("Unknown fixture stage: " + stage);
  }
}

try {
  // No presence monitor is started: it would discover user processes/logs.
  // The existing forward CLI reads only the explicit isolated rollout root.
  await writeFile(join(temporary, "orca"), '#!/bin/sh\nprintf \'%s\\n\' \'{"ok":true,"result":{"runs":[]}}\'\n', { mode: 0o700 });
  const bridge = launch(["bridge/server.ts"]);
  for (let n = 0; n < 100 && !output.includes("Agent bridge listening"); n++) {
    if (bridge.exitCode !== null) throw Error("Isolated Bridge exited before readiness");
    await delay(50);
  }
  if (!output.includes("Agent bridge listening")) throw Error("Isolated Bridge readiness timeout");
  const forward = launch(["tools/forward_codex_logs.ts"]);
  const game = launch(["--headless", "--path", join(root, "godot"), "--log-file", join(temporary, "godot.log"),
    "--script", "res://tests/test_idle_provider_ingestion_e2e.gd"], process.env.CHIIKAWA_GODOT_BIN ?? "godot");
  game.stdout.on("data", data => { gameOutput += data; });
  game.stderr.on("data", data => { gameOutput += data; });
  const deadline = Date.now() + 120000;
  let handled = "";
  while (game.exitCode === null && Date.now() < deadline) {
    let stage;
    try { stage = (await readFile(join(temporary, "request"), "utf8")).trim(); } catch {}
    if (stage && stage !== handled) {
      await deliver(stage);
      delivered.push(stage);
      handled = stage;
    }
    if (bridge.exitCode !== null || forward.exitCode !== null) throw Error("Bridge or file forwarder exited unexpectedly");
    await delay(25);
  }
  if (game.exitCode === null) throw Error("Godot ingestion timeout");
  const token = (await readFile(env.CHIIKAWA_BRIDGE_TOKEN_PATH, "utf8")).trim();
  const response = await fetch(`http://127.0.0.1:${port}/status`, { headers: { authorization: `Bearer ${token}` } });
  if (!response.ok) throw Error("Isolated Bridge status unavailable");
  const statusText = await response.text();
  const gameReport = JSON.parse(await readFile(join(temporary, "result.json"), "utf8"));
  const privateLeaked = [statusText, output, JSON.stringify(gameReport)].some(text => text.includes(secret) || text.includes(privatePath));
  const status = JSON.parse(statusText);
  const passed = game.exitCode === 0 && gameOutput.includes("IDLE PROVIDER INGESTION E2E: PASS") && !privateLeaked;
  await writeFile(reportPath, JSON.stringify({ status: passed ? "PASS" : "FAIL", delivered, privateLeaked,
    bridgeReceived: status.received, bridgeKinds: status.receivedKinds, game: gameReport,
    scope: "Actual Claude stdin hook and Codex rollout forward CLI → isolated Bridge HTTP/WebSocket → Godot. Synthetic raw inputs; no real Provider login, user logs, or process-presence discovery." }, null, 2));
  if (!passed) throw Error(`Ingestion checks failed; report=${reportPath}`);
  console.log(`IDLE PROVIDER INGESTION E2E: PASS; report=${reportPath}; log=${logPath}`);
} catch (error) {
  console.error(String(error));
  process.exitCode = 1;
} finally {
  for (const child of children) if (child.exitCode === null) child.kill("SIGTERM");
  await Promise.all(children.filter(child => child.exitCode === null).map(child => once(child, "exit").catch(() => {})));
  await writeFile(logPath, output);
  await rm(temporary, { recursive: true, force: true });
}
