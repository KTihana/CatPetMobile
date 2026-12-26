extends Screen
## Put furniture anywhere: drag to move, twist or tap to turn, drop on the basket to put away.
## [name, what belongs there]. A word is a category, #word a set; sets are taken out of the plain categories.
const TB := [["Beds", ["bed"]], ["Furniture", ["furn"]], ["Desks & tech", ["#desks", "#computers"]], ["Lamps", ["#lamps"]], ["Shelves", ["#empty", "shelf"]], ["Cars & packs", ["#cars"]], ["Trophies & minis", ["#trophies", "#minis"]], ["Trinkets", ["trinket", "card"]], ["Plants", ["plant", "hang"]], ["Rugs", ["rug"]], ["Wall art", ["poster"]], ["Wallpaper", ["wall"]], ["Floors", ["floor"]], ["Curtains", ["curtain"]], ["String lights", ["lights"]], ["Bowls", ["bowl"]]]
const OWN_SET := ["desks", "computers", "lamps", "empty", "cars", "trophies", "minis"]
static func set_of(id: String) -> String:
	var it: Dictionary = Data.items[id]
	if Room.OLD_LAMPS.has(id): return "lamps"
	if it.get("only", "") in ["trophy", "badge"]: return "trophies"
	return it.get("set", "") if it.get("set", "") in OWN_SET else ""
## Everything that could stand in one of the tabs.
static func ids_in(tab_: int) -> Array:
	var o := []
	for k: String in TB[tab_][1]:
		if k.begins_with("#"):
			for c in ["bed", "furn", "trinket", "card", "poster", "shelf", "plant"]:
				for id in Data.by_cat.get(c, []): if set_of(id) == k.substr(1) and not (id in o): o.append(id)
		else:
			for id in Data.by_cat.get(k, []): if set_of(id) == "": o.append(id)
	return o
const RoomsBar := preload("res://src/rooms_bar.gd")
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
var tab_x := 0
var tab_bar: ScrollContainer
var grab_s := Vector2.ZERO         # finger to the foot of a small thing, on screen
func setup() -> void:
	back_z = -Room.D / 2
	room = Room.new().build(State.here())
	add_child(room)
	ring = Data.solid("cyl", "yellow", Vector3(1, 0.015, 1))
	ring.visible = false
	add_child(ring)
	header("Decorate")
	tools_ = UI.row([UI.pic("ic_turn", turn, UI.GOLD, 130), UI.pic("ic_close", away, UI.PINK, 130), UI.pic("ic_lamp" if UI.icon("ic_lamp") else "ic_star", lamp, UI.SKY, 130)], 20)
	tools_.visible = false
	ui.add_child(tools_)
	RoomsBar.add(self, func(): return held == null)
	Sfx.music("shop")
	fill()
## The other room something stands in, or "".
func elsewhere(id: String) -> String:
	for k in Room.KINDS:
		if k != State.s.where and (State.s.room if k == "room" else State.s.rooms[k]).things.any(func(t): return t.id == id): return Room.NAMES[k].to_lower()
	return ""
func fill() -> void:
	if panel: panel.queue_free()
	var names := []
	var shown := []
	for i in TB.size():
		if room.kind == "nook" and TB[i][0] == "Curtains": continue          # no window out here
		names.append(TB[i][0])
		shown.append(i)
	if not (tab in shown): tab = 1
	var ids := []
	if TB[tab][1][0] in ["curtain", "lights"]: ids.append("")
	for id in ids_in(tab): if State.have(id): ids.append(id)
	var k0: String = TB[tab][1][0]
	var sel: String = State.s.bowl if k0 == "bowl" else str(State.here().get(k0, "-")) if k0 in ["wall", "floor", "curtain", "lights"] else "-"
	var cap := func(id: String) -> Control:
		if id == "": return UI.label("None", 28, UI.DIM)
		var left := State.have(id) - State.placed(id)
		return UI.wrap(UI.label(Data.item_name(id) if left > 0 or k0 in ["wall", "floor", "curtain", "lights", "bowl"] else "in the room", 26, UI.DIM), 170)
	var body: Control = grid(ids, choose, 330, sel, cap)
	if ids.is_empty() or ids == [""]: body = UI.column([UI.wrap(UI.label("Nothing here yet.", 42), 900), UI.button("Visit Furniture", func(): Main.me.go("shop", 0), UI.MINT, 44, "ic_town")], 16)
	if is_instance_valid(tab_bar): tab_x = tab_bar.scroll_horizontal
	tab_bar = tabs(names, shown.find(tab), func(i):
		tab = shown[i]
		fill())
	panel = bottom(UI.panel(UI.column([tab_bar, body], 10)), 0)
	var keep := tab_bar
	await get_tree().process_frame                      # the row of tabs stays where it was
	if is_instance_valid(keep): keep.scroll_horizontal = tab_x
