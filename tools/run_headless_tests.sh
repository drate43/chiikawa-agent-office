#!/bin/bash
# Headless Godot test runner with tiers and changed-file selection.
# usage: tools/run_headless_tests.sh [all|fast|slow|changed|idle-engine] [-j N] [-r N] [test_name ...]
#   all      every headless test (default)      fast     all minus godot/tests/SLOW_TESTS.txt
#   slow     only SLOW_TESTS.txt                changed  tests that mention a changed/untracked godot/ file
#   idle-engine  character ownership, movement, events, and isolated session fixtures
#   -j N     parallel jobs (default 6; timing-sensitive tests flake above ~6)
#   -r N     repeat each selected test N times (use for known flaky ones)
# A test passes only when godot exits 0 and its log has no error marker, so a bad path or parse error fails.
# Prints list=result=PASS counts; per-test seconds go to ${TMPDIR:-/tmp}/headless_timing.tsv.
set -u
root=$(cd "$(dirname "$0")/.." && pwd)
cd "$root" || exit 2
mode=all; jobs=6; repeat=1; names=()
while [ $# -gt 0 ]; do
  case $1 in
    all|fast|slow|changed|idle-engine) mode=$1 ;;
    -j) jobs=$2; shift ;;
    -r) repeat=$2; shift ;;
    *) names+=("${1%.gd}") ;;
  esac
  shift
done

excluded='_gui|_live|live_gui|real_multi|canon_gui|preview|test_real_agent_flow|test_real_completion|test_large_snapshot_reconnect|test_bridge_token_path|test_sprite_studio_export|build_|postprocess|zz_scratch'
all=$(ls godot/tests/test_*.gd | xargs -n1 basename | sed 's/\.gd$//' | grep -Ev "$excluded")
slow=$(grep -v '^#' godot/tests/SLOW_TESTS.txt 2>/dev/null | grep -v '^$')

if [ ${#names[@]} -gt 0 ]; then
  selected=$(printf '%s\n' "${names[@]}")
elif [ "$mode" = fast ]; then
  selected=$(grep -vxF -f <(echo "$slow") <<<"$all")
elif [ "$mode" = slow ]; then
  selected=$slow
elif [ "$mode" = idle-engine ]; then
  selected=$(printf 'test_idle_%s\n' \
    land_traffic plaza_access_world temporary_role_view p3_world exploration_world \
    field_roam_lifecycle live_world live_reconnect_world live_life_intent_world \
    live_pair_priority live_detail training_excursion_world expanded_world_events \
    event_traffic_world event_traffic_routes world_event_movement_guard)
elif [ "$mode" = changed ]; then
  selected=""
  while IFS= read -r file; do
    case $file in godot/*) ;; *) continue ;; esac
    base=$(basename "${file%.*}")
    hits=$(grep -lF "$base" godot/tests/test_*.gd 2>/dev/null | xargs -n1 basename 2>/dev/null | sed 's/\.gd$//')
    [ -z "$hits" ] && echo "no test mentions $file" >&2
    selected+=$'\n'"$hits"
  done < <({ git diff --name-only HEAD; git ls-files -o --exclude-standard; } | sort -u)
  selected=$(grep -vxF '' <<<"$selected" | sort -u | grep -xF -f <(echo "$all"))
else
  selected=$all
fi
[ -z "$selected" ] && { echo "no tests selected"; exit 0; }

timing=${TMPDIR:-/tmp}/headless_timing.tsv
export timing
run_one() {
  local n=$1 port=$((19600 + RANDOM % 300)) t0 log engine_log
  log=$(mktemp "${TMPDIR:-/tmp}/ht_${1}_XXXXXX")  # unique per run so parallel runs and other sessions never share a log
  engine_log="$log.engine"
  local command=(godot --headless --path godot --fixed-fps 60 --log-file "$engine_log" --script "res://tests/$n.gd")
  # The wrapper provisions the bridge and feeds the fixture while Godot runs.
  if [ "$n" = test_idle_provider_ingestion_e2e ]; then
    command=(node tools/test_idle_provider_ingestion_e2e.mjs)
  fi
  t0=$(date +%s)
  if CHIIKAWA_BRIDGE_PORT=$port perl -e 'alarm 400; exec @ARGV' "${command[@]}" >"$log" 2>&1 \
     && ! grep -q "SCRIPT ERROR\|FAIL\|Can't load script\|Resource file not found\|Parse Error" "$log"; then echo "PASS $n"; else echo "FAIL $n"; fi
  printf '%s\t%s\n' "$(( $(date +%s) - t0 ))" "$n" >> "$timing"
  grep -q "FAIL\|SCRIPT ERROR\|Parse Error" "$log" && cp "$log" "${TMPDIR:-/tmp}/ht_last_fail_$n.log"  # keep only failing logs
  rm -f "$log" "$engine_log"
}
export -f run_one

list=$(for _ in $(seq "$repeat"); do echo "$selected"; done)
results=$(echo "$list" | xargs -P "$jobs" -I{} bash -c 'run_one {}')
total=$(echo "$list" | grep -c .)
echo "$results" | grep -v '^PASS' | sort | uniq -c
result_count=$(echo "$results" | grep -c .)
pass_count=$(echo "$results" | grep -c '^PASS')
echo "list=$total result=$result_count PASS=$pass_count"
if [ "$result_count" -ne "$total" ] || [ "$pass_count" -ne "$total" ]; then
  exit 1
fi
