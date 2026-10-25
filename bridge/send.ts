import { readFileSync } from "node:fs";
import { fileURLToPath } from "node:url";
import { resolve } from "node:path";
import type { SafeEvent } from "./activity.ts";

export async function send(event: SafeEvent): Promise<void> {
  try {
    const token = readFileSync(resolve(process.env.CHIIKAWA_BRIDGE_TOKEN_PATH ?? resolve(fileURLToPath(new URL("..", import.meta.url)), "godot/.agent_bridge_token")), "utf8").trim();
    await fetch(`http://127.0.0.1:${process.env.CHIIKAWA_BRIDGE_PORT ?? 8765}/event`, {
      method: "POST", headers: { authorization: `Bearer ${token}`, "content-type": "application/json" },
      body: JSON.stringify(event), signal: AbortSignal.timeout(800),
    });
  } catch { /* An unavailable bridge must never stop an agent tool. */ }
}
