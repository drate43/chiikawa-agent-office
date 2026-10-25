import { spawn } from "node:child_process";
import { createInterface } from "node:readline";
import { codexAdapter } from "./adapters.ts";
import { resolveActivity } from "./activity.ts";
import { send } from "./send.ts";

const args = process.argv.slice(2);
if (!args.length) {
  console.error('Usage: node bridge/codex_run.ts "prompt" [codex exec options]');
  process.exit(2);
}
const child = spawn("codex", ["exec", "--json", "--skip-git-repo-check", ...args], { stdio: ["ignore", "pipe", "ignore"] });
let sessionId = "";
for await (const line of createInterface({ input: child.stdout })) {
  try {
    const raw = JSON.parse(line);
    if (!raw.thread_id && sessionId) raw.thread_id = sessionId;
    const event = codexAdapter(raw);
    if (event) {
      sessionId = event.sessionId;
      await send(event);
      if (resolveActivity(event) !== null) console.log(`${event.provider}:${event.sessionId} ${resolveActivity(event)}`);
    }
  } catch { /* Ignore non-JSON diagnostic lines, not raw content. */ }
}
const code = await new Promise<number>(done => child.on("close", value => done(value ?? 1)));
if (sessionId) await send({ provider: "codex", sessionId, kind: "session_end" });
if (code !== 0) console.error(`Codex CLI exited with status ${code}`);
process.exit(code);
