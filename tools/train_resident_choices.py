"""Fit a masked choice layer on frozen local Qwen features. No logs or network.

godot --headless --path godot --script "$PWD/tools/resident_examples.gd" -- /tmp/examples.jsonl
<resident-qwen>/venv/bin/python tools/train_resident_choices.py <resident-qwen>/model /tmp/examples.jsonl
"""
import json
from pathlib import Path
import sys

import numpy as np
from resident_qwen import load_encoder, features, HEAD


def train(path, examples):
    samples = [json.loads(line) for line in examples.read_text().splitlines()]
    roles = sorted({entry["role"] for entry in samples})
    actions = sorted({a for entry in samples for a in entry["actions"]})
    train_mask = np.array([item["split"] == "train" for item in samples])
    encode = load_encoder(path)
    inputs = []
    offsets = np.full((len(samples), len(actions)), -1e6, dtype=np.float32)
    target = np.zeros_like(offsets)
    for i, item in enumerate(samples):
        valid = [actions.index(key) for key in item["actions"]]
        scores, hidden = encode(item["prompt"], len(valid))
        offsets[i, valid] = scores
        inputs.append(features(hidden, roles, item["role"], item["prompt"]))
        target[i, actions.index(item["answer"])] = 1
        if (i + 1) % 100 == 0:
            print("encoded", i + 1, flush=True)
    x = np.stack(inputs)
    expected = target.argmax(1)
    # Train only the residual weights. Ineligible actions have zero gradient.
    weights = np.zeros((x.shape[1], len(actions)), dtype=np.float32)
    for _ in range(240):
        error = offsets + x @ weights
        error = np.exp(error - error.max(1, keepdims=True))
        error /= error.sum(1, keepdims=True)
        error[train_mask] -= target[train_mask]
        error[~train_mask] = 0
        weights -= 1.8 * (x.T @ error / train_mask.sum() + .001 * weights)
    predicted = (offsets + x @ weights).argmax(1)
    for role in roles + ["all"]:
        test = ~train_mask & np.array([role == "all" or row["role"] == role for row in samples])
        print(role, "held out", int(test.sum()), "base", int((offsets.argmax(1)[test] == expected[test]).sum()),
              "trained", int((predicted[test] == expected[test]).sum()))
    if not np.isfinite(weights).all():
        raise ValueError("non-finite adapter")
    np.savez_compressed(HEAD, weights=weights, roles=roles, actions=actions)


if __name__ == "__main__":
    train(Path(sys.argv[1]), Path(sys.argv[2]))
