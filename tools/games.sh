#!/bin/bash
# tools/games.sh "tower slope" [secs]: bots play the named games; one picture each
P="do:State.hatch(1);do:State.cat().set('grown',2);"; L=""
for g in $1; do P="$P;go:game:$g;do:scr.set('auto',true);wait:${2:-5};shot:g_$g;do:scr.score"; L="$L g_$g"; done
rm -rf build/g; IMP=1 bash tools/shot.sh "$P" ${3:-540x960} build/g; . tools/env.sh; "$PY" tools/sheet.py 760 $L
