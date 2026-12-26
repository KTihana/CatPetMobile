extends "res://tests/qa_shots.gd"
## Complete rooms in every style, by day and night:  --test=qa_room [-- --only=styles,day_night,weather,surfaces,check]
const STYLES := {
	"y2k": {"wall": "wall_holo", "floor": "floor_tile", "curtain": "cur_bead", "lights": "light_neon", "things": [{"id": "rug_holo", "x": 0.2, "z": 0.75, "r": 0.0}, {"id": "bed_bubble", "x": -1.45, "z": -0.55, "r": 0.45}, {"id": "tv_crt", "x": 1.45, "z": -1.05, "r": -0.15}, {"id": "lavalamp", "x": 1.72, "z": -1.05, "r": 0.0}, {"id": "boombox", "x": 0.50, "z": -1.10, "r": 0.1}, {"id": "post_star", "x": 0.55, "y": 2.55}, {"id": "shelf_games", "x": 1.65, "y": 2.45}]},
	"goth": {"wall": "wall_damask", "floor": "floor_dark", "curtain": "cur_plum", "lights": "light_violet", "things": [{"id": "rug_moon", "x": 0.15, "z": 0.75, "r": 0.0}, {"id": "bed_goth", "x": -1.40, "z": -0.70, "r": 0.25}, {"id": "turntable", "x": 1.25, "z": -1.12, "r": -0.08}, {"id": "candelabra", "x": 0.42, "z": -1.05, "r": 0.0}, {"id": "plush_bat", "x": -0.35, "z": -0.95, "r": 0.2}, {"id": "mirror_moon", "x": 0.62, "y": 2.75}, {"id": "post_vinyl", "x": 1.72, "y": 2.65}, {"id": "pl_philo", "x": 2.12, "z": -0.35, "r": 0.0}]},
	"skater": {"wall": "wall_street", "floor": "floor_concrete", "curtain": "cur_plaid", "lights": "light_cage", "things": [{"id": "rug_street", "x": 0.2, "z": 0.75, "r": 0.0}, {"id": "bed_futon", "x": -1.30, "z": -0.70, "r": 0.20}, {"id": "boombox_stand", "x": 1.05, "z": -1.10, "r": -0.12}, {"id": "post_deck", "x": 0.55, "y": 2.65}, {"id": "shelf_crates", "x": 1.62, "y": 2.55}, {"id": "sneakers", "x": 0.35, "z": -0.90, "r": 0.4}, {"id": "pl_monstera", "x": 2.10, "z": -0.75, "r": 0.0}]},
	"cutesy": {"wall": "wall_heart", "floor": "floor_wood", "curtain": "cur_lace", "lights": "light_ribbon", "things": [{"id": "rug_heart", "x": 0.25, "z": 0.80, "r": 0.0}, {"id": "bed_canopy", "x": -1.30, "z": -0.70, "r": 0.15}, {"id": "dresser_pink", "x": 1.10, "z": -1.15, "r": 0.0}, {"id": "teaset", "x": 0.80, "z": -1.05, "r": 0.2}, {"id": "pl_rose", "x": 1.45, "z": -1.10, "r": 0.0}, {"id": "post_cat", "x": 1.25, "y": 2.75}, {"id": "pl_tulip", "x": 2.10, "z": -0.80, "r": 0.0}]},
	"comfy": {"wall": "wall_paint", "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": [{"id": "rug_round", "x": 0.25, "z": 0.75, "r": 0.0}, {"id": "bed_basket", "x": -1.35, "z": -0.55, "r": 0.3}, {"id": "bookcase", "x": 1.60, "z": -1.25, "r": 0.0}, {"id": "cattree", "x": 0.45, "z": -1.05, "r": 0.0}, {"id": "snowglobe", "x": 1.62, "z": -1.20, "r": 0.0}, {"id": "pl_ivy", "x": 0.70, "y": 3.45}, {"id": "succulent", "x": 1.90, "z": -1.20, "r": 0.0}]}}
const WEAR := {"y2k": {"head": "headphones"}, "goth": {}, "skater": {}, "cutesy": {}, "comfy": {"body": "knit"}}
var room: Room
var cat: Node3D
func _ready() -> void:
	var only := "check,styles,day_night,weather,surfaces"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	Main.me.fade.color.a = 0
	for k in only.split(","): await call(k)
	get_tree().quit()
func enter(r: Dictionary, sleeping := false, k := 4, wear := {}) -> void:
	begin()
	stage3.back_z = -Room.D / 2
	room = Room.new()
	stage3.add_child(room)
	room.build(r.duplicate(true))
	cat = Cat3D.make(k, 2, wear)
	stage3.add_child(cat)
	var bed := room.find("bed")
	if sleeping and bed:
		var q := Room.bed_spot(bed.get_meta("id"))
		cat.position = bed.position + Basis(Vector3.UP, bed.rotation.y) * (q.pos as Vector3)
		cat.rotation.y = bed.rotation.y + 0.3
		cat.play("sleep", 0)
	else:
		cat.position = Vector3(0.25, room.floor_y(0.25, 0.75), 0.75)
		cat.rotation.y = 0.15
		cat.play("sit", 0)
	look(Vector3(0.12, 2.6, 8.1), Vector3(0.05, 1.72, -0.4), 40)
func shot(mood: String, wait := 0.7) -> Image:
	State.day_force = {"morning": 1.0, "afternoon": 1.0, "sunset": 0.45, "night": 0.0}[mood]
	if State.wx_force < 0: State.wx_force = 0
	State.light_mood(State.MOODS[mood])
	await get_tree().create_timer(wait).timeout
	return await snap()
