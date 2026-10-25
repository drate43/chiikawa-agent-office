import { claudeAdapter } from "./adapters.ts";
import { send } from "./send.ts";

let input = "";
for await (const chunk of process.stdin) {
  input += chunk;
  if (input.length > 1_000_000) process.exit(0);
}
try {
  const event = claudeAdapter(JSON.parse(input));
  if (event) await send(event);
} catch { /* Hook output remains empty and Claude continues. */ }
