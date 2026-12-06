#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
project=games/cardboard-rider
test_dir=$(mktemp -d)
trap 'find "$test_dir" -depth -delete' EXIT
export XDG_DATA_HOME="$test_dir/data" XDG_CONFIG_HOME="$test_dir/config" XDG_CACHE_HOME="$test_dir/cache"
engine=${GODOT_BIN:-godot}
"$engine" --headless --path "$project" --script res://tests/routes_test.gd
KARDUS_TEST=1 "$engine" --headless --path "$project" --quit-after 650 > "$test_dir/route.log" 2>&1
cat "$test_dir/route.log"
if grep -q "^SCRIPT ERROR" "$test_dir/route.log"; then exit 1; fi
grep -q '^TEST SUMMARY failures=0$' "$test_dir/route.log"
"$engine" --headless --path "$project" --resolution 1280x720 --quit-after 650 --script res://tests/controls_test.gd > "$test_dir/controls.log" 2>&1
cat "$test_dir/controls.log"
grep -q "^TEST PASS last route stays complete after reload$" "$test_dir/controls.log"
if grep -q "^SCRIPT ERROR" "$test_dir/controls.log"; then exit 1; fi
