import { existsSync, mkdirSync, readFileSync, renameSync, writeFileSync } from "node:fs";
import { join, resolve } from "node:path";
import { fileURLToPath } from "node:url";

const EVENTS = ["SessionStart", "SessionEnd", "PreToolUse", "PostToolUse", "PostToolUseFailure",
  "PermissionRequest", "SubagentStart", "SubagentStop", "Stop"];
const SCRIPT = "${CLAUDE_PROJECT_DIR}/bridge/claude_hook.ts";
const handler = { type: "command", command: "node", args: [SCRIPT], onFailure: "continue" };

function isOurs(group: any): boolean {
  return Array.isArray(group?.hooks) && group.hooks.some((hook: any) => hook?.command === "node" && hook?.args?.[0] === SCRIPT);
}

export function updateClaudeHooks(settings: Record<string, any>, action: "install" | "remove"): Record<string, any> {
  const hooks = { ...(settings.hooks ?? {}) };
  for (const event of EVENTS) {
    const groups = Array.isArray(hooks[event]) ? [...hooks[event]] : [];
    if (action === "install" && !groups.some(isOurs)) groups.push({ hooks: [handler] });
    if (action === "remove") hooks[event] = groups.map(group =>
      isOurs(group) ? { ...group, hooks: group.hooks.filter((hook: any) => !(hook?.command === "node" && hook?.args?.[0] === SCRIPT)) } : group
    ).filter(group => !Array.isArray(group.hooks) || group.hooks.length > 0);
    else hooks[event] = groups;
    if (action === "remove" && hooks[event].length === 0) delete hooks[event];
  }
  return { ...settings, hooks };
}

if (process.argv[1] && resolve(process.argv[1]) === fileURLToPath(import.meta.url)) {
  const action = process.argv[2];
  if (action !== "install" && action !== "remove") {
    console.error("Usage: node bridge/claude_hooks.ts install|remove [project-root]");
    process.exit(2);
  }
  const dir = join(resolve(process.argv[3] ?? process.cwd()), ".claude");
  const path = join(dir, "settings.json");
  const current = existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : {};
  const next = updateClaudeHooks(current, action);
  if (JSON.stringify(next) !== JSON.stringify(current)) {
    mkdirSync(dir, { recursive: true });
    const temporary = path + ".tmp";
    writeFileSync(temporary, JSON.stringify(next, null, 2) + "\n");
    renameSync(temporary, path);
  }
  console.log(`Claude hooks ${action}: ${path}`);
}