func styles() -> void:
	var day := []
	var night := []
	for k in STYLES:
		enter(STYLES[k], false, [4, 0, 2, 5, 1][day.size()])
		day.append(await shot("morning"))
		enter(STYLES[k], true, [4, 0, 2, 5, 1][night.size()])
		night.append(await shot("night"))
	save(day, 5, "qa_room_styles_day")
	save(night, 5, "qa_room_styles_night")
func day_night() -> void:
	enter(STYLES.comfy, false, 0)
	var t := [await shot("morning")]
	enter(STYLES.comfy, true, 0)
	t.append(await shot("night"))
	save(t, 2, "qa_room_day_night")
func weather() -> void:
	var t := []
	for w in [1, 2, 3, 5]:
		State.wx_force = w
		enter(STYLES.comfy, w == 5, 0)
		look(Vector3(-0.6, 2.35, 3.6), Vector3(-1.0, 2.1, -1.6), 40)
		t.append(await shot("afternoon" if w < 5 else "night"))
	State.wx_force = -1
	save(t, 4, "qa_room_weather")
func surfaces() -> void:
	var t := []
	var walls: Array = Data.by_cat.wall
	var floors: Array = Data.by_cat.floor
	var cu: Array = Data.by_cat.curtain
	var li: Array = Data.by_cat.lights
	for i in walls.size():
		enter({"wall": walls[i], "floor": floors[i % floors.size()], "curtain": cu[i % cu.size()], "lights": li[i % li.size()], "things": []}, false, i % 8)
		t.append(await shot(["morning", "night"][i % 2], 0.35))
	save(t, 5, "qa_room_surfaces")
## Every item for the home must have a painted model or tile, and stand where it should.
func check() -> void:
	var bad := []
	var n := 0
	enter({"wall": "wall_paint", "floor": "floor_wood", "things": []})
	for id in Data.items:
		if id in Data.pending: continue
		var c: String = Data.items[id].cat
		if c in ["wall", "floor"]:
			if not Data.has_tile(id): bad.append("no tile " + id)
		elif c in ["curtain", "lights"] or c in ["bed", "furn", "plant", "hang", "trinket", "rug", "poster", "shelf", "card"]:
			if not Data.has_mesh(id): bad.append("no model " + id)
			elif c not in ["curtain", "lights"]:
				var o := room.add_thing({"id": id, "x": 0.5, "z": 0.2, "r": 0.0})
				var b := Data.bounds(id)
				if Room.hung(id):
					if b.position.z < -0.012: bad.append("%s goes %.3f into the wall" % [id, -b.position.z])
				elif c != "card" and absf(b.position.y) > 0.012: bad.append("%s stands at %.3f" % [id, b.position.y])
				if c == "bed" and not Room.BEDS.has(id): bad.append("no bed spot " + id)
				room.things.erase(o)
				o.free()
			if c == "lights" and Room.bulb_spots(id).is_empty(): bad.append("no glow " + id)
		else: continue
		n += 1
	print("ROOM CHECK %d items, %d problems %s" % [n, bad.size(), bad])
## The decorating screen with every shelf of the wardrobe open, on a phone-sized window.
func decorate() -> void:
	if stage3: stage3.queue_free()
	stage3 = null
	State.fresh()
	State.day_force = 1.0
	State.light_mood(State.MOODS.morning)
	for id in Data.items: if Data.items[id].cat in ["bed", "furn", "plant", "hang", "trinket", "rug", "poster", "shelf", "wall", "floor", "curtain", "lights", "bowl"]: State.s.inv[id] = 2
	State.s.room = STYLES.cutesy.duplicate(true)
	Main.me.go("decorate")
	await get_tree().create_timer(1.2).timeout
	var sc: Node = Main.me.scr
	var t := []
	for k in ["Furniture", "Trinkets", "Wall art", "String lights"]:
		for i in sc.TB.size(): if sc.TB[i][0] == k: sc.tab = i
		sc.fill()
		if k == "Furniture": sc.select(sc.room.find("furn"))
		if k == "Wall art": sc.choose("post_ghost")
		await get_tree().create_timer(0.9).timeout
		t.append(await snap())
	save(t, 4, "qa_room_decorate")

## The painted room behind the camera screen, for PCs and phones without a camera:  --only=camroom --resolution 1024x1024
func camroom() -> void:
	enter(STYLES.cutesy, false, 0)
	cat.visible = false
	look(Vector3(0.0, 2.1, 7.4), Vector3(0.0, 1.75, -0.4), 46)
	(await shot("morning")).save_png("res://assets/testroom.png")

# ------------------------------------------------------------------ version 3
## Draws shadows the way a phone does: small maps, few bits, no smoothing. as_v2: with the settings of the build that showed the faults.
func phone(as_v2 := false) -> void:
	var g := func(k: String, d: Variant) -> Variant:
		k = "rendering/lights_and_shadows/" + k
		return ProjectSettings.get_setting(k + ".mobile", ProjectSettings.get_setting(k, d))
	var v := get_viewport()
	RenderingServer.directional_shadow_atlas_set_size(int(g.call("directional_shadow/size", 2048)), true)
	RenderingServer.directional_soft_shadow_filter_set_quality(0 if as_v2 else int(g.call("directional_shadow/soft_shadow_filter_quality", 0)) as RenderingServer.ShadowQuality)
	RenderingServer.positional_soft_shadow_filter_set_quality(0 if as_v2 else int(g.call("positional_shadow/soft_shadow_filter_quality", 0)) as RenderingServer.ShadowQuality)
	v.positional_shadow_atlas_size = 2048
	v.positional_shadow_atlas_16_bits = true
	v.positional_shadow_atlas_quad_0 = (Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_4 if as_v2 else int(g.call("positional_shadow/atlas_quadrant_0_subdiv", 2))) as Viewport.PositionalShadowAtlasQuadrantSubdiv
	print("phone shadows: map %s, soft %s" % [g.call("directional_shadow/size", 2048), g.call("directional_shadow/soft_shadow_filter_quality", 0)])
