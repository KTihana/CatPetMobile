extends "res://tests/qa_shots.gd"
## Computers, cabinet, guitar, desks and brass things from several sides.
##   --test=qa_tech --only=angles --ids=a,b --out=name [--views=0.35:0.25:1,-0.7:0.3:1]      yaw : pitch : how close
##   --test=qa_tech --only=desks | rooms | time
func _arg(k: String, d := "") -> String:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--%s=" % k): return a.trim_prefix("--%s=" % k)
	return d
func _floor(y := 0.0) -> MeshInstance3D:
	var fl := Data.tiled("floor_wood", Rect2(-6, -6, 12, 12))
	fl.rotation.x = -PI / 2
	fl.position.y = y - 0.001
	stage3.add_child(fl)
	return fl
func _wall(z: float) -> MeshInstance3D:
	var w := Data.tiled(_arg("wall", "wall_cream" if Data.has_tile("wall_cream") else Data.by_cat.wall.filter(func(i): return Data.has_tile(i))[0]), Rect2(-6, -3, 12, 9))
	w.position.z = z
	stage3.add_child(w)
	return w
func angles() -> void:
	begin(Color("d9c6b4"))
	var t := []
	var vs := _arg("views", "0.0:0.22:1,-0.65:0.30:1,0.65:0.30:1").split(",")
	for id in _arg("ids").split(","):
		if not Data.has_mesh(id):
			print("gd: no model ", id)
			continue
		var n := Data.prop(id)
		stage3.add_child(n)
		var b := Data.bounds(id)
		var hung := Room.hung(id) if Data.items.has(id) else false
		var bg := _wall(b.position.z - 0.001) if hung else _floor(b.position.y)
		for v in vs:
			var q := v.split(":")
			var yaw := float(q[0])
			var p := float(q[1])
			var c := b.get_center()
			if q.size() > 3: c += Vector3(float(q[3]), float(q[4]), float(q[5]))
			look(c + Vector3(sin(yaw) * cos(p), sin(p), cos(yaw) * cos(p)) * b.size.length() * 2.5 / float(q[2]), c, 25)
			await get_tree().create_timer(0.15).timeout
			t.append(await snap())
		n.queue_free()
		bg.queue_free()
	if t.size(): save(t, vs.size(), _arg("out", "qa_v3_tech"))
## Each computer on each desk with a lamp beside it, exactly as the room puts them there.
func desks() -> void:
	begin()
	var t := []
	for q in [["desk_wood", "pc_ibm", 0.0], ["desk_cute", "pc_modern", 0.0], ["desk_goth", "pc_x220t", 0.0], ["desk_skate", "pc_modern", -0.5], ["desk_wood", "pc_x220t", 0.5], ["desk_skate", "pc_ibm", 0.35]]:
		var r := Room.new()
		stage3.add_child(r)
		var lamp := "lamp_edison" if Data.has_model("lamp_edison") else "lavalamp"
		var c := Vector3(0.4, 0, -0.6)
		var b := Basis(Vector3.UP, q[2])
		var l := c + b * Vector3(-0.80, 0, -0.12)
		var p := c + b * Vector3(0.10, 0, 0.0)
		r.build({"wall": "wall_paint", "floor": "floor_wood", "things": [{"id": q[0], "x": c.x, "z": c.z, "r": q[2]}, {"id": q[1], "x": p.x, "z": p.z, "r": q[2]}, {"id": lamp, "x": l.x, "z": l.z, "r": q[2]}]})
		look(Vector3(0.4, 2.2, 4.2), Vector3(0.4, 0.95, -0.6), 30)
		await get_tree().create_timer(0.4).timeout
		t.append(await snap())
		r.queue_free()
	save(t, 3, "qa_v3_tech_desks")
