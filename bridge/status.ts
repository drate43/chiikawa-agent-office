import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { resolve } from "node:path";

try {
  const token = readFileSync(resolve(fileURLToPath(new URL("..", import.meta.url)), "godot/.agent_bridge_token"), "utf8").trim();
  const response = await fetch(`http://127.0.0.1:${process.env.CHIIKAWA_BRIDGE_PORT ?? 8765}/status`, { headers: { authorization: `Bearer ${token}` } });
  if (!response.ok) throw Error(`HTTP ${response.status}`);
  console.log(JSON.stringify(await response.json(), null, 2));
} catch { console.error("Bridge unavailable"); process.exitCode = 1; }