## The places where shadows went wrong on a real phone.
func shadows() -> void:
	var v2 := "--as_v2" in OS.get_cmdline_user_args()
	phone(v2)
	var t := []
	var k := {"wall": "wall_paint", "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": [{"id": "rug_round", "x": 0.25, "z": 0.75, "r": 0.0}, {"id": "bed_basket", "x": -1.35, "z": -0.55, "r": 0.3}, {"id": "dresser_pink", "x": 1.45, "z": -1.15, "r": 0.0}, {"id": "cattree", "x": 0.25, "z": -1.05, "r": 0.0}, {"id": "snowglobe", "x": 1.15, "z": -1.10, "r": 0.0}, {"id": "lavalamp", "x": 1.60, "z": -1.10, "r": 0.0}, {"id": "shelf_books", "x": 1.5, "y": 2.45}, {"id": "post_cat", "x": 0.55, "y": 2.9}, {"id": "pl_tulip", "x": 1.75, "z": 0.1, "r": 0.0}]}
	enter(k, false, 0)
	for q in [[Vector3(0.12, 2.6, 8.1), Vector3(0.05, 1.72, -0.4), 40], [Vector3(0.4, 1.7, 4.4), Vector3(0.5, 0.25, 0.4), 34], [Vector3(1.4, 2.0, 3.2), Vector3(1.4, 1.2, -1.2), 36], [Vector3(-0.8, 2.4, 3.6), Vector3(-0.9, 1.6, -1.6), 40]]:
		look(q[0], q[1], q[2])
		t.append(await shot("afternoon"))
	save(t, 4, "qa_v3_rooms_shadow_v2" if v2 else "qa_v3_rooms_shadow")
func shadow_stores() -> void:
	var v2 := "--as_v2" in OS.get_cmdline_user_args()
	phone(v2)
	if stage3: stage3.queue_free()
	stage3 = null
	State.fresh()
	State.hatch(0)
	State.day_force = 1.0
	State.wx_force = 0
	var t := []
	for n in ["shop:0", "shop:1", "shop:2", "town"]:
		await Main.me.go(n.get_slice(":", 0), int(n.get_slice(":", 1)) if ":" in n else null, true)
		await get_tree().create_timer(1.6).timeout
		t.append(await snap())
	save(t, 4, "qa_v3_rooms_shadow_stores" + ("_v2" if v2 else ""))
# ------------------------------------------------------------------ rules: levels, lamps, rooms (works without a window too)
var good := 0
var wrong := 0
func ok(v: bool, what: String) -> void:
	if v: good += 1
	else: wrong += 1
	print("  ok   " if v else "  FAIL ", what)
func again(r: Dictionary) -> Room:                      # out to the save file and back
	var n := Room.new()
	stage3.add_child(n)
	return n.build(JSON.parse_string(JSON.stringify(r)))