func choose(id: String) -> void:
	var k: String = TB[tab][1][0]
	if k == "bowl":
		State.s.bowl = id
		Main.me.toast("New bowl", id)
	elif k in ["wall", "floor", "curtain", "lights"]:
		State.here()[k] = id
		drop()
		room.build(State.here())
	else:
		if State.have(id) <= State.placed(id):
			for o in room.things:
				if o.get_meta("id") == id: return select(o)
			if elsewhere(id) != "": Main.me.toast("It's in the %s" % elsewhere(id), id)
			return
		var c: String = Data.items[id].cat
		var d := {"id": id, "x": clampf(pan + randf_range(-0.4, 0.4), -1.9, 1.9), "z": 0.4, "r": 0.0}
		if c in ["poster", "card"]: d.y = 2.8
		if c == "shelf": d.y = 2.3
		if c == "card": d.wall = 1
		if c == "hang": d.y = 3.45
		if c == "rug": d.z = 0.6
		var lv := room.free_level(id, pan) if c in ["trinket", "card"] else []
		if lv.size():                                    # an empty place on a shelf is where small things want to be
			d.erase("wall")
			d.x = lv[0]
			d.y = lv[1]
			d.z = lv[2]
		else: _free_spot(d)
		State.here().things.append(d)
		var n := room.add_thing(d)
		var full := n.scale
		n.scale = Vector3.ONE * 0.5
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(n, "scale", full, 0.3)
		select(n)
		Sfx.play("land")
		State.note("placed", id)
	State.touch()
	fill()
## Moves a new thing to the emptiest place near the middle of the view.
func _free_spot(d: Dictionary) -> void:
	var wall := Room.on_wall(d)
	var span := room.wall_span(d.id)
	if Data.items[d.id].cat == "rug": return
	var me := _patch(d, wall)
	var best := -1e9
	var at := Vector2(d.x, d.y if wall else d.z)
	var start := at
	if wall: start.x = pan + 0.9
	for i in 17: for j in 5:
		var p := Vector2(-2.0 + i * 0.25, (3.4 - j * 0.28) if wall else (-1.05 + j * 0.5))
		var r := Rect2(me.position + p, me.size)
		if r.position.x < (span.x if wall else -Room.W / 2 + 0.05) or r.end.x > (span.y if wall else Room.W / 2 - 0.05): continue
		if wall and r.position.y < room.wall_low(): continue
		var score := -p.distance_to(start) * 0.25
		if wall:
			score -= maxf(0.0, r.end.y - 3.45) * 8.0                  # below the string of lights
			score -= r.intersection(Room.WIN.grow_individual(0.5, 0.45, 0.5, 0.4)).get_area() * 20.0
		for o in room.things:
			if Data.items[o.get_meta("id")].cat == "rug" or (not wall and Room.on_wall(o.get_meta("d"))): continue
			if wall and not Room.on_wall(o.get_meta("d")) and o.position.z > -0.8: continue        # only tall things right by the wall are in the way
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
	ring.visible = n != null and not Room.on_wall(n.get_meta("d"))
	tools_.visible = n != null
	if n:
		var b := Data.bounds(n.get_meta("id"))
		var r := maxf(b.size.x, b.size.z) * Room.FS + 0.25
		ring.scale = Vector3(r, 0.015, r)
		tools_.get_child(0).visible = not Room.on_wall(n.get_meta("d"))
		tools_.get_child(2).visible = room.is_lamp(n)
func drop() -> void:
	held = null
	select(null)
func turn() -> void:
	if not picked: return
	var d: Dictionary = picked.get_meta("d")
	room.shift(picked, func(): d.r = fposmod(float(d.get("r", 0)) + PI / 4, TAU))
	Sfx.play("move")
	State.touch()
func lamp() -> void:
	if picked: room.toggle_lamp(picked)
func away() -> void:
	if not picked: return
	var d: Dictionary = picked.get_meta("d")
	for i in State.here().things.size():
		if is_same(State.here().things[i], d):
			State.here().things.remove_at(i)
			break
	room.things.erase(picked)
	picked.queue_free()
	drop()
	room.settle()
	Sfx.play("whoosh")
	State.touch()
	fill()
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
			if n.has_meta("sup") and Room.held_by(n) != null: d -= 0.45          # what stands on a shelf comes before the shelf
			if d < bd:
				bd = d
				best = n
	return best
