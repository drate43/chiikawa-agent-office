import { execFileSync } from "node:child_process";
import { readFileSync, readdirSync, realpathSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";

// waiting: the registration names something it waits for (waitingFor). Only its presence is kept, never the text.
export type Registration = { pid: number; sessionId: string; cwd: string; status: "idle" | "busy"; waiting: boolean };
type Run = (command: string, args: string[]) => string;
const ID = /^[\w.:-]{1,160}$/;
const ROLLOUT = /\/rollout-[^/]*\.jsonl$/;

// Claude Code settings folders: default, CLAUDE_CONFIG_DIR, and each Orca profile home.
export function claudeConfigDirs(): string[] {
  const dirs = [join(homedir(), ".claude")];
  if (process.env.CLAUDE_CONFIG_DIR) dirs.push(process.env.CLAUDE_CONFIG_DIR);
  const profiles = join(homedir(), "Library", "Application Support", "orca", "claude-profiles");
  try { for (const name of readdirSync(profiles)) dirs.push(join(profiles, name, "home")); } catch { /* Orca not installed */ }
  return [...new Set(dirs)];
}

const defaultRun: Run = (command, args) =>
  execFileSync(command, args, { encoding: "utf8", timeout: 2000, stdio: ["ignore", "pipe", "ignore"], maxBuffer: 4 * 1024 * 1024 });

// ps prints local time; the registration file stores the same instant as a UTC string.
function sameStart(procStart: string, lstart: string): boolean {
  const registered = Date.parse(`${procStart} UTC`);
  return Number.isFinite(registered) && Math.abs(registered - Date.parse(lstart.trim())) <= 2000;
}

// Which sessions are open right now. A field stays undefined when its source cannot be read,
// so the log monitors fall back to their time windows. Only ids, cwd, status and file paths are read.
export class SessionPresence {
  claude: Map<string, Registration> | undefined;
  codex: Set<string> | undefined;
  private sessionDirs: string[];
  private run: Run;
  private timer: NodeJS.Timeout | undefined;
  private lastByPid = new Map<number, Registration>();
  private startVerdicts = new Map<string, boolean>();

  constructor(sessionDirs: string[] = claudeConfigDirs().map(dir => join(dir, "sessions")), run: Run = defaultRun) {
    this.sessionDirs = sessionDirs;
    this.run = run;
  }

  start(): void { this.poll(); this.timer = setInterval(() => this.poll(), 2000); }
  close(): void { if (this.timer) clearInterval(this.timer); }

  poll(): void {
    try { this.claude = this.readClaude(); } catch (error) { this.claude = undefined; console.error("presence: claude", (error as Error).message); }
    try { this.codex = this.readCodex(); } catch (error) { this.codex = undefined; console.error("presence: codex", (error as Error).message); }
  }

  private alive(pid: number): boolean {
    try { process.kill(pid, 0); return true; } catch (error) { return (error as NodeJS.ErrnoException).code === "EPERM"; }
  }

  // pid reuse: a first-seen pid must have started when the registration says it did.
  private sameProcess(pid: number, procStart: string): boolean {
    const key = `${pid}:${procStart}`;
    const known = this.startVerdicts.get(key);
    if (known !== undefined) return known;
    let lstart: string;
    try { lstart = this.run("ps", ["-o", "lstart=", "-p", String(pid)]); } catch { return false; }
    const verdict = sameStart(procStart, lstart);
    this.startVerdicts.set(key, verdict);
    return verdict;
  }

  private readClaude(): Map<string, Registration> {
    const found = new Map<string, Registration>();
    const seen = new Map<number, Registration>();
    let readable = 0;
    for (const dir of this.sessionDirs) {
      let names: string[];
      try { names = readdirSync(dir); readable += 1; } catch { continue; }
      for (const name of names) {
        const pid = Number(name.match(/^(\d+)\.json$/)?.[1]);
        if (!pid) continue;
        let registration: Registration | undefined;
        let procStart = "";
        try {
          const data = JSON.parse(readFileSync(join(dir, name), "utf8"));
          if (data.pid !== pid || !ID.test(data.sessionId) || typeof data.procStart !== "string") throw Error("shape");
          procStart = data.procStart;
          registration = { pid, sessionId: data.sessionId, cwd: typeof data.cwd === "string" ? data.cwd : "",
            status: data.status === "busy" ? "busy" : "idle", waiting: typeof data.waitingFor === "string" };
        } catch {
          // The file is rewritten on every status change, so a torn read keeps the last good value.
          registration = this.lastByPid.get(pid);
          procStart = registration ? "known" : "";
        }
        if (!registration || !this.alive(pid)) continue;
        if (procStart !== "known" && !this.sameProcess(pid, procStart)) continue;
        seen.set(pid, registration);
        found.set(registration.sessionId, registration);
      }
    }
    if (!readable) throw Error("no sessions folder");
    this.lastByPid = seen;
    return found;
  }

  // Codex CLI keeps its rollout open while running. Paths only; contents are never opened.
  private readCodex(): Set<string> {
    let pids: string[];
    try { pids = this.run("pgrep", ["-x", "codex"]).split("\n").filter(line => /^\d+$/.test(line)); } catch (error) {
      if ((error as { status?: number }).status === 1) return new Set(); // pgrep: no match
      throw error;
    }
    const paths = new Set<string>();
    let failed = 0;
    for (const pid of pids) {
      try {
        for (const line of this.run("lsof", ["-p", pid, "-Fn"]).split("\n")) {
          if (!line.startsWith("n") || !ROLLOUT.test(line)) continue;
          try { paths.add(realpathSync(line.slice(1))); } catch { /* rollout already removed */ }
        }
      } catch { failed += 1; }
    }
    if (pids.length && failed === pids.length) throw Error("lsof failed");
    return paths;
  }
}