func rules() -> void:
	State.fresh()
	State.hatch(0)
	State.day_force = 0.0
	State.wx_force = 0
	var keep := [Data.items.bookcase.duplicate(), Data.items.shelf_books.duplicate()]
	Data.items.bookcase.erase("top")
	Data.items.bookcase["tiers"] = [[0.08, -0.42, 0.42, -0.14, 0.17], [0.46, -0.42, 0.42, -0.14, 0.17], [0.84, -0.42, 0.42, -0.14, 0.17], [1.231, -0.42, 0.42, -0.14, 0.17]]
	Data.items.shelf_books["tiers"] = [[0.0, -0.40, 0.40, 0.02, 0.19]]
	Room._levels.clear()
	var r := {"wall": "wall_paint", "floor": "floor_wood", "curtain": "", "lights": "", "things": [{"id": "bookcase", "x": 1.0, "z": -1.25, "r": 0.0}, {"id": "shelf_books", "x": -0.4, "y": 2.4}, {"id": "dresser_pink", "x": -1.6, "z": -1.15, "r": 0.0}, {"id": "succulent", "x": -1.6, "z": -1.10, "r": 0.0}, {"id": "snowglobe", "x": 0.0, "z": 0.8, "r": 0.0}, {"id": "lavalamp", "x": -1.9, "z": -1.10, "r": 0.0}]}
	enter(r)
	var by := func(rm: Room, id: String) -> Node3D: return rm.things.filter(func(o): return o.get_meta("id") == id)[0]
	var L := Room.levels("bookcase")
	ok(L.size() == 4 and L[0].gap < 0.36 and L[3].gap == 9.0, "a case knows its levels and the headroom of each")
	var case_: Node3D = by.call(room, "bookcase")
	var globe: Node3D = by.call(room, "snowglobe")
	ok(absf((by.call(room, "succulent") as Node3D).position.y - 0.615 * Room.FS) < 0.02, "old save: a trinket without a height still stands on its dresser")
	ok(globe.position.y < 0.08, "old save: and one on the floor stays on the floor")
	var hits := 0
	for i in 4: for x in [-0.25, 0.0, 0.25]:
		var w: Vector3 = room.frame(case_) * Vector3(x, L[i].y, 0.05)
		var s := room.snap(globe, cam.unproject_position(w) + Vector2(3, -4), cam)
		if s.size() and s.node == case_ and s.lv == i and absf(s.x - w.x) < 0.05: hits += 1
	ok(hits == 12, "a finger finds each of the 4 levels at 3 places (%d of 12)" % hits)
	ok(room.snap(globe, cam.unproject_position(Vector3(-0.2, 0, 1.4)), cam).is_empty(), "far from every shelf nothing snaps")
	ok(not Room.fits("lavalamp", L[1]) and Room.fits("lavalamp", L[3]), "a lava lamp is too tall for a middle level but fits on top")
	var q := room.snap(globe, cam.unproject_position(room.frame(case_) * Vector3(0.1, L[2].y, 0.05)), cam)
	var d: Dictionary = globe.get_meta("d")
	d.merge({"x": q.x, "y": q.y + 0.005, "z": q.z}, true)
	room.place(globe)
	ok(Room.held_by(globe) == case_ and absf(globe.position.y - L[2].y * Room.FS) < 0.01, "it stands on the level it was put on")
	ok(globe.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and globe.layers == 2, "inside a shelf it costs no shadow")
	var r2 := again(room.data)
	var g2: Node3D = by.call(r2, "snowglobe")
	ok(g2.position.distance_to(globe.position) < 0.002 and Room.held_by(g2) == by.call(r2, "bookcase"), "the level survives saving and loading")
	r2.free()
	var off := globe.position - case_.position
	room.shift(case_, func(): case_.get_meta("d").x = 0.4)
	ok((globe.position - case_.position).distance_to(off) < 0.003 and Room.held_by(globe) == case_, "the case moves with everything on it")
	room.shift(case_, func(): case_.get_meta("d").r = PI / 4)
	ok(Room.held_by(globe) == case_ and absf(globe.position.y - L[2].y * Room.FS) < 0.01 and absf(float(d.r) - PI / 4) < 0.01, "and turns with it")
	room.shift(case_, func(): case_.get_meta("d").merge({"r": 0.0, "x": 1.0}, true))
	var shelf: Node3D = by.call(room, "shelf_books")
	var plant: Node3D = by.call(room, "succulent")
	var pd: Dictionary = plant.get_meta("d")
	pd.merge({"x": -0.4, "y": 2.405, "z": -1.45}, true)
	room.place(plant)
	ok(Room.held_by(plant) == shelf, "a wall shelf holds things too")
	var free := room.free_level("succulent", 0.0)
	ok(free.size() == 3, "there is a free place for the next one: %s" % [free])
	room.things.erase(shelf)
	room.data.things.erase(shelf.get_meta("d"))
	shelf.free()
	room.settle()
	ok(Room.held_by(plant) == null and float(pd.y) == 0.0 and float(pd.z) > -1.55, "its shelf is put away: it drops to the floor, clear of the wall")
	await get_tree().create_timer(0.6).timeout
	ok(plant.position.y < 0.08, "and lands there (%.2f)" % plant.position.y)
	room.things.erase(case_)
	room.data.things.erase(case_.get_meta("d"))
	case_.free()
	room.settle()
	ok(Room.held_by(globe) == null and is_finite(globe.position.y), "nothing hangs in the air when a full case goes")
	# --- lamps
	var lamp: Node3D = by.call(room, "lavalamp")
	ok(room.lamps.size() == 1 and room._sent.size() == 1 and room._sent[0][3] > 0.8, "a lamp shines at night")
	var bulb: Vector3 = room.frame(lamp) * (lamp.get_meta("lamp")[2] as Vector3)
	ok(room.lamp_at(cam.unproject_position(bulb), cam) == lamp and room.lamp_at(Vector2(5, 5), cam) == null, "a tap finds it")
	room.toggle_lamp(lamp)
	ok(int(lamp.get_meta("d").on) == 0 and room._sent.size() == 1, "a tap puts it out, gently")
	await get_tree().create_timer(0.7).timeout
	ok(room._sent.is_empty(), "and then it costs nothing")
	r2 = again(room.data)
	ok(not r2.lamp_on(by.call(r2, "lavalamp")), "off stays off after loading")
	r2.free()
	Room.lit = room
	room.toggle_lamp(lamp)
	for i in 11: room.add_thing({"id": "candelabra", "x": -2.0 + i * 0.35, "z": 0.9, "r": 0.0})
	await get_tree().create_timer(0.7).timeout
	ok(room.lamps.size() == 12 and room._sent.size() == Room.MOST, "twelve lamps glow, the eight strongest light the room")
	State.day_force = 1.0
	await get_tree().process_frame
	await get_tree().process_frame
	ok(room._sent[0][3] < 0.3, "by day they are only a hint")
	room.free()
	ok(Room.lit == null, "leaving the room clears the light")
	Data.items.bookcase = keep[0]
	Data.items.shelf_books = keep[1]
	Room._levels.clear()
	# --- three rooms
	State.s.coins = 100
	ok(not Room.unlock("den") and not Room.is_open("den") and int(State.s.coins) == 100, "the den costs more than 100 coins")
	State.s.coins = 2000
	ok(Room.unlock("den") and int(State.s.coins) == 1400 and Room.unlock("nook") and int(State.s.coins) == 500, "den 600, balcony 900")
	ok(Room.unlock("den") and int(State.s.coins) == 500, "and only paid once")
	var bad := []
	for k in ["den", "nook"]: for x in State.s.rooms[k].things: if State.placed(x.id) > State.have(x.id): bad.append(x.id)
	ok(bad.is_empty() and State.s.rooms.den.things.size() >= 3 and State.s.rooms.nook.things.size() >= 3, "they come furnished, with things you now own %s" % [bad])
	State.save_now()
	var was := JSON.stringify(State.s.rooms)
	ok(State.load_game() and JSON.stringify(State.s.rooms) == was, "all rooms are in the save")
	for k in Room.KINDS:
		State.s.where = k
		var n := Room.new()
		stage3.add_child(n)
		n.build(State.here())
		ok(n.kind == k and Room.WIN == Room.WINS[k] and n.things.size() == State.here().things.size(), "%s builds from its own layout" % k)
		if k == "nook": ok(n.wall_span("post_cat").y < -1.0 and n.wall_span("pl_ivy").y > 2.0, "pictures keep to the house wall, pots hang all along the beam")
		n.free()
	State.s.where = "room"
	Room.WIN = Room.WINS.room
	stage3.queue_free()
	stage3 = null
	await Main.me.go("home", null, true)
	for k in ["den", "nook", "room"]:
		await load("res://src/rooms_bar.gd").travel(k)
		await get_tree().create_timer(0.5).timeout
		var h: Node = Main.me.scr
		ok(State.s.where == k and h.room.kind == k and h.me != null and h.me.c.at == k, "the active cat comes along to the %s" % k)
	print("ROOM RULES %d ok, %d wrong" % [good, wrong])
	Main.me.go("study", null, true)
	await get_tree().create_timer(0.3).timeout

