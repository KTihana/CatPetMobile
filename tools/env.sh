# Where the tools live. Defaults expect "godot" and "python" on your PATH.
# For other places, make tools/env.local.sh (git ignores it) with lines like:
#   export GODOT="C:/Tools/Godot_v4.7.2-stable_win64_console.exe"
#   export PY="C:/Python312/python.exe"
export GODOT="${GODOT:-godot}"
export PY="${PY:-python}"
export BLENDER="${BLENDER:-blender}"      # 5.x, only for rebuilding the 3D art
[ -f tools/env.local.sh ] && . tools/env.local.sh
true
