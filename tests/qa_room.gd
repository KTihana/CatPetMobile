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
		cat.position = Vector3(0.25, 0, 0.75)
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
		var c: String = Data.items[id].cat
		if c in ["wall", "floor"]:
			if not Data.has_tile(id): bad.append("no tile " + id)
		elif c in ["curtain", "lights"] or c in ["bed", "furn", "plant", "hang", "trinket", "rug", "poster", "shelf"]:
			if not Data.has_model(id): bad.append("no model " + id)
			elif c not in ["curtain", "lights"]:
				var o := room.add_thing({"id": id, "x": 0.5, "z": 0.2, "r": 0.0})
				var b := Data.bounds(id)
				if Room.hung(id):
					if b.position.z < -0.012: bad.append("%s goes %.3f into the wall" % [id, -b.position.z])
				elif absf(b.position.y) > 0.012: bad.append("%s stands at %.3f" % [id, b.position.y])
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
	for k in [1, 3, 5, 9]:
		sc.tab = k
		sc.fill()
		if k == 1: sc.select(sc.room.find("furn"))
		if k == 5: sc.choose("post_ghost")
		await get_tree().create_timer(0.9).timeout
		t.append(await snap())
	save(t, 4, "qa_room_decorate")

## The painted room behind the camera screen, for PCs and phones without a camera:  --only=camroom --resolution 1024x1024
func camroom() -> void:
	enter(STYLES.cutesy, false, 0)
	cat.visible = false
	look(Vector3(0.0, 2.1, 7.4), Vector3(0.0, 1.75, -0.4), 46)
	(await shot("morning")).save_png("res://assets/testroom.png")
