#!/usr/bin/env bash
set -euo pipefail
project=$1
output=$2
mkdir -p "$(dirname "$output")"
export XDG_DATA_HOME="$project/.godot/build-data"
export XDG_CONFIG_HOME="$project/.godot/build-config"
export XDG_CACHE_HOME="$project/.godot/build-cache"
engine=${GODOT_BIN:-godot}
"$engine" --headless --path "$project" --editor --import
"$engine" --headless --path "$project" --export-pack "Cardboard Rider" "$output"
