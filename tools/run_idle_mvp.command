#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
exec "${CHIIKAWA_NODE_BIN:-node}" tools/launch_local.mjs "$@" res://scenes/idle_village.tscn