func plane_for(n: Node3D) -> Plane:
	var id: String = n.get_meta("id")
	if Room.on_wall(n.get_meta("d")): return Plane(Vector3.BACK, n.global_position.z)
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
		grab_s = p - cam.unproject_position(foot(held))
	else: select(null)
func drag(i: int, p: Vector2, rel: Vector2) -> void:
	moved += rel.length()
	if held and fingers.has(0) and fingers.has(1) and not Room.on_wall(held.get_meta("d")):
		var a: float = (fingers[1] - fingers[0]).angle()
		var d: Dictionary = held.get_meta("d")
		room.shift(held, func(): d.r = float(d.get("r", 0)) - angle_difference(angle0, a))
		angle0 = a
		return
	if i > 0: return
	if held == null:
		pan = clampf(pan - rel.x * 0.0045, -1.15, 1.15)
		return
	if moved < 14: return
	if Room.small(held.get_meta("id")): return _drag_small(p)
	var q := on_plane(p, plane_for(held)) + grab
	room.shift(held, func():
		var d: Dictionary = held.get_meta("d")
		if Room.on_wall(d): _to_wall(d, q)
		else:
			d.x = clampf(q.x, -2.2, 2.2)
			d.z = clampf(q.z, -1.25, 1.9))
## Stay on the wall, whatever the shape.
func _to_wall(d: Dictionary, q: Vector3) -> void:
	var b := Data.bounds(d.id)
	var span := room.wall_span(d.id)
	d.y = clampf(q.y, room.wall_low() - b.position.y * Room.FS, 3.95 - b.end.y * Room.FS)
	var lo := span.x - b.position.x * Room.FS
	var hi := span.y - b.end.x * Room.FS
	d.x = clampf(q.x, lo, hi) if lo < hi else (lo + hi) * 0.5
func foot(n: Node3D) -> Vector3: return n.global_position + Vector3(0, Data.bounds(n.get_meta("id")).position.y * n.scale.y if Data.items[n.get_meta("id")].cat == "card" else 0.0, 0)
## Small things jump to the level under the finger; card packs also hang on the wall; everything else is floor.
func _drag_small(p: Vector2) -> void:
	var d: Dictionary = held.get_meta("d")
	var at := p - grab_s
	var s := room.snap(held, at, cam, 95.0)
	var was: Variant = Room.held_by(held)
	if s.size():
		d.erase("wall")
		d.x = s.x
		d.z = s.z
		d.y = s.y + 0.005
	else:
		var o := cam.project_ray_origin(at)
		var v := cam.project_ray_normal(at)
		var q := o + v * (-o.y / v.y) if v.y < -0.001 else Vector3(0, 0, -99)
		if q.z < -1.35 and Data.items[d.id].cat == "card":
			d.wall = 1
			_to_wall(d, on_plane(at, Plane(Vector3.BACK, -Room.D / 2)) - Vector3(0, Data.bounds(d.id).position.y * Room.FS, 0))
		else:
			d.erase("wall")
			if q.z < -1.25: q = on_plane(at, Plane(Vector3.BACK, -1.25))
			d.x = clampf(q.x, -2.2, 2.2)
			d.z = clampf(q.z, -1.25, 1.9)
			d.y = 0.0
	room.place(held)
	if Room.held_by(held) != null and not is_same(Room.held_by(held), was): Sfx.buzz(12, 0.3)
	ring.visible = not Room.on_wall(d)
	tools_.get_child(0).visible = ring.visible
func release(i: int, _p: Vector2) -> void:
	if i == 1 and held and fingers.has(0):             # done turning: the first finger still holds it
		grab = held.position - on_plane(fingers[0], plane_for(held))
		return
	if held and moved > 14:
		room.settle()
		State.note("placed", held.get_meta("id"))
		Sfx.play("land", 1.0, -6)
		Sfx.buzz(25)
		State.touch()
	held = null
func tick(dt: float) -> void:
	State.set_tint(State.tint().lerp(Color.WHITE, 0.6))
	aim(Vector3(pan + Phone.tilt.x * 0.4, 2.7, 8.2), Vector3(pan, 0.82, 0), 42)
	if picked and is_instance_valid(picked):
		ring.position = Vector3(picked.position.x, foot(picked).y + 0.008, picked.position.z)
		var h := Data.bounds(picked.get_meta("id")).end.y * Room.FS
		var q := cam.unproject_position(picked.global_position + Vector3(0, minf(h, 2.4) if not Room.on_wall(picked.get_meta("d")) else 0.5, 0))
		tools_.position = Vector2(clampf(q.x - tools_.size.x / 2, 20, size().x - tools_.size.x - 20), clampf(q.y - 190, 170, size().y - 900))
