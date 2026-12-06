#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
project=games/cardboard-rider
test_dir=$(mktemp -d)
trap 'find "$test_dir" -depth -delete' EXIT
export XDG_DATA_HOME="$test_dir/data" XDG_CONFIG_HOME="$test_dir/config" XDG_CACHE_HOME="$test_dir/cache"
engine=${GODOT_BIN:-godot}

run_test() {
  local name=$1
  shift
  if ! "$engine" --headless --fixed-fps 60 --path "$project" --quit-after 20000 "$@" > "$test_dir/$name.log" 2>&1; then
    cat "$test_dir/$name.log"
    return 1
  fi
  grep -E 'TEST SUMMARY' "$test_dir/$name.log"
  if grep -qE '^(SCRIPT ERROR|TEST FAIL)' "$test_dir/$name.log"; then
    cat "$test_dir/$name.log"
    return 1
  fi
  grep -qE 'TEST SUMMARY failures=0$' "$test_dir/$name.log"
}

KARDUS_TEST=1 run_test tutorial
for suite in campaign recovery loot element portal blue_fox dragon light boss_combat; do
  run_test "$suite" --script "res://tests/${suite}_smoke.gd"
done
KARDUS_TOUCH=1 run_test skill-progression --script res://tests/skill_progression_smoke.gd
KARDUS_TOUCH=1 run_test super-game --script res://tests/super_game_smoke.gd