# ------------------------------------------------------------------ pictures for version 3
func pick(ids: Array) -> String:                     # the first that is built
	for id in ids: if Data.items.has(id) and Data.finished(id): return id
	return ""
func furnish(L: Array) -> Array:                     # [[ids], {place}]
	var o := []
	for q in L:
		var id := pick(q[0])
		if id == "": continue
		var d := {"id": id}
		d.merge(q[1])
		o.append(d)
	return o
func cosy() -> Dictionary:
	return {"wall": pick(["wall_sage", "wall_paint"]), "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": furnish([[["rug_kilim", "rug_round"], {"x": 0.25, "z": 0.75, "r": 0.0}], [["papasan", "bed_basket"], {"x": -1.45, "z": -0.65, "r": 0.4}], [["lamp_arch"], {"x": -0.55, "z": -1.15, "r": 0.0}], [["dresser_pink"], {"x": 1.45, "z": -1.15, "r": 0.0}],
		[["lamp_mushroom", "lavalamp"], {"x": 1.15, "z": -1.12, "r": 0.0}], [["lamp_tiffany", "candelabra"], {"x": 1.85, "z": -1.12, "r": 0.0}], [["lamp_neon"], {"x": 0.75, "y": 2.75}], [["lamp_salt", "candelabra"], {"x": 0.45, "z": -0.95, "r": 0.0}], [["post_cat"], {"x": 1.75, "y": 2.85}], [["pl_ivy"], {"x": 0.15, "y": 3.45}]])}
func one(k: String, r: Dictionary, sleeping := false, cat_ := 0) -> void:
	enter(r, sleeping, cat_)
	room.build(r.duplicate(true), k)
	cat.position.y = room.floor_y(cat.position.x, cat.position.z)
	if sleeping and room.find("bed"): cat.position = room.find("bed").position + Basis(Vector3.UP, room.find("bed").rotation.y) * (Room.bed_spot(room.find("bed").get_meta("id")).pos as Vector3)
func starter(k: String) -> Dictionary:
	State.fresh()
	State.s.coins = 5000
	Room.unlock(k)
	return State.s.rooms[k]
func lampsnight() -> void:
	phone()
	var t := []
	for m in ["morning", "sunset", "night"]:
		one("room", cosy(), m == "night")
		t.append(await shot(m))
	for o in room.lamps: room.toggle_lamp(o)
	t.append(await shot("night", 1.0))
	save(t, 4, "qa_v3_rooms_lamps")
func den() -> void:
	phone()
	var t := []
	for m in ["morning", "sunset", "night"]:
		one("den", starter("den"), false, 2)
		t.append(await shot(m))
	for o in room.lamps: room.toggle_lamp(o)
	t.append(await shot("night", 1.0))
	save(t, 4, "qa_v3_rooms_den")
	t = []
	for q in [["room", 3], ["den", 3], ["room", 2], ["nook", 3]]:
		State.wx_force = q[1]
		one(q[0], cosy() if q[0] == "room" else starter(q[0]))
		if q[0] != "nook": look(Vector3(-0.6, 2.6, 3.4), Vector3(-0.95, 2.35, -1.6), 40)
		t.append(await shot("afternoon"))
	State.wx_force = 0
	save(t, 4, "qa_v3_rooms_weather")
func nook() -> void:
	phone()
	var t := []
	for m in [["morning", 0], ["sunset", 0], ["night", 0], ["afternoon", 2], ["afternoon", 3]]:
		State.wx_force = m[1]
		one("nook", starter("nook"), false, 3)
		t.append(await shot(m[0]))
	State.wx_force = 0
	save(t, 5, "qa_v3_rooms_nook")
