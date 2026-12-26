#!/usr/bin/env bash
# Queue for heavy work: one job at a time, enforced by tools/gate.py.
#   bash tools/heavy.sh <command...>          Blender builds, windowed Godot runs
#   bash tools/heavy.sh import                the Godot import
#   bash tools/heavy.sh light <command...>    small Python previews (a second, separate slot)
cd "$(dirname "$0")/.." && . tools/env.sh && export BLENDER GODOT PY CATPET_BASH="$(cygpath -w "$BASH" 2>/dev/null || echo "$BASH")" && exec "$PY" tools/gate.py "$@"
