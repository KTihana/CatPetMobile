#!/usr/bin/env bash
# Clothes, every age and build:  bash tools/build_clothes.sh knit track ...        one size:  SIZES="adult:std" bash tools/build_clothes.sh knit
cd "$(dirname "$0")/.." && . tools/env.sh
L=""; for i in "$@"; do for z in ${SIZES:-kitten:std kitten:fluff teen:std teen:fluff adult:std adult:fluff}; do L="$L $i:$z"; done; done
trap '"$PY" tools/blender/garment.py fit' EXIT
half() { n=0; for x in $L; do [ $((n % 2)) = $1 ] && echo -n "$x "; n=$((n + 1)); done; }
"$PY" tools/blender/garment.py $(half 0) & p=$!; "$PY" tools/blender/garment.py $(half 1) || exit 1; wait $p || exit 1
"$BLENDER" -b --factory-startup --python tools/blender/blender_export.py -- $(for m in $L; do echo "build/art/${m//:/_}.npz"; done) 2>&1 | grep -E "Error|Trace|line "
"$PY" tools/blender/garment.py paint $(half 0) & p=$!; "$PY" tools/blender/garment.py paint $(half 1) || exit 1; wait $p
