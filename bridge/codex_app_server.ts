import { spawn } from "node:child_process";
import { createInterface } from "node:readline";
import { codexAdapter } from "./adapters.ts";
import { resolveActivity } from "./activity.ts";
import { send } from "./send.ts";

const interactive = process.argv[2] === "--interactive";
const prompt = process.argv.slice(interactive ? 3 : 2).join(" ");
if (!prompt) {
  console.error('Usage: node bridge/codex_app_server.ts --list | [--interactive] "read-only task"');
  process.exit(2);
}
const child = spawn("codex", ["app-server", "--stdio"], { stdio: ["pipe", "pipe", "pipe"] });
// Keep the managed thread subscribed between turns; EOF ends only this process.
const input = interactive ? createInterface({ input: process.stdin }) : undefined;
child.stderr.resume();
let nextId = 1;
let threadId = "";
let finishTurn: ((status: string) => void) | undefined;
const pending = new Map<number, { resolve: (value: any) => void; reject: (reason: Error) => void }>();

function rpc(method: string, params?: object): Promise<any> {
  const id = nextId++;
  return new Promise((resolve, reject) => {
    pending.set(id, { resolve, reject });
    child.stdin.write(JSON.stringify({ id, method, params }) + "\n");
  });
}

const reader = (async () => {
  for await (const line of createInterface({ input: child.stdout })) {
    let message: any;
    try { message = JSON.parse(line); } catch { continue; }
    if (typeof message.id === "number" && pending.has(message.id)) {
      const call = pending.get(message.id)!;
      pending.delete(message.id);
      if (message.error) call.reject(new Error(String(message.error.message ?? "App Server request failed")));
      else call.resolve(message.result);
      continue;
    }
    if (typeof message.method !== "string" || prompt === "--list") continue;
    const event = codexAdapter(message);
    if (event) {
      await send(event);
      const activity = resolveActivity(event);
      console.log(JSON.stringify({ observedAt: event.time, method: message.method, threadId: event.threadId,
        kind: event.kind, activity, status: message.params?.status?.type }));
    }
    if (message.method === "turn/completed") finishTurn?.(String(message.params?.turn?.status ?? "unknown"));
  }
  for (const call of pending.values()) call.reject(new Error("App Server disconnected"));
  finishTurn?.("disconnected");
})();

try {
  await rpc("initialize", { clientInfo: { name: "chiikawa_agent_office", title: "Chiikawa Agent Office", version: "0.1.0" } });
  child.stdin.write(JSON.stringify({ method: "initialized", params: {} }) + "\n");
  if (prompt === "--list") {
    const result = await rpc("thread/list", { cwd: process.cwd(), limit: 20, sortKey: "updated_at", sortDirection: "desc" });
    console.log(JSON.stringify((result.data ?? []).map((thread: any) => ({ id: thread.id, status: thread.status?.type }))));
  } else {
    const result = await rpc("thread/start", { cwd: process.cwd(), approvalPolicy: "never", sandbox: "read-only" });
    threadId = String(result.thread?.id ?? "");
    if (!threadId) throw Error("App Server did not return a thread ID");
    console.log(`Managed Codex thread: ${threadId}`);
    async function turn(text: string): Promise<void> {
      const done = new Promise<string>(resolve => { finishTurn = resolve; });
      await rpc("turn/start", { threadId, input: [{ type: "text", text }], cwd: process.cwd(),
        approvalPolicy: "never", sandboxPolicy: { type: "readOnly" } });
      const status = await done;
      console.log(`Managed Codex turn: ${status}`);
      if (status !== "completed") process.exitCode = 1;
    }
    await turn(prompt);
    if (input) {
      console.log("Managed Codex ready: send a line for another read-only turn; EOF closes the session");
      for await (const line of input) if (line.trim()) await turn(line);
    }
    await send({ provider: "codex", sessionId: threadId, threadId, kind: "session_end" });
  }
} catch (error) {
  console.error(`App Server: ${error instanceof Error ? error.message : "unknown error"}`);
  process.exitCode = 1;
} finally {
  input?.close();
  child.kill();
  await reader;
}
