extends "res://tests/qa_room.gd"
## The new wallpapers and prints hanging in a real room:  --test=qa_art   (needs a window)
const HANG := [["post_jdm", "post_starmap"], ["post_album", "post_star"], ["post_cat", "post_moon"], ["post_ghost", "post_vinyl"], ["post_supercar", "post_deck"], ["post_vinyl", "post_zine"], ["post_cat", "post_album"],
	["post_botanic", "post_wave"], ["post_album", "post_botanic"], ["post_wave", "post_moon"], ["post_botanic", "post_cat"], ["post_blueprint", "post_starmap"], ["post_blueprint", "post_moon"]]
func _ready() -> void:
	Main.me.fade.color.a = 0
	var w: Array = Data.by_cat.wall.filter(func(i): return i in ["wall_chrome", "wall_irid", "wall_baroque", "wall_dstripe", "wall_stencil", "wall_oldbrick", "wall_gingham", "wall_trellis", "wall_ribbon", "wall_panel", "wall_sage", "wall_blueprint", "wall_brass"])
	for mood in ["morning", "night"]:
		var t := []
		for i in w.size():
			enter({"wall": w[i], "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": [{"id": HANG[i][0], "x": 0.55, "y": 2.35, "r": 0.0, "z": 0.0}, {"id": HANG[i][1], "x": 1.45, "y": 2.35, "r": 0.0, "z": 0.0}]}, false, i % 6)
			t.append(await shot(mood, 0.35))
		save(t, 5, "qa_v3_art_rooms_" + mood)
	get_tree().quit()
