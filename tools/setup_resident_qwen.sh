#!/bin/bash
# Apple Silicon. Install once; the game loads the local snapshot entirely offline.
set -euo pipefail

base="$HOME/Library/Application Support/ChiikawaAgentOffice/resident-qwen"
python="$base/venv/bin/python"
if [[ "$(uname -s)-$(uname -m)" != "Darwin-arm64" ]]; then
    echo "Resident Qwen requires Apple Silicon." >&2
    exit 1
fi

mkdir -p "$base"
if [[ ! -x "$python" ]]; then
    uv venv --python 3.12 "$base/venv"
fi
uv pip install --python "$python" \
    'mlx-lm==0.32.2' 'mlx==0.32.5' 'transformers==5.27.1' 'huggingface-hub==2.7.0'
HF_HUB_DISABLE_IMPLICIT_TOKEN=1 HF_HUB_DISABLE_TELEMETRY=1 "$python" - "$base/model" <<'PY'
from hashlib import file_digest
from pathlib import Path
import sys

from huggingface_hub import snapshot_download

snapshot = snapshot_download(
    "mlx-community/Qwen3-0.6B-4bit",
    revision="73e3e38d981303bc594367cd910ea6eb48349da8",
    local_dir=sys.argv[1],
    allow_patterns=["*.json", "*.txt", "model.safetensors"],
    token=False,
)
with (Path(snapshot) / "model.safetensors").open("rb") as weights:
    if file_digest(weights, "sha256").hexdigest() != "392e8d466d56100ada00eb82031fb854297fc9e389b7d303eba3af114e87bce2":
        raise SystemExit("Qwen weight checksum mismatch")
PY
"$python" -u "$(dirname "$0")/resident_qwen.py" "$base/model" </dev/null
