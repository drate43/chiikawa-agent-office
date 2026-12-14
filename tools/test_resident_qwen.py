"""Exercise the real offline worker with synthetic residents and a single pipe."""

import json
from pathlib import Path
import subprocess
import sys
from time import perf_counter


def main():
    worker = Path(__file__).with_name("resident_qwen.py")
    model = Path(sys.prefix).parent / "model"
    start = perf_counter()
    with subprocess.Popen(
        [sys.executable, "-u", str(worker), str(model)],
        stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True,
    ) as proc:
        assert json.loads(proc.stdout.readline()) == {"ready": True}
        print(f"Ready in {perf_counter() - start:.2f}s")

        def check(line, seq, expected):
            start = perf_counter()
            proc.stdin.write(line + "\n")
            proc.stdin.flush()
            reply = json.loads(proc.stdout.readline())
            assert reply == {"seq": seq, "index": expected}, reply
            print(f"seq={seq}, index={reply['index']}, {(perf_counter() - start) * 1000:.1f} ms")

        # Same scene, same candidates, different preference.
        choices = "\nA. Dance with a crowd.\nB. Read quietly in the library.\nC. Run a race."
        bookworm = "Prefers quiet solitude and loves books."
        dancer = "Loves dancing for a cheering crowd."
        runner = "Loves sprinting and hopes to win the race."
        for seq, (trait, expected) in enumerate(
            [(bookworm, 1), (dancer, 0), (runner, 2), (bookworm, 1)], start=1
        ):
            check(json.dumps({"seq": seq, "prompt": trait + choices, "count": 3}), seq, expected)

        check("malformed", -1, -1)
        for seq, count in [(5, 1), (6, 6), (7, True)]:
            check(json.dumps({"seq": seq, "prompt": bookworm + choices, "count": count}), seq, -1)
        for seq, count in [(8, 2), (9, 4), (10, 5)]:
            options = choices.splitlines()[1:] + ["D. Paint a fence.", "E. Go fishing."]
            prompt = "\n".join([bookworm] + options[:count])
            check(json.dumps({"seq": seq, "prompt": prompt, "count": count}), seq, 1)
        proc.stdin.close()
        assert proc.wait(timeout=10) == 0


if __name__ == "__main__":
    main()
