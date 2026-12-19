#!/usr/bin/env bash
# Full muted regression: every chapter and system test, one after another.
# Usage: tools/regress.sh <out_root>
G=~/Desktop/Godot_v4.8-stable_win64.exe
O="${1:?out root}"
run() { local name=$1; shift; mkdir -p "$O/$name"; echo "===== $name"; timeout 700 "$G" --audio-driver Dummy --path . "$@" 2>&1 | grep -vE "^Godot|^$|leaked|Leaked|BUG|Vulkan|OpenGL|PagedAllocator|never freed|still in use|deprecated|remapped|GDScript backtrace|^ +\[[0-9]\]"; }
run flow res://tools/capture_flow.tscn -- "$O/flow"
run action1 res://tools/capture_action.tscn -- "$O/action1" 1
run action2 res://tools/capture_action.tscn -- "$O/action2" 2
run siege res://tools/capture_siege.tscn -- "$O/siege"
run reveal1 res://tools/capture_reveal.tscn -- "$O/reveal1" 1
run reveal2 res://tools/capture_reveal.tscn -- "$O/reveal2" 2
run ch3 res://tools/capture_ch3.tscn -- "$O/ch3" 0
run ch4 res://tools/capture_ch4.tscn -- "$O/ch4" 0
run ch5 res://tools/capture_ch5.tscn -- "$O/ch5" 0
run ch6 res://tools/capture_ch6.tscn -- "$O/ch6" 0
run spirits res://tools/test_spirits.tscn -- "$O/spirits"
run jobs res://tools/test_jobs.tscn -- "$O/jobs"
run discovery res://tools/test_discovery.tscn -- "$O/discovery"
run horse res://tools/test_horse.tscn -- "$O/horse"
echo "===== DONE"
