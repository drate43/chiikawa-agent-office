import { readFile } from "node:fs/promises";
import { resolve } from "node:path";
import { fileURLToPath } from "node:url";
import { ClaudeLogMonitor } from "../bridge/claude_logs.ts";

const root = resolve(fileURLToPath(new URL("..", import.meta.url)));
const port = Number(process.env.CHIIKAWA_BRIDGE_PORT ?? 8765);
const tokenPath = resolve(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? resolve(root, "godot/.agent_bridge_token"));
const token = (await readFile(tokenPath, "utf8")).trim();
const monitor = new ClaudeLogMonitor(event => {
  void fetch(`http://127.0.0.1:${port}/event`, { method: "POST", headers: {
    authorization: `Bearer ${token}`, "content-type": "application/json"
  }, body: JSON.stringify(event) }).catch(() => undefined);
});
monitor.start();
console.log("Forwarding Claude session activity metadata to the authenticated Bridge.");
for (const signal of ["SIGINT", "SIGTERM", "SIGHUP"] as const)
  process.on(signal, () => { monitor.close(); process.exit(0); });
