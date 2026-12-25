#!/usr/bin/env bash
# Import what is new and photograph props:  bash tools/look.sh a,b,c [tile size] [picture name]
cd "$(dirname "$0")/.." && . tools/env.sh
bash tools/heavy.sh import
bash tools/heavy.sh timeout 60 "$GODOT" --path . --resolution ${2:-330}x${2:-330} -- --save=build/ql_${3:-qa_props} --test=qa_shots --only=props --ids=$1 --out=${3:-qa_props} 2>&1 | grep -E "ERROR|gd:|gdshader" | head -8