func rooms() -> void:
	begin()
	var t := []
	for md in ["afternoon", "night", "off"]:
		for q in [{"things": [{"id": "polybius", "x": 1.6, "z": -1.0, "r": -0.25}, {"id": "guitar_stand", "x": -1.7, "z": -0.9, "r": 0.3}, {"id": "guitar_wall", "x": 0.45, "y": 3.0}, {"id": "desk_skate", "x": -0.2, "z": -1.0, "r": 0.0}, {"id": "pc_ibm", "x": -0.2, "z": -1.0, "r": 0.0}]}, {"things": [{"id": "rug_gear", "x": 0.1, "z": 0.7, "r": 0.0}, {"id": "clock_gear", "x": 0.75, "y": 3.1}, {"id": "telescope", "x": -1.7, "z": -0.7, "r": 0.0}, {"id": "chair_leather", "x": 1.35, "z": -0.6, "r": -0.35}, {"id": "desk_goth", "x": -0.35, "z": -1.05, "r": 0.0}, {"id": "orrery", "x": 0.05, "z": -1.05, "r": 0.0}, {"id": "lamp_edison", "x": -0.95, "z": -1.05, "r": 0.0}]}]:
			var r := Room.new()
			stage3.add_child(r)
			State.day_force = 1.0 if md == "afternoon" else 0.0
			for o in q.things: if o.id == "lamp_edison": o.on = 0 if md == "off" else 1
			q.wall = "wall_paint"
			q.floor = "floor_wood"
			r.build(q)
			State.light_mood(State.hour_mood())
			look(Vector3(0.0, 2.3, 7.4), Vector3(0, 1.7, 0), 38)
			await get_tree().create_timer(0.8).timeout
			t.append(await snap())
			r.queue_free()
	State.day_force = -1.0
	save(t, 2, "qa_v3_tech_rooms")
## The lava lamp over time, close up: wax must stay inside.
func time() -> void:
	begin(Color("2b2438"))
	var t := []
	var n := Data.prop("lavalamp")
	stage3.add_child(n)
	Engine.time_scale = 6.0
	for i in 8:
		var a := -0.9 + i * 0.3
		look(Vector3(sin(a) * 1.0, 0.25 + 0.10 * i, cos(a) * 1.0), Vector3(0, 0.215, 0), 25)
		await get_tree().create_timer(8.0).timeout
		t.append(await snap())
	Engine.time_scale = 1.0
	save(t, 4, "qa_v3_tech_lava")
## Small things close up, and the works a moment later.
func close() -> void:
	begin(Color("d9c6b4"))
	var t := []
	for q in [["pc_x220t", Vector3(0, 0.05, 0.02), 0.62, 0.55], ["pc_ibm", Vector3(0.03, 0.09, 0.09), 0.62, 0.42], ["pc_modern", Vector3(0.36, 0.18, 0), 0.72, 0.2], ["polybius", Vector3(0, 0.86, 0.2), 1.3, 0.55], ["guitar_wall", Vector3(-0.05, -0.30, 0.03), 1.1, 0.1], ["lavalamp", Vector3(0, 0.215, 0), 1.0, 0.2], ["clock_gear", Vector3(0, 0, 0.05), 1.1, 0.1], ["clock_gear", Vector3(0, 0, 0.05), 1.1, 0.1], ["orrery", Vector3(0, 0.2, 0), 1.2, 0.35]]:
		var n := Data.prop(q[0])
		stage3.add_child(n)
		var bg := _wall(-0.002) if Room.hung(q[0]) else _floor()
		look(q[1] + Vector3(0.12, sin(q[3]), cos(q[3])).normalized() * q[2] * 1.4, q[1], 25)
		await get_tree().create_timer(3.0 if t.size() == 7 else 0.4).timeout
		t.append(await snap())
		n.queue_free()
		bg.queue_free()
	save(t, 3, "qa_v3_tech_close")