func full() -> Dictionary:                             # every shelf stocked
	State.fresh()
	var r := {"wall": "wall_paint", "floor": "floor_wood", "curtain": "cur_pink", "lights": "light_warm", "things": furnish([[["rug_round"], {"x": 0.25, "z": 0.75, "r": 0.0}], [["case_glass", "bookcase"], {"x": 1.75, "z": -1.25, "r": 0.0}], [["case_wood", "bookcase"], {"x": -0.75, "z": -1.25, "r": 0.0}], [["shelf_wave", "bookcase"], {"x": 0.62, "z": -1.25, "r": 0.0}], [["shelf_e_wood", "shelf_books"], {"x": 1.75, "y": 2.95}], [["shelf_e_goth", "shelf_games"], {"x": 0.62, "y": 2.62}]])}
	var n := Room.new()
	begin()
	stage3.add_child(n)
	n.build(r, "room")
	var ids: Array = Data.items.keys().filter(func(id): return Data.items[id].cat in ["trinket", "card"] and Data.finished(id))
	var i := 0
	for k in 60:
		if ids.is_empty(): break
		var id: String = ids[i % ids.size()]
		i += 1
		var p := n.free_level(id, 0.0)
		if p.is_empty(): continue
		var d := {"id": id, "x": p[0], "y": p[1], "z": p[2], "r": 0.0}
		r.things.append(d)
		n.add_thing(d)
	return r
## A car, a card pack and a trophy next to each other on every level it has. Returns what would not fit.
func stock(rm: Room, n: Node3D, k := 0) -> Array:
	var no := []
	var L := Room.levels(n.get_meta("id"))
	var sets := [["car_rx7", "car_r34", "car_miata", "car_f40", "car_959"], ["card_rx7", "card_r34", "card_miata", "card_f40", "card_959"], ["trophy_crashy", "trophy_tower", "trophy_zoomies", "trophy_duel"]]
	for i in L.size():
		for j in 3:
			var id: String = sets[j][(i + k) % sets[j].size()]
			var b := Data.bounds(id)
			var hw := b.size.x * 0.5
			var x := clampf(lerpf(L[i].x0, L[i].x1, [0.2, 0.53, 0.84][j]), L[i].x0 + minf(hw, (L[i].x1 - L[i].x0) / 2), L[i].x1 - minf(hw, (L[i].x1 - L[i].x0) / 2))
			var w: Vector3 = rm.frame(n) * Vector3(x, L[i].y, lerpf(L[i].z0, L[i].z1, 0.55))
			var o := rm.add_thing({"id": id, "x": 0.0, "z": 1.5, "r": 0.0})
			var s := rm.snap(o, cam.unproject_position(w), cam)
			if s.is_empty() or s.node != n or s.lv != i:
				no.append("%s level %d %s (%.2f high, room for %.2f)" % [n.get_meta("id"), i, id, b.size.y, L[i].gap])
				rm.things.erase(o)
				o.free()
				continue
			o.get_meta("d").merge({"x": s.x, "y": s.y + 0.005, "z": s.z}, true)
			rm.place(o)
			if Room.held_by(o) != n or absf(o.position.y - rm._foot(o) - w.y) > 0.012: no.append("%s level %d %s stands wrong" % [n.get_meta("id"), i, id])
			rm.data.things.append(o.get_meta("d"))
	return no
const ALL_SHELVES := ["shelf_e_wood", "shelf_e_skate", "shelf_e_goth", "shelf_e_cute", "shelf_e_y2k", "case_glass", "case_wood", "case_goth", "shelf_wave", "bookcase"]
func levels() -> void:
	phone()
	var bad := []
	var seen := 0
	for id in ALL_SHELVES:
		if not Data.finished(id):
			bad.append(id + " is not built")
			continue
		var wall: bool = Data.items[id].cat == "shelf"
		one("room", {"wall": "wall_paint", "floor": "floor_wood", "curtain": "", "lights": "", "things": [{"id": id, "x": 0.8, "y": 2.4} if wall else {"id": id, "x": 0.8, "z": -1.2, "r": 0.0}]})
		cat.position.x = -1.6
		look(Vector3(0.8, 2.0, 4.2), Vector3(0.8, 2.2 if wall else 1.0, -1.4), 40)
		seen += Room.levels(id).size()
		bad += stock(room, room.things[0], seen)
	ok(bad.is_empty(), "car, card and trophy on all %d levels of %d shelves and cases" % [seen, ALL_SHELVES.size()])
	for b in bad: print("       ", b)
func filled() -> void:
	phone()
	var t := []
	var base := {"wall": "wall_paint", "floor": "floor_wood", "curtain": "", "lights": ""}
	for q in [[["shelf_e_wood", 0.35, 3.3], ["shelf_e_goth", 1.65, 3.05], ["shelf_e_skate", 0.35, 2.1], ["shelf_e_y2k", 1.65, 1.75], ["shelf_e_cute", 0.35, 1.05]], [["case_glass", 0.45], ["case_wood", 1.65]], [["case_goth", 0.3], ["shelf_wave", 1.6]], [["bookcase", 1.0]]]:
		var L := []
		for s in q: L.append({"id": s[0], "x": s[1], "y": s[2]} if s.size() > 2 else {"id": s[0], "x": s[1], "z": -1.2, "r": 0.0})
		one("room", base.merged({"things": L}))
		cat.visible = false
		var up: float = 2.3 if q[0].size() > 2 else 1.35
		look(Vector3(1.0, up, 5.4), Vector3(1.0, up, -1.5), 40)
		var k := 0
		for n in room.things.duplicate():
			for b in stock(room, n, k): print("       ", b)
			k += 2
		await shot("morning", 0.1)
		t.append(await shot("morning"))
		count("stocked %s, %d things" % [q[0][0], room.things.size()])
	save(t, 4, "qa_v3_rooms_filled")
	State.fresh()
	one("room", cosy())
	await shot("night")
	count("cosy room")
	one("nook", starter("nook"))
	await shot("night")
	count("balcony")
	one("den", starter("den"))
	await shot("night")
	count("den")
