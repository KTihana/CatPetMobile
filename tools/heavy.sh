#!/usr/bin/env bash
# Queue for heavy work, so this PC never runs more than two heavy jobs at once.
#   bash tools/heavy.sh <command...>      one of two slots (Blender builds, windowed Godot runs)
#   bash tools/heavy.sh import            the Godot import, alone (it rewrites the shared cache)
cd "$(dirname "$0")/.." && . tools/env.sh; export BLENDER; mkdir -p build/locks
take() { while ! mkdir "build/locks/$1" 2>/dev/null; do for l in build/locks/*; do [ -d "$l" ] && [ -f "$l/pid" ] && ! kill -0 "$(cat "$l/pid")" 2>/dev/null && rm -rf "$l"; done; sleep 0.7; [ -n "$2" ] && return 1; done; echo $$ > "build/locks/$1/pid"; HELD="$HELD build/locks/$1"; }
trap 'rm -rf $HELD' EXIT
if [ "$1" = import ]; then
  take import; take a; take b
  timeout 150 "$GODOT" --headless --path . --import 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|Failed" | head -8
else
  while [ -f build/locks/import/pid ] && kill -0 "$(cat build/locks/import/pid 2>/dev/null)" 2>/dev/null; do sleep 1; done    # an import that is waiting goes first
  while :; do take a try && break; take b try && break; done
  "$@"
fi
