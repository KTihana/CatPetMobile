extends Node
## Draws the little picture of every item from its own 3D model:  --test=make_icons [--ids=a,b]   then import.
func _ready() -> void:
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	var only := []
	var turn := INF                 # --turn=2.4 tries another side, --out=build/x keeps the game's pictures as they are
	var out := "res://assets/icons"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ids="): only = a.trim_prefix("--ids=").split(",")
		if a.begins_with("--turn="): turn = float(a.trim_prefix("--turn="))
		if a.begins_with("--out="): out = "res://" + a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out))
	var vp := SubViewport.new()
	vp.size = Vector2i(576, 576)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var st := Screen.new()
	vp.add_child(st)
	var shop = load("res://src/screens/shop.gd").new()
	var n := 0
	for id in Data.items:
		if only.size() and not (id in only): continue
		var k: String = Data.items[id].cat
		if not (Data.has_mesh(id) or Data.has_model(id + "_adult_std") or Data.has_tile(id)): continue
		var g: Node3D = shop.goods(id)
		var z: Vector3 = g.get_meta("size")
		st.add_child(g)
		vp.size = Vector2i(576, 576) * (3 if id in ["clips_star", "clips_pearl", "ear_cuffs", "light_neon", "light_ribbon"] else 1)
		var from := Vector3(0.0, 0.32, 1.0)
		g.rotation.y = 0.0 if z.z < 0.25 * z.x or k in ["wall", "floor", "curtain", "poster", "lights", "shelf", "head", "face", "neck"] else 0.55
		if k in ["head", "neck"]: g.rotation.y = 0.35
		if k == "body": g.rotation.y = 0.85
		if k == "back" and not id.begins_with("wings") and id != "buddy_star": g.rotation.y = PI + 0.45
		g.rotation.y = {"tee_star": 0.4, "jacket_skate": 0.4, "bowl_bat": 0.0, "light_neon": PI}.get(id, g.rotation.y)
		if turn < INF: g.rotation.y = turn
		if k in ["wall", "floor", "poster", "curtain", "lights", "shelf", "face"]: from = Vector3(0, 0.08, 1.0)
		if z.y < 0.15 * z.x: from = Vector3(0, 1.3, 1.0)
		if k == "rug": from = Vector3(0, 2.4, 1.0)
		var c := Vector3(0, z.y / 2, 0)
		var r := z.length() * 0.5
		if k == "lights" and not id in ["light_neon", "light_ribbon"]: r = maxf(z.y * 0.75, 0.22)           # a close look at a few bulbs
		st.aim(c + from.normalized() * r * 6.5, c, 18)
		for i in 3: await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		var b := im.get_used_rect()
		if b.size.x < 8: 
			print("gd: make_icons empty ", id)
			g.free()
			continue
		if id in ["clips_star", "clips_pearl", "ear_cuffs"]:      # a pair, one per ear: show one side, large
			var side := im.get_region(Rect2i(b.position if id == "ear_cuffs" else b.position + Vector2i(b.size.x / 2, 0), Vector2i(b.size.x / 2, b.size.y)))
			im = side
			b = im.get_used_rect()
		var part: Vector2 = {"light_neon": Vector2(0.20, 0.44), "light_ribbon": Vector2(0.21, 0.55)}.get(id, Vector2(0, 1))   # the best stretch of a long garland
		b = Rect2i(b.position.x + int(b.size.x * part.x), b.position.y, int(b.size.x * (part.y - part.x)), b.size.y)
		im = im.get_region(b)
		var s := maxi(b.size.x, b.size.y)
		var o := Image.create(int(s * 1.06), int(s * 1.06), false, Image.FORMAT_RGBA8)
		o.blit_rect(im, Rect2i(Vector2i.ZERO, b.size), (o.get_size() - b.size) / 2)
		o.resize(192, 192, Image.INTERPOLATE_LANCZOS)
		o.save_png("%s/%s.png" % [out, id])
		g.free()
		n += 1
	shop.free()
	print("gd: make_icons drew %d" % n)
	get_tree().quit()