func count(what: String) -> void:
	print("DRAW %s: %d calls, %dk triangles" % [what, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
func screens() -> void:                                # the pill in the real screens
	phone()
	if is_instance_valid(stage3): stage3.free()
	stage3 = null
	State.day_force = 0.45
	State.fresh()
	State.hatch(0)
	State.s.coins = 5000
	Room.unlock("den")
	Room.unlock("nook")
	var t := []
	for q in [["home", "room"], ["home", "den"], ["home", "nook"], ["decorate", "den"], ["camera", "nook"]]:
		State.s.where = q[1]
		State.cat().at = q[1]
		await Main.me.go(q[0], null, true)
		await get_tree().create_timer(1.6).timeout
		t.append(await snap())
	save(t, 5, "qa_v3_rooms_screens")


## A finger moves things about in the real screen.
func drags() -> void:
	State.fresh()
	State.hatch(0)
	State.s.items = State.s.items if State.s.has("items") else {}
	var shelf := pick(["shelf_e_wood", "shelf_books"])
	State.s.room.things = furnish([[["bookcase"], {"x": 1.0, "z": -1.25, "r": 0.0}], [[shelf], {"x": 0.3, "y": 2.7}], [["snowglobe"], {"x": 0.0, "z": 0.8, "r": 0.0}], [["lavalamp"], {"x": -0.8, "z": 0.8, "r": 0.0}]])
	State.s.where = "room"
	await Main.me.go("decorate", null, true)
	await get_tree().create_timer(0.3).timeout
	var s: Node = Main.me.scr
	var by := func(id: String) -> Node3D: return s.room.things.filter(func(o): return o.get_meta("id") == id)[0]
	var globe: Node3D = by.call("snowglobe")
	var mid := func(n: Node3D) -> Vector2: return s.cam.unproject_position(n.global_transform * Data.bounds(n.get_meta("id")).get_center())
	var move := func(n: Node3D, to: Vector2) -> void:
		var p: Vector2 = mid.call(n)
		s.fingers = {0: p}
		s.press(0, p)
		for i in 12:
			var q := p.lerp(to, (i + 1) / 12.0)
			s.fingers[0] = q
			s.drag(0, q, (to - p) / 12.0)
		s.release(0, to)
		s.fingers = {}
	var case_: Node3D = by.call("bookcase")
	var top: Dictionary = Room.levels("bookcase").back()
	var foot_to_mid: Vector2 = mid.call(globe) - s.cam.unproject_position(s.foot(globe))
	move.call(globe, s.cam.unproject_position(s.room.frame(case_) * Vector3(0.05, top.y, 0.02)) + foot_to_mid)
	ok(Room.held_by(globe) == case_, "dragged onto the bookcase it stands there")
	var y0 := globe.position.y
	var x0: float = globe.position.x - case_.position.x
	move.call(case_, mid.call(case_) + Vector2(-150, 60))
	ok(Room.held_by(globe) == case_ and absf(globe.position.y - y0) < 0.01 and absf(globe.position.x - case_.position.x - x0) < 0.01 and case_.position.x < 0.9, "dragging the bookcase takes it along")
	s.select(case_)
	s.away()
	await get_tree().create_timer(0.7).timeout
	ok(Room.held_by(globe) == null and globe.position.y < 0.08, "bookcase put away: it stands on the floor")
	var lamp: Node3D = by.call("lavalamp")
	s.select(lamp)
	ok(s.tools_.get_child(2).visible, "a lamp has a switch")
	s.lamp()
	ok(int(State.s.room.things.filter(func(d): return d.id == "lavalamp")[0].on) == 0, "and it is saved")
	var big := s.get_viewport().get_visible_rect().size as Vector2
	for i in 60:                                         # rough hands
		var L: Array = s.room.things.filter(func(o): return is_instance_valid(o))
		if L.is_empty(): break
		move.call(L[i % L.size()], Vector2(randf() * big.x, randf() * big.y * 0.7))
	var out: Array = s.room.things.filter(func(o): return absf(o.position.x) > 2.45 or o.position.y < -0.05 or o.position.y > 4.2 or o.position.z < -1.75 or o.position.z > 2.0)
	ok(out.is_empty() and s.room.things.size() == State.s.room.things.size(), "60 wild drags: everything is still in the room")
	for i in s.TB.size():
		s.tab = i
		s.fill()
	ok(true, "all tabs open")
	print("DRAGS %d ok, %d wrong" % [good, wrong])
## Pale things right beside a lit lamp and in the light of the window: they must keep their colour.
func pale() -> void:
	phone()
	var t := []
	for m in ["morning", "sunset", "night"]:
		one("room", {"wall": "wall_sage", "floor": "floor_wood", "curtain": "", "lights": "", "things": furnish([[["desk_wood", "desk_study"], {"x": -0.55, "z": -1.05, "r": 0.0}], [["pc_ibm"], {"x": -0.55, "y": 1.2, "z": -1.05, "r": 0.0}], [["lamp_edison", "lamp_mushroom"], {"x": 0.12, "y": 1.2, "z": -1.05, "r": 0.0}], [["lamp_salt"], {"x": 0.95, "z": 0.1, "r": 0.0}]])}, false, 1)
		cat.position = Vector3(0.40, room.floor_y(0.40, 0.25), 0.25)
		look(Vector3(-0.1, 2.2, 5.0), Vector3(-0.1, 1.35, -0.6), 40)
		t.append(await shot(m))
	for o in room.lamps: room.toggle_lamp(o)
	t.append(await shot("night", 1.0))
	save(t, 4, "qa_v3_rooms_pale")
	await seats()
## Frames a second in the real home screen, in every room, with full shelves and every lamp on.
func fps() -> void:
	var r := full()
	if is_instance_valid(stage3): stage3.free()
	stage3 = null
	State.hatch(0)
	State.s.coins = 5000
	State.day_force = 0.0
	Room.unlock("den")
	Room.unlock("nook")
	State.s.room = r
	var night: Array = cosy().things.filter(func(d): return Room.lamp_of(d.id).size())
	r.things.append_array(night)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for k in Room.KINDS:
		State.s.where = k
		State.cat().at = k
		await Main.me.go("home", null, true)
		await get_tree().create_timer(1.5).timeout
		var t0 := Time.get_ticks_msec()
		var f := 0
		while Time.get_ticks_msec() - t0 < 3000:
			await get_tree().process_frame
			f += 1
		print("FPS %s: %d, %d things, %d lamps" % [k, f / 3, Main.me.scr.room.things.size(), Main.me.scr.room.lamps.size()])
		count(k)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED)
## Cats in the seats that were only worked out from sizes.
func seats() -> void:
	phone()
	var t := []
	one("room", {"wall": "wall_sage", "floor": "floor_wood", "curtain": "", "lights": "", "things": furnish([[["chair_leather"], {"x": 0.9, "z": -0.9, "r": -0.15}]])}, false, 0)
	var ch := room.things[0]
	var q := Room.bed_spot("chair_leather")
	cat.position = ch.position + Basis(Vector3.UP, ch.rotation.y) * (q.pos as Vector3)
	cat.rotation.y = ch.rotation.y + 0.3
	cat.play("sleep", 0)
	look(Vector3(0.5, 2.0, 3.4), Vector3(0.9, 0.85, -0.9), 38)
	t.append(await shot("morning"))
	for k in ["desk_wood", "desk_goth", "desk_skate", "desk_cute"]:
		if not Data.finished(k): continue
		one("room", {"wall": "wall_sage", "floor": "floor_wood", "curtain": "", "lights": "", "things": furnish([[[k], {"x": 0.9, "z": -1.05, "r": 0.0}], [["pc_ibm"], {"x": 1.45, "y": 1.2, "z": -1.05, "r": 0.0}]])}, false, 1)
		var s: Dictionary = Room.perch(k)[1]
		cat.position = room.things[0].position + (s.pos as Vector3)
		cat.rotation.y = 0.2
		look(Vector3(0.7, 2.3, 3.6), Vector3(0.9, 1.15, -1.0), 42)
		t.append(await shot("morning"))
	save(t, t.size(), "qa_v3_rooms_seats")


## A finger on each lamp of the real home screen: off, on and off again, each time with its picture at night.
func tap() -> void:
	phone()
	if is_instance_valid(stage3): stage3.free()
	stage3 = null
	State.fresh()
	State.hatch(0)
	State.day_force = 0.0
	State.s.room = {"wall": "wall_sage", "floor": "floor_wood", "curtain": "", "lights": "", "things": furnish([[["rug_kilim"], {"x": 0.0, "z": 0.75, "r": 0.0}], [["lamp_arch"], {"x": 0.72, "z": -1.20, "r": 0.0, "on": 0}]])}
	await Main.me.go("home", null, true)
	var h = Main.me.scr
	await get_tree().create_timer(1.2).timeout
	var t := []
	for want in [false, true, false]:
		if want or t.size() == 2:
			var n: Node3D = h.room.lamps[0]
			var p: Vector2 = h.cam.unproject_position(h.room.frame(n) * (n.get_meta("lamp")[2] as Vector3))
			for down in [true, false]:
				var e := InputEventScreenTouch.new()
				e.position = get_viewport().get_screen_transform() * p
				e.pressed = down
				Input.parse_input_event(e)
				await get_tree().create_timer(0.08).timeout
		await get_tree().create_timer(1.6).timeout
		var lit: bool = h.room.lamp_on(h.room.lamps[0])
		var strength := float(h.room._sent[0][3]) if h.room._sent.size() and h.room._sent[0] else 0.0
		ok(lit == want and int(h.room.lamps[0].get_meta("d").on) == int(want) and (strength > 0.5) == want, "a tap: the lamp is %s, its light is %.2f" % ["on" if want else "off", strength])
		if DisplayServer.get_name() == "headless":
			t.append(null)
			continue
		await RenderingServer.frame_post_draw
		t.append(get_viewport().get_texture().get_image())
	if t[0]: save(t, 3, "qa_v3_rooms_tap")
## A desk full of cars, whatever order they were saved in and with or without a height.
func deskcars() -> void:
	var wrong := []
	for first in [true, false]: for y in [null, 0.87, 0.83, 0.90]:
		var L := []
		for i in 5:
			var d := {"id": ["car_rx7", "car_r34", "car_miata", "car_f40", "car_959"][i], "x": 0.6 + 0.22 * i, "z": -1.05, "r": 0.35}
			if y != null: d.y = y
			L.append(d)
		if first: L.push_front({"id": "desk_wood", "x": 1.05, "z": -1.05, "r": 0.0})
		else: L.append({"id": "desk_wood", "x": 1.05, "z": -1.05, "r": 0.0})
		one("room", {"wall": "wall_sage", "floor": "floor_wood", "curtain": "", "lights": "", "things": L})
		for n in room.things: if n.get_meta("id").begins_with("car_") and (n.position.y < 0.8 or not n.visible or Room.held_by(n) == null): wrong.append([n.get_meta("id"), "desk first" if first else "desk last", y, n.position.y])
	ok(wrong.is_empty(), "loose cars stand on the desk in every saved order %s" % str(wrong))
