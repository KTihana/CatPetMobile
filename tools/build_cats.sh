#!/usr/bin/env bash
# Clay -> .glb -> painted coats.   bash tools/build_cats.sh "adult:std:0 adult:fluff:4"    (stage:mesh:cat). Two at a time: this needs memory.
cd "$(dirname "$0")/.." && . tools/env.sh
M=$(for a in $1; do echo "${a%:*}"; done | sort -u)
echo "$M" | xargs -P 2 -I{} "$PY" tools/blender/cat_build.py {} || exit 1
"$BLENDER" -b --factory-startup --python tools/blender/blender_export.py -- $(for m in $M; do echo "build/art/cat_${m/:/_}.npz"; done) 2>&1 | grep -E "EXPORTED|Error|Trace"
[ "$2" = mesh ] || echo $1 | tr ' ' '\n' | xargs -P 2 -I{} "$PY" tools/paint_cats.py {}
