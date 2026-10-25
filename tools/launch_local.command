#!/bin/bash
cd "$(dirname "$0")/.." || exit 1
exec "${CHIIKAWA_NODE_BIN:-node}" tools/launch_local.mjs "$@"
