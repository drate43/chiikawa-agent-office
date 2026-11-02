import { readFileSync } from "node:fs";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { CodexLogMonitor } from "../bridge/codex_logs.ts";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const port = Number(process.env.CHIIKAWA_BRIDGE_PORT ?? 8765);
const tokenPath = resolve(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? resolve(root, "godot/.agent_bridge_token"));
const token = readFileSync(tokenPath, "utf8").trim();
let pending = Promise.resolve();
const monitor = new CodexLogMonitor(event => {
  // Preserve the order observed in the rollout file. Never forward prompt or tool output.
  pending = pending.then(async () => {
    const response = await fetch(`http://127.0.0.1:${port}/event`, {
      method: "POST",
      headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
      body: JSON.stringify(event),
    });
    if (!response.ok) throw Error(`Bridge rejected Codex event (${response.status})`);
  }).catch(error => console.error(`Codex log forwarding: ${error.message}`));
});
monitor.start();
console.log(`Codex log metadata forwarding to existing Bridge on 127.0.0.1:${port}.`);
for (const signal of ["SIGINT", "SIGTERM"]) process.on(signal, () => { monitor.close(); process.exit(0); });
