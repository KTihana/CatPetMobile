extends Screen
## Put furniture anywhere: drag to move, twist or tap to turn, drop on the basket to put away.
const TB := [["Beds", ["bed"]], ["Furniture", ["furn"]], ["Plants", ["plant", "hang"]], ["Trinkets", ["trinket"]], ["Rugs", ["rug"]], ["On walls", ["poster", "shelf"]], ["Walls", ["wall"]], ["Floors", ["floor"]], ["Curtains", ["curtain"]], ["Lights", ["lights"]], ["Bowls", ["bowl"]]]
var room: Room
var tab := 1
var panel: Control
var held: Node3D
var grab := Vector3.ZERO
var moved := 0.0
var picked: Node3D
var ring: MeshInstance3D
var tools_: Control
var pan := 0.0
var angle0 := 0.0
func setup() -> void:
	room = Room.new().build(State.s.room)
	add_child(room)
	ring = Data.solid("cyl", "yellow", Vector3(1, 0.015, 1))
	ring.visible = false
	add_child(ring)
	header("Decorate")
	tools_ = UI.row([UI.pic("ic_turn", turn, UI.GOLD, 130), UI.pic("ic_close", away, UI.PINK, 130)], 20)
	tools_.visible = false
	ui.add_child(tools_)
	Sfx.music("shop")
	fill()
func fill() -> void:
	if panel: panel.queue_free()
	var names := []
	for t in TB: names.append(t[0])
	var ids := []
	for k in TB[tab][1]:
		if k in ["curtain", "lights"]: ids.append("")
		for id in Data.by_cat[k]:
			if State.have(id): ids.append(id)
	var k0: String = TB[tab][1][0]
	var sel: String = State.s.bowl if k0 == "bowl" else str(State.s.room.get(k0, "-")) if k0 in ["wall", "floor", "curtain", "lights"] else "-"
	var cap := func(id: String) -> Control:
		if id == "": return UI.label("None", 28, UI.DIM)
		var left := State.have(id) - State.placed(id)
		return UI.wrap(UI.label(Data.item_name(id) if left > 0 or k0 in ["wall", "floor", "curtain", "lights", "bowl"] else "in the room", 26, UI.DIM), 170)
	var body: Control = grid(ids, choose, 330, sel, cap)
	if ids.is_empty() or ids == [""]: body = UI.column([UI.wrap(UI.label("Nothing here yet.", 42), 900), UI.button("Visit Bruno's shop", func(): Main.me.go("shop", 0), UI.MINT, 44, "ic_town")], 16)
	panel = bottom(UI.panel(UI.column([tabs(names, tab, func(i):
		tab = i
		fill()), body], 10)), 0)
func choose(id: String) -> void:
	var k: String = TB[tab][1][0]
	if k == "bowl":
		State.s.bowl = id
		Main.me.toast("New bowl", id)
	elif k in ["wall", "floor", "curtain", "lights"]:
		State.s.room[k] = id
		drop()
		room.build(State.s.room)
	else:
		if State.have(id) <= State.placed(id):
			for o in room.things:
				if o.get_meta("id") == id: return select(o)
			return
		var c: String = Data.items[id].cat
		var d := {"id": id, "x": clampf(pan + randf_range(-0.4, 0.4), -1.9, 1.9), "z": 0.4, "r": 0.0}
		if c == "poster": d.y = 2.8
		if c == "shelf": d.y = 2.3
		if c == "hang": d.y = 3.45
		if c == "rug": d.z = 0.6
		_free_spot(d)
		State.s.room.things.append(d)
		var n := room.add_thing(d)
		n.scale = Vector3.ONE * 0.5
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", Vector3.ONE * Room.FS, 0.3)
		select(n)
		Sfx.play("land")
	State.touch()
	fill()
## Moves a new thing to the emptiest place near the middle of the view.
func _free_spot(d: Dictionary) -> void:
	var wall := Room.hung(d.id)
	if Data.items[d.id].cat == "rug": return
	var me := _patch(d, wall)
	var best := -1e9
	var at := Vector2(d.x, d.y if wall else d.z)
	var start := at
	if wall: start.x = pan + 0.9
	for i in 17: for j in 5:
		var p := Vector2(-2.0 + i * 0.25, (3.4 - j * 0.28) if wall else (-1.05 + j * 0.5))
		var r := Rect2(me.position + p, me.size)
		if r.position.x < -Room.W / 2 + 0.05 or r.end.x > Room.W / 2 - 0.05: continue
		var score := -p.distance_to(start) * 0.25
		if wall:
			score -= maxf(0.0, r.end.y - 3.45) * 8.0                  # below the string of lights
			score -= r.intersection(Room.WIN.grow_individual(0.5, 0.45, 0.5, 0.4)).get_area() * 20.0
		for o in room.things:
			if Data.items[o.get_meta("id")].cat == "rug" or (not wall and Room.hung(o.get_meta("id"))): continue
			if wall and not Room.hung(o.get_meta("id")) and o.position.z > -0.8: continue        # only tall things right by the wall are in the way
			var q := _patch(o.get_meta("d"), wall)
			q.position += Vector2(o.position.x, o.position.y if wall else o.position.z)
			score -= r.intersection(q.grow(0.06)).get_area() * 20.0
		if score > best:
			best = score
			at = p
	d.x = at.x
	d["y" if wall else "z"] = at.y
