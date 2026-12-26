extends Node
## Furniture of v3, close up:  --test=qa_furn --ids=a,b --out=name [--night] [--lamps] [--fill] [--yaw=0.5]
## Many pictures in one start:  --sets=name:id,id:fill;name:id:lamps,yaw=0.2
## --lamps shows every lamp unlit by day, lit by day and lit at night; --cat lays a cat (kat=breed) in a bed; --fill puts stand-ins on every shelf level.
var cur := {}
func arg(k: String, d := "") -> String:
	if cur.has(k): return cur[k]
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d
func _ready() -> void:
	Main.me.fade.color.a = 0
	var st := Screen.new()
	add_child(st)
	var fl := Data.tiled("floor_wood", Rect2(-6, -6, 12, 12))
	fl.rotation.x = -PI / 2
	st.add_child(fl)
	var bk := Data.tiled("wall_brick" if Data.has_tile("wall_brick") else "floor_wood", Rect2(-6, -6, 12, 12))
	st.add_child(bk)
	for q in (arg("sets").split(";") if arg("sets") else PackedStringArray([""])):
		var u: PackedStringArray = q.split(":")
		cur = {}
		if u.size() > 1: cur = {"out": u[0], "ids": u[1]}
		var on := Array(OS.get_cmdline_user_args())
		if u.size() > 2:
			for f in u[2].split(","):
				if "=" in f: cur[f.get_slice("=", 0)] = f.get_slice("=", 1)
				else: on.append("--" + f)
		await sheet(st, fl, bk, on)
	get_tree().quit()
func sheet(st: Screen, fl: Node3D, bk: Node3D, on: Array) -> void:
	var t := []
	var modes := [[false, 0.0], [false, 1.0], [true, 1.0]] if "--lamps" in on else [["--night" in on, 1.0]]
	for id in arg("ids").split(","):
		if not Data.has_mesh(id): continue
		for m in modes:
			State.light_mood(State.MOODS.night if m[0] else State.MOODS.afternoon)
			var n := Data.prop(id)
			n.material_override = n.material_override.duplicate()
			n.material_override.set_shader_parameter("glow_up", m[1])
			st.add_child(n)
			var it: Dictionary = Data.items.get(id, {})
			if id in ["bird_robin", "bird_tit"]:
				for sx in [1, -1]:
					var wg := Data.prop(id + "_wing")
					wg.position = Vector3(0.028 * sx, 0.064, 0.002)
					wg.scale.x = sx
					n.add_child(wg)
			if "--fill" in on:
				for q in it.get("tiers", []):
					var x: float = q[1]
					for s in [Vector3(0.22, 0.09, 0.10), Vector3(0.17, 0.26, 0.03), Vector3(0.10, 0.20, 0.10), Vector3(0.22, 0.09, 0.10)]:
						if x + s.x > q[2] + 0.001: continue
						var b := Data.solid("box", ["red", "gold", "mint"][[0.09, 0.26, 0.20].find(s.y) if s.y in [0.09, 0.26, 0.20] else 0], s)
						b.position = Vector3(x + s.x / 2, q[0] + s.y / 2, (q[3] + q[4]) / 2)
						n.add_child(b)
						x += s.x + 0.02
			var kat: Node3D
			if "--cat" in on:                      # a sleeping cat in the bed, in the size it has in the room
				var q := Room.bed_spot(id)
				kat = Cat3D.make(int(arg("kat", "4")), 2, {})
				st.add_child(kat)
				kat.scale = Vector3.ONE / Room.FS
				kat.position = q.pos / Room.FS
				kat.rotation.y = 0.5 if q.pose == "curl" else 0.35
				kat.play("sleep" if q.pose == "curl" else "loaf", 0)
			var bb := Data.bounds(id)
			var wall: bool = it.get("cat", "") in ["shelf", "poster"]
			bk.visible = wall
			fl.visible = not wall
			fl.position.y = bb.position.y - 0.001
			var c := bb.get_center()
			var yaw := float(arg("yaw", "0.42"))
			var up := float(arg("up", "1.9" if it.get("cat", "") == "rug" else "0.36"))
			st.aim(c + Vector3(sin(yaw), up, cos(yaw)).normalized() * bb.size.length() * 0.5 * float(arg("far", "4.7")), c, 25)
			await get_tree().create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			t.append(get_viewport().get_texture().get_image())
			n.queue_free()
			if kat: kat.queue_free()
	if t.is_empty(): return
	var cols := 3 if "--lamps" in on else mini(int(arg("cols", "4")), t.size())
	var w: int = t[0].get_width()
	var h: int = t[0].get_height()
	var im := Image.create(w * cols, h * int(ceil(float(t.size()) / cols)), false, t[0].get_format())
	for i in t.size(): im.blit_rect(t[i], Rect2i(0, 0, w, h), Vector2i((i % cols) * w, (i / cols) * h))
	im.save_png("res://evidence/%s.png" % arg("out", "qa_v3_furn"))
