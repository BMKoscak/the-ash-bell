#!/usr/bin/env bash
# bake_anims.sh [project dir] : headless; writes assets/anim/baked/*.res in this repo.
D="$(cd "$(dirname "$0")/.." && pwd -W 2>/dev/null || pwd)"; mkdir -p "$D/assets/anim/baked"
ASHBELL_BAKE="$D/assets/anim/baked" "${GODOT:-$HOME/Desktop/Godot_v4.8-stable_win64.exe}" --headless --audio-driver Dummy --path "${1:-$D}" res://tools/bake_anims.tscn 2>&1 | grep -E "BAKED|SCRIPT ERROR|Parse" -A1 | head -20
