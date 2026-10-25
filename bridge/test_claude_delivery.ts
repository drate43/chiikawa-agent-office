import assert from "node:assert/strict";
import { spawn } from "node:child_process";
import { once } from "node:events";
import { mkdtempSync, rmSync } from "node:fs";
import { createServer } from "node:net";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { fileURLToPath } from "node:url";
import WebSocket from "ws";

function messageOf(socket: WebSocket, type: string): Promise<string> {
  return new Promise((resolve, reject) => {
    const timeout = setTimeout(() => { socket.off("message", onMessage); reject(Error(`${type} timed out`)); }, 3000);
    const onMessage = (data: WebSocket.RawData) => {
      const message = String(data);
      if (JSON.parse(message).type !== type) return;
      clearTimeout(timeout);
      socket.off("message", onMessage);
      resolve(message);
    };
    socket.on("message", onMessage);
  });
}

const bridgeDir = fileURLToPath(new URL(".", import.meta.url));
const temp = mkdtempSync(join(tmpdir(), "chiikawa-claude-delivery-"));
const probe = createServer();
probe.listen(0, "127.0.0.1");
await once(probe, "listening");
const address = probe.address();
assert(address && typeof address !== "string");
const port = address.port;
probe.close();
await once(probe, "close");

const env = { ...process.env, CHIIKAWA_BRIDGE_PORT: String(port),
  CHIIKAWA_BRIDGE_TOKEN_PATH: join(temp, "token"), CHIIKAWA_ORCA_HISTORY_PATH: join(temp, "history.json") };
const server = spawn(process.execPath, ["server.ts"], { cwd: bridgeDir, env, stdio: ["ignore", "pipe", "pipe"] });
let socket: WebSocket | undefined;
try {
  await Promise.race([
    new Promise<void>((resolve, reject) => {
      server.stdout.on("data", chunk => { if (String(chunk).includes("Agent bridge listening")) resolve(); });
      server.once("exit", code => reject(Error(`bridge exited before listening: ${code}`)));
    }),
    new Promise<never>((_, reject) => setTimeout(() => reject(Error("bridge start timed out")), 5000).unref()),
  ]);
  const token = await (await import("node:fs/promises")).readFile(env.CHIIKAWA_BRIDGE_TOKEN_PATH, "utf8");
  socket = new WebSocket(`ws://127.0.0.1:${port}/stream`, { headers: { authorization: `Bearer ${token.trim()}` } });
  const snapshotMessage = messageOf(socket, "snapshot");
  await once(socket, "open");
  assert.equal(JSON.parse(await snapshotMessage).type, "snapshot");

  const updateMessage = messageOf(socket, "session");
  const hook = spawn(process.execPath, ["claude_hook.ts"], { cwd: bridgeDir, env, stdio: ["pipe", "ignore", "pipe"] });
  hook.stdin.end(JSON.stringify({ session_id: "parent", agent_id: "child", agent_type: "my-plugin:reviewer",
    hook_event_name: "SubagentStart", prompt: "private prompt", transcript_path: "/secret/transcript", cwd: "/secret/project" }));
  const [exitCode] = await once(hook, "exit");
  assert.equal(exitCode, 0);
  const update = await updateMessage;
  const session = JSON.parse(update).session;
  assert.equal(session.key, "claude:parent:child");
  assert.equal(session.parentAgentId, "parent");
  assert.equal(session.agentType, "my-plugin:reviewer");
  assert.equal(update.includes("private prompt"), false);
  assert.equal(update.includes("/secret/"), false);

  const reconnect = new WebSocket(`ws://127.0.0.1:${port}/stream`, { headers: { authorization: `Bearer ${token.trim()}` } });
  try {
    const initialMessage = messageOf(reconnect, "snapshot");
    await once(reconnect, "open");
    const initial = await initialMessage;
    const saved = JSON.parse(initial).sessions.find((entry: { key: string }) => entry.key === "claude:parent:child");
    assert.equal(saved?.agentType, "my-plugin:reviewer");
    assert.equal(saved?.parentAgentId, "parent");
    assert.equal(initial.includes("private prompt"), false);
    assert.equal(initial.includes("/secret/"), false);
  } finally { reconnect.close(); }
  console.log("CLAUDE DELIVERY PASS: hook to HTTP to registry to WebSocket update and snapshot");
} finally {
  socket?.close();
  server.kill("SIGTERM");
  await once(server, "exit").catch(() => {});
  rmSync(temp, { recursive: true, force: true });
}
