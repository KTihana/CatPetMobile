extends Node
## Draws every picture used on buttons: run with --test=icons, then re-import.
var sv: SubViewport
var cam: Camera3D
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/icons")
	sv = SubViewport.new()
	sv.size = Vector2i(384, 384)
	sv.transparent_bg = true
	sv.own_world_3d = true
	sv.msaa_3d = Viewport.MSAA_8X
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(sv)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(cam)
	cam.make_current()
	var line: ShaderMaterial = Data.line_mat
	line.set_shader_parameter("width", 0.016)
	var ids: Array = Data._index.keys().filter(func(k): return not k.begins_with("cat_"))
	for id in Data.items:
		if not (id in ids): ids.append(id)
	for id in ids:
		var n := Node3D.new()
		sv.add_child(n)
		var box := AABB(Vector3(-0.5, -0.5, -0.1), Vector3(1, 1, 0.2))
		var turn := Vector2(-0.4, 0.28)
		if Data.has_mesh(id):
			n.add_child(Data.prop(id))
			box = Data.bounds(id)
			if id.begins_with("ic_") or Data.items.get(id, {}).get("cat", "") in ["poster", "face", "fish"]: turn = Vector2(-0.12, 0.05)
			if Data.items.get(id, {}).get("cat", "") == "rug": turn = Vector2(0, 0.9)
			if Data.items.get(id, {}).get("cat", "") == "back": turn = Vector2(2.6, 0.15)
		else:
			var c: String = Data.items[id].cat
			if c in ["wall", "floor"]:
				n.add_child(Data.quad(1, 1, Data.surface(id)))
				turn = Vector2.ZERO
			elif c == "body":
				var k := Cat3D.make(1, 2, {"body": id})
				k.shadow.visible = false
				k.play("stand", 0)
				n.add_child(k)
				box = AABB(Vector3(-0.5, 0, -0.75), Vector3(1.0, 1.25, 1.5))
				turn = Vector2(-0.9, 0.1)
			elif c == "curtain":
				var rp: String = {"cur_pink": "pink", "cur_mint": "mint", "cur_navy": "navy", "cur_red": "red", "cur_plum": "plum"}[id]
				var g := Data.solid("cyl", "gold", Vector3(0.05, 1.05, 0.05))
				g.rotation.z = PI / 2
				g.position.y = 0.42
				n.add_child(g)
				for s in [-1, 1]:
					for i in 3:
						var f := Data.solid("cyl", rp, Vector3(0.16, 0.85, 0.14))
						f.position = Vector3(s * (0.44 - i * 0.12), 0, 0)
						n.add_child(f)
				turn = Vector2.ZERO
			elif c == "lights":
				for i in 5:
					var p := Vector3(-0.42 + i * 0.21, 0.12 - 0.26 * sin(i / 4.0 * PI), 0)
					var b: Node3D
					match id:
						"light_star": b = Data.prop("ic_star", 0.26)
						"light_pump": b = Data.prop("jack", 0.6)
						"light_leafy": b = Data.solid("ball", ["green", "lime", "forest"][i % 3], Vector3(0.24, 0.15, 0.08))
						"light_rain": b = Data.solid("ball", ["rose", "yellow", "lime", "sky", "purple"][i], Vector3.ONE * 0.18)
						_: b = Data.solid("ball", "glow", Vector3.ONE * 0.18)
					b.position = p
					n.add_child(b)
				turn = Vector2.ZERO
		await shot(id, box, turn)
		n.free()
	for k in 8:
		var c := Cat3D.make(k, 2, {})
		c.shadow.visible = false
		sv.add_child(c)
		await get_tree().process_frame
		var h: Vector3 = c._g(c.pose.head)
		await shot("cat_%d" % k, AABB(h - Vector3(0.48, 0.42, 0.4), Vector3(0.96, 1.06, 0.8)), Vector2(-0.12, 0))
		c.free()
	print("icons done ", ids.size() + 8)
	get_tree().quit()
func shot(id: String, box: AABB, turn: Vector2) -> void:
	var B := Basis(Vector3.UP, turn.x) * Basis(Vector3.RIGHT, -turn.y)
	var lo := Vector2.INF
	var hi := -Vector2.INF
	var mid := box.get_center()
	for i in 8:
		var q := B.inverse() * (box.get_endpoint(i) - mid)
		lo = lo.min(Vector2(q.x, q.y))
		hi = hi.max(Vector2(q.x, q.y))
	cam.size = maxf(hi.x - lo.x, hi.y - lo.y) * 1.10
	var off := (lo + hi) / 2
	cam.transform = Transform3D(B, mid + B * Vector3(off.x, off.y, 20))
	cam.far = 60
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := sv.get_texture().get_image()
	im.convert(Image.FORMAT_RGBA8)
	im.resize(192, 192, Image.INTERPOLATE_LANCZOS)
	im.save_png("res://assets/icons/%s.png" % id)
