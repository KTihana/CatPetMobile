#!/bin/bash
# tools/shot.sh "plan" [WxH] [save folder]: play a plan and report errors
. tools/env.sh
[ -n "$IMP" ] && "$GODOT" --headless --import 2>&1 | grep -iE "error|res://src" | head -20
timeout ${T:-120} "$GODOT" --path . --resolution ${2:-540x960} -- --save=${3:-build/t} --test=shot --plan="$1" 2>&1 | grep -vE "^Godot|^OpenGL|^$|WASAPI" | sort | uniq -c | sort -rn | head -${N:-30}
