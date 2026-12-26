extends "res://tests/qa_room.gd"
## How many triangles a furnished room draws at different detail thresholds, with a picture of each:  --test=v3_lod --resolution 1080x1920
func _ready() -> void:
	Main.me.fade.color.a = 0
	for w in ["den", "nook"]:
		one(w, starter(w))
		var t := []
		for th in [1.0, 2.0, 3.0, 5.0]:
			get_tree().root.mesh_lod_threshold = th
			t.append(await shot("night" if w == "den" else "morning"))
			for i in 4: await get_tree().process_frame
			count("%s at %.0f px, %s" % [w, th, get_viewport().get_visible_rect().size])
			t[-1].save_png("res://build/lead/lod_%s_%d.png" % [w, int(th)])
	get_tree().quit()