## Facts instead of looks: computers sit on every desk and move with it, screens and works are alive, nothing live casts a shadow.
func check() -> void:
	begin()
	var bad := 0
	var say := func(ok: bool, w: String) -> int:
		print("gd: %s  %s" % ["ok  " if ok else "FAIL", w])
		return 0 if ok else 1
	for desk in ["desk_wood", "desk_goth", "desk_skate", "desk_cute"]:
		for pc in ["pc_ibm", "pc_modern", "pc_x220t"]:
			var r := Room.new()
			stage3.add_child(r)
			r.build({"wall": "wall_paint", "floor": "floor_wood", "things": [{"id": desk, "x": -0.4, "z": -0.8, "r": 0.0}, {"id": pc, "x": -0.35, "z": -0.8, "r": 0.0}, {"id": "lamp_edison", "x": -1.16, "z": -0.9, "r": 0.0}]})
			await get_tree().process_frame
			var d: Node3D = r.things.filter(func(o): return o.get_meta("id") == desk)[0]
			var p: Node3D = r.things.filter(func(o): return o.get_meta("id") == pc)[0]
			var top := d.position.y + 0.62 * Room.FS
			var sits := absf(p.position.y + Data.bounds(pc).position.y * Room.FS - top) < 0.012 and Room.held_by(p) == d
			var b := Data.bounds(desk)
			var q := Data.bounds(pc)
			var fits: bool = q.size.x <= b.size.x and q.size.z <= b.size.z
			var rel := r.frame(d).affine_inverse() * p.position
			r.shift(d, func() -> void:
				d.get_meta("d").x = 0.5
				d.get_meta("d").z = -0.5
				d.get_meta("d").r = 0.6)
			await get_tree().process_frame
			var rel2 := r.frame(d).affine_inverse() * p.position
			bad += say.call(sits and fits, "%s sits flush on %s (gap %.4f m)" % [pc, desk, p.position.y + q.position.y * Room.FS - top])
			bad += say.call(rel.distance_to(rel2) < 0.02 and d.position.x > 0.4 and Room.held_by(p) == d, "%s moves and turns with %s (slip %.4f m)" % [pc, desk, rel.distance_to(rel2)])
			r.queue_free()
	var r2 := Room.new()
	stage3.add_child(r2)
	r2.build({"wall": "wall_paint", "floor": "floor_wood", "things": [{"id": "desk_wood", "x": 0.0, "z": -0.8, "r": 0.0}, {"id": "pc_ibm", "x": 0.3, "z": -0.8, "r": 0.0}]})
	await get_tree().process_frame
	var dk: Node3D = r2.things.filter(func(o): return o.get_meta("id") == "desk_wood")[0]
	bad += say.call(not r2.seat_clear(dk, 0), "a cat does not sit down in the computer")
	r2.queue_free()
	for q in [["polybius", Vector3(0, 1.0, 0.1), 0.9, 1.0], ["pc_ibm", Vector3(0, 0.34, 0), 0.5, 0.45], ["clock_gear", Vector3.ZERO, 0.8, 1.5], ["orrery", Vector3(0, 0.2, 0), 0.8, 1.5], ["lavalamp", Vector3(0, 0.21, 0), 0.6, 1.5]]:
		var n := Data.prop(q[0])
		stage3.add_child(n)
		look(q[1] + Vector3(0, 0.1, q[2] * 1.8), q[1], 25)
		await get_tree().create_timer(0.3).timeout
		var a: Image = await snap()
		await get_tree().create_timer(q[3]).timeout
		var c: Image = await snap()
		var diff := 0
		for y in range(0, a.get_height(), 3): for x in range(0, a.get_width(), 3):
			var u := a.get_pixel(x, y)
			var v := c.get_pixel(x, y)
			if absf(u.r - v.r) + absf(u.g - v.g) + absf(u.b - v.b) > 0.12: diff += 1
		bad += say.call(diff > 15, "%s is alive (%d dots changed)" % [q[0], diff])
		n.queue_free()
	for id in ["pc_ibm", "pc_modern", "pc_x220t", "polybius", "clock_gear", "orrery", "lamp_edison", "lavalamp"]:
		var n := Data.prop(id)
		var k := n.find_children("*", "GeometryInstance3D", true, false)
		bad += say.call(k.size() > 0 and k.all(func(m): return m.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF), "%s: %d live parts, none casts a shadow" % [id, k.size()])
		n.free()
	for id in ["pc_ibm", "pc_modern", "pc_x220t", "polybius", "guitar_stand", "guitar_wall", "desk_wood", "desk_goth", "desk_skate", "desk_cute", "clock_gear", "orrery", "telescope", "lamp_edison", "chair_leather", "rug_gear"]:
		bad += say.call(Data.finished(id) and ResourceLoader.exists("res://assets/icons/%s.png" % id), "%s is in the shops and has an icon" % id)
	print("gd: qa_tech check: %d failed" % bad)
