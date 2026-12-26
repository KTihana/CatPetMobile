#!/usr/bin/env bash
# The seven sheets of the v3 brief. Run it through the queue:  bash tools/heavy.sh bash tools/qa_v3.sh [parts]
cd "$(dirname "$0")/.." && . tools/env.sh; P="${*:-icons blink wearables collectibles join}"
g() { timeout 170 "$GODOT" --path . --resolution $1 -- --save=build/qa_v3 --test=$2 --only=$3 2>&1 | grep -E "SCRIPT ERROR|SHADER ERROR|Parse Error|res://|QA_V3"; }
for p in $P; do case $p in icons) g 1860x2000 qa_icons all;; blink) g 330x250 qa_fit blink;; wearables) g 270x300 qa_v3 wearables;; collectibles) g 300x300 qa_v3 collectibles;; join) g 300x300 qa_v3 join;; esac; done