func _patch(d: Dictionary, wall: bool) -> Rect2:
	var b: AABB = Transform3D(Basis(Vector3.UP, 0.0 if wall else float(d.get("r", 0))), Vector3.ZERO) * Data.bounds(d.id)
	return Rect2(Vector2(b.position.x, b.position.y if wall else b.position.z) * Room.FS, Vector2(b.size.x, b.size.y if wall else b.size.z) * Room.FS)
func select(n: Node3D) -> void:
	picked = n
	ring.visible = n != null and not Room.hung(n.get_meta("id"))
	tools_.visible = n != null
	if n:
		var b := Data.bounds(n.get_meta("id"))
		var r := maxf(b.size.x, b.size.z) * Room.FS + 0.25
		ring.scale = Vector3(r, 0.015, r)
		tools_.get_child(0).visible = not Room.hung(n.get_meta("id"))
func drop() -> void:
	held = null
	select(null)
func turn() -> void:
	if not picked: return
	var d: Dictionary = picked.get_meta("d")
	d.r = fposmod(float(d.get("r", 0)) + PI / 4, TAU)
	room.place(picked)
	Sfx.play("move")
	State.touch()
func away() -> void:
	if not picked: return
	var d: Dictionary = picked.get_meta("d")
	for i in State.s.room.things.size():
		if is_same(State.s.room.things[i], d):
			State.s.room.things.remove_at(i)
			break
	room.things.erase(picked)
	picked.queue_free()
	drop()
	restack()
	Sfx.play("whoosh")
	State.touch()
	fill()
func restack() -> void:
	for o in room.things:
		if Data.items[o.get_meta("id")].cat == "trinket": room.place(o)
func hit(p: Vector2) -> Node3D:
	var o := cam.project_ray_origin(p)
	var v := cam.project_ray_normal(p)
	var best: Node3D = null
	var bd := 1e9
	for n in room.things:
		var id: String = n.get_meta("id")
		var inv: Transform3D = n.global_transform.affine_inverse()
		var h: Variant = Data.bounds(id).grow(0.03).intersects_ray(inv * o, inv.basis * v)
		if h != null:
			var d := o.distance_to(n.global_transform * (h as Vector3))
			if Data.items[id].cat == "rug": d += 3
			if d < bd:
				bd = d
				best = n
	return best
func plane_for(n: Node3D) -> Plane:
	var id: String = n.get_meta("id")
	if Room.hung(id): return Plane(Vector3.BACK, n.global_position.z)
	return Plane(Vector3.UP, 0)
func press(i: int, p: Vector2) -> void:
	moved = 0
	if i == 1 and held and fingers.has(0):
		angle0 = (fingers[1] - fingers[0]).angle()
		return
	held = hit(p)
	if held:
		select(held)
		grab = held.position - on_plane(p, plane_for(held))
	else: select(null)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	moved += rel.length()
	if held and fingers.has(0) and fingers.has(1) and not Room.hung(held.get_meta("id")):
		var a: float = (fingers[1] - fingers[0]).angle()
		var d: Dictionary = held.get_meta("d")
		d.r = float(d.get("r", 0)) - angle_difference(angle0, a)
		angle0 = a
		room.place(held)
		return
	if i > 0: return
	if held == null:
		pan = clampf(pan - rel.x * 0.0045, -1.15, 1.15)
		return
	if moved < 14: return
	var q := on_plane(p, plane_for(held)) + grab
	var d: Dictionary = held.get_meta("d")
	d.x = clampf(q.x, -2.2, 2.2)
	if Room.hung(held.get_meta("id")):
		var b := Data.bounds(held.get_meta("id"))                     # stay on the wall, whatever the shape
		d.y = clampf(q.y, 0.35 - b.position.y * Room.FS, 3.95 - b.end.y * Room.FS)
		d.x = clampf(q.x, -Room.W / 2 + 0.05 - b.position.x * Room.FS, Room.W / 2 - 0.05 - b.end.x * Room.FS)
	else: d.z = clampf(q.z, -1.25, 1.9)
	room.place(held)
	restack()
func release(i: int, _p: Vector2) -> void:
	if i == 1 and held and fingers.has(0):             # done turning: the first finger still holds it
		grab = held.position - on_plane(fingers[0], plane_for(held))
		return
	if held and moved > 14:
		Sfx.play("land", 1.0, -6)
		Sfx.buzz(25)
		State.touch()
	held = null
func tick(dt: float) -> void:
	State.set_tint(State.tint().lerp(Color.WHITE, 0.6))
	aim(Vector3(pan + Phone.tilt.x * 0.4, 2.7, 8.2), Vector3(pan, 0.82, 0), 42)
	if picked and is_instance_valid(picked):
		ring.position = Vector3(picked.position.x, 0.008, picked.position.z)
		var h := Data.bounds(picked.get_meta("id")).end.y * Room.FS
		var q := cam.unproject_position(picked.global_position + Vector3(0, minf(h, 2.4) if not Room.hung(picked.get_meta("id")) else 0.5, 0))
		tools_.position = Vector2(clampf(q.x - tools_.size.x / 2, 20, size().x - tools_.size.x - 20), clampf(q.y - 190, 170, size().y - 900))
