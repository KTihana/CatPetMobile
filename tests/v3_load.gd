extends Node
## Loads every script in src/ inside the running game, so a parse error anywhere shows:  --test=v3_load   (works without a window)
func _ready() -> void:
	var bad := 0
	var n := 0
	var todo := ["res://src"]
	while todo.size():
		var d: String = todo.pop_back()
		for f in ResourceLoader.list_directory(d):
			if f.ends_with("/"): todo.append(d.path_join(f.trim_suffix("/")))
			elif f.ends_with(".gd"):
				n += 1
				var s = load(d.path_join(f))
				if not s is GDScript or not s.can_instantiate():
					bad += 1
					print("BROKEN ", d.path_join(f))
	print("V3_LOAD %d scripts, %d broken" % [n, bad])
	get_tree().quit()
