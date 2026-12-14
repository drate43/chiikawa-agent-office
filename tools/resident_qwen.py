"""Rank game-provided actions with one local Qwen forward pass per JSON line."""

import json
import math
from zipfile import BadZipFile
import os
from pathlib import Path
import sys

SYSTEM = (
    "Choose the next action this village resident or visiting creature would most naturally take. "
    "Base the choice on their individual personality, needs and current situation. "
    "Reply only with the single letter of a listed option."
)


def load_encoder(path):
    # Only the installer may fetch files. Never interpret a missing path as a Hub ID.
    os.environ["HF_HUB_OFFLINE"] = "1"
    os.environ["HF_HUB_DISABLE_TELEMETRY"] = "1"
    os.environ["TOKENIZERS_PARALLELISM"] = "false"
    if not path.is_absolute() or not (path / "model.safetensors").is_file():
        raise FileNotFoundError("Expected an installed local model directory")

    import mlx.core as mx
    from mlx_lm import load

    model, tokenizer = load(str(path))
    # Idle residents don't need to hold the temporary buffers of previous requests.
    mx.set_cache_limit(32 * 1024 * 1024)
    letters = [tokenizer.encode(letter, add_special_tokens=False) for letter in "ABCDE"]
    if not all(len(ids) == 1 for ids in letters):
        raise ValueError("Choices must be single tokens")
    # This checkpoint ties its output layer to the token embedding. Project just
    # A–E at the final position, avoiding a [prompt length, 151936] logits array.
    if not model.args.tie_word_embeddings:
        raise ValueError("Expected Qwen3 with tied embeddings")
    choices = model.model.embed_tokens(mx.array([ids[0] for ids in letters]))

    def encode(prompt, count):
        tokens = tokenizer.apply_chat_template(
            [{"role": "system", "content": SYSTEM}, {"role": "user", "content": prompt}],
            tokenize=True,
            add_generation_prompt=True,
            enable_thinking=False,
        )
        if len(tokens) > 1024:
            return None
        hidden = model.model(mx.array([tokens]))[0, -1]
        scores = (choices[:count] @ hidden).tolist()
        return scores, hidden.tolist()

    return encode


# The optional supervised head is shared by eight residents and three passers.
HEAD = Path(__file__).with_name("resident_choices.npz")


def features(hidden, roles, role, prompt):
    import numpy as np
    import re

    x = np.asarray(hidden, dtype=np.float32)
    x /= max(float(np.linalg.norm(x)), 1e-8)
    identity = np.asarray([2.5 if name == role else 0.0 for name in roles], dtype=np.float32)
    needs = re.search(r"Hunger (\d+)%\. Fatigue (\d+)%", prompt)
    health = np.asarray([int(v) / 26 for v in needs.groups()] if needs else [0, 0], dtype=np.float32)
    return np.concatenate([x, identity, health])


def load_ranker(path):
    import numpy as np

    encode = load_encoder(path)
    roles, keys = [], []
    try:
        with np.load(HEAD, allow_pickle=False) as data:
            weights = data["weights"]
            keys = data["actions"].tolist()
            actors = data["roles"].tolist()
            if weights.shape == (1024 + len(actors) + 2, len(keys)) and np.isfinite(weights).all():
                roles = actors
    except (OSError, ValueError, KeyError, BadZipFile, EOFError, TypeError):
        pass

    def rank(prompt, count, role=None, actions=None):
        result = encode(prompt, count)
        if result is None:
            return -1
        scores, hidden = result
        # A letter always denotes a position in this request, never a destination.
        if (role in roles and isinstance(actions, list) and len(actions) == count
                and all(action in keys for action in actions)
                and not (role.startswith("mob/") and ", rain." in prompt)):
            residual = features(hidden, roles, role, prompt) @ weights
            scores = [value + float(residual[keys.index(action)]) for action, value in zip(actions, scores)]
        return scores.index(max(scores)) if all(math.isfinite(v) for v in scores) else -1

    return rank


def respond(line, rank):
    reply = {"seq": -1, "index": -1}
    try:
        request = json.loads(line)
    except (ValueError, RecursionError):
        return reply
    if not isinstance(request, dict) or type(request.get("seq")) is not int:
        return reply
    reply["seq"] = request["seq"]
    count, prompt = request.get("count"), request.get("prompt")
    if type(count) is not int or not 2 <= count <= 5:
        return reply
    if not isinstance(prompt, str) or len(prompt) > 4096 or not prompt.strip():
        return reply
    try:
        if "role" in request and "actions" in request:
            reply["index"] = rank(prompt, count, request["role"], request["actions"])
        else:
            reply["index"] = rank(prompt, count)
    except Exception as error:
        # Keep the pipe alive without logging resident prompts.
        print(f"Resident Qwen request failed ({type(error).__name__})", file=sys.stderr)
    return reply


def main():
    # Keep third-party diagnostics away from the game's stdout protocol.
    output = sys.stdout
    sys.stdout = sys.stderr
    rank = load_ranker(Path(sys.argv[1]))
    if rank("A. Walk\nB. Rest", 2) < 0:
        raise RuntimeError("Qwen warm-up failed")
    print('{"ready":true}', file=output, flush=True)
    for line in sys.stdin:
        reply = respond(line, rank)
        print(json.dumps(reply, separators=(",", ":")), file=output, flush=True)


if __name__ == "__main__":
    main()
