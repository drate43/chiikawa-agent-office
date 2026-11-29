"""Run the real Claude hook, Bridge and Godot with an isolated synthetic session."""
import json
import os
from pathlib import Path
import signal
import socket
import subprocess
import tempfile
import time
from urllib.request import Request, urlopen


ROOT = Path(__file__).resolve().parent.parent


def run():
    with tempfile.TemporaryDirectory(prefix="idle-relationship-") as temp:
        fixture = Path(temp)
        with socket.socket() as listener:
            listener.bind(("127.0.0.1", 0))
            port = listener.getsockname()[1]
        orca = fixture / "orca"
        orca.write_text("#!/bin/sh\nprintf '%s\\n' '{\"ok\":true,\"result\":{\"runs\":[]}}'\n")
        orca.chmod(0o700)
        env = dict(os.environ, CHIIKAWA_RELATIONSHIP_BRIDGE="1",
                   CHIIKAWA_CODEX_LOGS="0", CHIIKAWA_CLAUDE_LOGS="0",
                   CHIIKAWA_ORCA_PROJECT_PATH=temp, CHIIKAWA_ORCA_HISTORY_PATH=str(fixture / "history.json"),
                   CHIIKAWA_BRIDGE_TOKEN_PATH=str(fixture / "token"), CHIIKAWA_BRIDGE_PORT=str(port),
                   PATH=temp + os.pathsep + os.environ["PATH"])
        with (fixture / "bridge.log").open("w") as log:
            bridge = subprocess.Popen(["node", "bridge/server.ts"], cwd=ROOT, env=env, stdout=log, stderr=log)
        game = None
        try:
            for _ in range(100):
                if "Agent bridge listening" in (fixture / "bridge.log").read_text():
                    break
                if bridge.poll() is not None:
                    raise RuntimeError("Bridge exited during startup")
                time.sleep(0.05)
            else:
                raise RuntimeError("Bridge startup timeout")
            project = env.get("CHIIKAWA_RELATIONSHIP_PROJECT", str(ROOT / "godot"))
            game = subprocess.Popen([env.get("CHIIKAWA_GODOT_BIN", "godot"), "--headless", "--path", project,
                                     "--log-file", str(fixture / "godot.log"), "--script",
                                     "res://tests/test_idle_resident_relationships.gd"], cwd=ROOT,
                                    env=env, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
            for line in game.stdout:
                print(line, end="", flush=True)
                if line.startswith("RELATIONSHIP HOOK "):
                    event = {"session_id": "relationship-test", "hook_event_name": line.split()[-1],
                             "cwd": temp, "tool_name": "Edit", "tool_use_id": "relationship-edit"}
                    subprocess.run(["node", "bridge/claude_hook.ts"], cwd=ROOT, env=env, check=True,
                                   input=json.dumps(event), text=True, timeout=10)
            if game.wait() != 0:
                raise RuntimeError("Godot relationship test failed")
            request = Request(f"http://127.0.0.1:{port}/status", headers={
                "Authorization": "Bearer " + (fixture / "token").read_text().strip()})
            with urlopen(request, timeout=5) as response:
                counts = json.load(response)["receivedKinds"]
            if counts != {"tool_started": 1, "turn_completed": 1}:
                raise RuntimeError(f"Unexpected Bridge receipts {counts}")
            print("RELATIONSHIP BRIDGE PASS", counts)
        finally:
            for child in (game, bridge):
                if child and child.poll() is None:
                    child.terminate()
                    try:
                        child.wait(timeout=5)
                    except subprocess.TimeoutExpired:
                        child.kill()
                        child.wait()


def timeout(signum, frame):
    raise TimeoutError("Relationship integration timeout")


if __name__ == "__main__":
    signal.signal(signal.SIGALRM, timeout)
    signal.alarm(75)
    run()
