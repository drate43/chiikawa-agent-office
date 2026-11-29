import { createServer } from "node:http";
import { randomBytes, timingSafeEqual } from "node:crypto";
import { readFileSync, writeFileSync, existsSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { resolve } from "node:path";
import { WebSocketServer, type WebSocket } from "ws";
import { SessionRegistry } from "./registry.ts";
import { CodexLogMonitor } from "./codex_logs.ts";
import { ClaudeLogMonitor } from "./claude_logs.ts";
import { SessionPresence } from "./session_presence.ts";
import { safeName, type SafeEvent } from "./activity.ts";
import { OrcaAdapter } from "./orca_adapter.ts";
import { OrcaHistory } from "./orca_history.ts";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const tokenPath = resolve(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? resolve(root, "godot/.agent_bridge_token"));
const token = existsSync(tokenPath) ? readFileSync(tokenPath, "utf8").trim() : randomBytes(32).toString("hex");
if (!existsSync(tokenPath)) writeFileSync(tokenPath, token + "\n", { mode: 0o600 });
const port = Number(process.env.CHIIKAWA_BRIDGE_PORT ?? 8765);
const clients = new Set<WebSocket>();
const websocket = new WebSocketServer({ noServer: true, maxPayload: 1024 });

function authorized(value: string | undefined): boolean {
  const supplied = Buffer.from((value ?? "").replace(/^Bearer /, ""));
  const expected = Buffer.from(token);
  return supplied.length === expected.length && timingSafeEqual(supplied, expected);
}

function broadcast(data: unknown): void {
  const message = JSON.stringify(data);
  for (const client of clients) if (client.readyState === client.OPEN) client.send(message);
}

const registry = new SessionRegistry(session => broadcast({ type: "session", session }));
const history = new OrcaHistory(resolve(process.env.CHIIKAWA_ORCA_HISTORY_PATH ?? resolve(root, "bridge/.orca_history.json")),
  Number(process.env.CHIIKAWA_ORCA_HISTORY_LIMIT ?? 200));
const orca = new OrcaAdapter(snapshot => {
  broadcast({ ...snapshot, orcaHistory: history.snapshot() });
}, undefined, snapshot => { history.observe(snapshot); });
orca.start();
const received = { claude: 0, codex: 0, mock: 0 };
const receivedKinds: Record<string, number> = {};
const recentEvents: Array<{ provider: string; kind: string; activity: string | null }> = [];
function accept(event: SafeEvent): void {
  const activity = registry.apply(event);
  received[event.provider] += 1;
  receivedKinds[event.kind] = (receivedKinds[event.kind] ?? 0) + 1;
  recentEvents.push({ provider: event.provider, kind: event.kind, activity });
  if (recentEvents.length > 20) recentEvents.shift();
}
const presence = new SessionPresence();
const codexLogs = new CodexLogMonitor(accept, undefined, presence);
const claudeLogs = new ClaudeLogMonitor(accept, undefined, presence);
const observeCodexLogs = process.env.CHIIKAWA_CODEX_LOGS === "1";
const observeClaudeLogs = process.env.CHIIKAWA_CLAUDE_LOGS === "1";
if (observeCodexLogs || observeClaudeLogs) presence.start();
if (observeCodexLogs) codexLogs.start();
if (observeClaudeLogs) claudeLogs.start();
const kinds = new Set(["session_started", "session_end", "session_idle", "turn_started", "turn_completed", "turn_failed", "turn_interrupted", "tool_started", "tool_completed", "tool_failed", "approval", "input_required", "wait_resolved", "plan", "review"]);
const safeId = (value: unknown) => typeof value === "string" && /^[\w.:-]{1,160}$/.test(value);
const server = createServer((req, res) => {
  if (req.method === "GET" && req.url === "/status" && authorized(req.headers.authorization)) {
    res.writeHead(200, { "content-type": "application/json" }).end(JSON.stringify({ received, receivedKinds, recentEvents, codexLogsEnabled: observeCodexLogs, claudeLogsEnabled: observeClaudeLogs,
      presence: { claude: { available: !!presence.claude, registered: presence.claude?.size ?? 0, estimated: claudeLogs.estimatedCount() },
        codex: { available: !!presence.codex, registered: presence.codex?.size ?? 0, estimated: codexLogs.estimatedCount() } }, sessions: registry.snapshot(), orcaRuns: orca.snapshot().runs, orcaConnection: orca.snapshot().connection, orcaHistory: history.snapshot() }));
    return;
  }
  if (req.method !== "POST" || req.url !== "/event" || !authorized(req.headers.authorization)) {
    res.writeHead(403).end(); return;
  }
  let body = "";
  req.on("data", chunk => { body += chunk; if (body.length > 8192) req.destroy(); });
  req.on("end", () => {
    try {
      const event = JSON.parse(body) as SafeEvent;
      if (!["claude", "codex", "mock"].includes(event.provider) || !kinds.has(event.kind) || !safeId(event.sessionId)) throw Error("invalid event");
      if ([event.threadId, event.turnId, event.agentId, event.parentAgentId, event.eventId].some(value => value !== undefined && !safeId(value))) throw Error("invalid id");
      if (event.agentType !== undefined && !safeName(event.agentType)) throw Error("invalid agent type");
      if (event.confidence !== undefined && !["explicit", "heuristic"].includes(event.confidence)) throw Error("invalid confidence");
      if (event.projectName !== undefined && (typeof event.projectName !== "string" || !/^[\p{L}\p{N}_ .-]{1,80}$/u.test(event.projectName))) throw Error("invalid project");
      if (event.taskTitle !== undefined && (typeof event.taskTitle !== "string" || event.taskTitle.length > 160)) throw Error("invalid task title");
      if (event.planSteps !== undefined && (!Array.isArray(event.planSteps) || event.planSteps.length > 30 ||
        event.planSteps.some(step => typeof step?.step !== "string" || !step.step.trim() || step.step.length > 160 ||
          !["pending", "in_progress", "completed", "failed", "blocked", "skipped"].includes(step.status)))) throw Error("invalid plan");
      accept({ provider: event.provider, sessionId: event.sessionId, kind: event.kind,
        tool: typeof event.tool === "string" ? event.tool.slice(0, 64) : undefined,
        commandKind: ["test", "read", "debug", "other"].includes(event.commandKind ?? "") ? event.commandKind : undefined,
        success: typeof event.success === "boolean" ? event.success : undefined, time: typeof event.time === "number" && Number.isFinite(event.time) ? event.time : undefined,
        eventId: event.eventId, confidence: event.confidence, threadId: event.threadId, turnId: event.turnId,
        agentId: event.agentId, parentAgentId: event.parentAgentId, agentType: event.agentType, projectName: event.projectName,
        taskTitle: event.taskTitle, planSteps: event.planSteps });
      res.writeHead(204).end();
    } catch { res.writeHead(400).end(); }
  });
});

server.on("upgrade", (req, socket) => {
  const origin = req.headers.origin;
  const allowedOrigin = !origin || /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin);
  if (req.url !== "/stream" || !allowedOrigin || !authorized(req.headers.authorization)) {
    socket.write("HTTP/1.1 403 Forbidden\r\nConnection: close\r\n\r\n"); socket.destroy(); return;
  }
  websocket.handleUpgrade(req, socket, Buffer.alloc(0), client => {
    clients.add(client);
    client.on("close", () => clients.delete(client));
    client.send(JSON.stringify({ type: "snapshot", sessions: registry.snapshot(), orcaRuns: orca.snapshot().runs, orcaConnection: orca.snapshot().connection, orcaHistory: history.snapshot() }));
  });
});

server.listen(port, "127.0.0.1", () => console.log(`Agent bridge listening on 127.0.0.1:${port}`));
function shutdown(): void {
  orca.close();
  presence.close();
  codexLogs.close();
  claudeLogs.close();
  registry.close();
  for (const client of clients) client.terminate();
  websocket.close();
  server.close(() => process.exit(0));
}
process.once("SIGINT", shutdown);
process.once("SIGTERM", shutdown);
