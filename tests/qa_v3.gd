extends "res://tests/qa_shots.gd"
## The seven sheets of the v3 brief:  bash tools/qa_v3.sh   (or --test=qa_v3 --only=wearables,collectibles,join)
## wearables and collectibles are photographed here. icons and blink come from qa_icons and qa_fit.
## join lays the finished pictures of the other picture tests side by side for rooms, stores, care and games.
const LOOKS := [
	["collar on Spooks", {"neck": "collar_bell"}, "head"], ["pearls on Spooks", {"neck": "pearls"}, "chest"], ["chain on Spooks", {"neck": "chain_heart"}, "chest"],
	["angel wings", {"back": "wings_angel"}, "back"], ["bat wings", {"back": "wings_bat"}, "back"], ["cyber wings", {"back": "wings_cyber"}, "back"], ["bee wings", {"back": "wings_bee"}, "back"], ["clockwork wings", {"back": "wings_steam"}, "back"],
	["heart glasses", {"face": "shades_heart"}, "head"], ["vault suit", {"body": "vault_suit"}, "all"], ["bee", {"body": "bee_tunic", "back": "wings_bee", "head": "bee_hood"}, "all"], ["night dragon", {"body": "dragon_hoodie", "head": "dragon_hood"}, "all"],
	["bread slice", {"head": "bread"}, "head"], ["cream beanie", {"head": "beanie_cream"}, "head"], ["plum beanie", {"head": "beanie_plum"}, "head"], ["steampunk", {"head": "tophat_steam", "body": "vest_steam", "back": "wings_steam"}, "all"], ["aviator", {"head": "aviator_steam", "body": "vest_steam"}, "all"],
	["house of the lion", {"body": "robe_gryff", "neck": "scarf_gryff", "head": "hat_gryff"}, "all"], ["house of the snake", {"body": "robe_slyth", "neck": "scarf_slyth", "head": "hat_slyth"}, "all"], ["house of the raven", {"body": "robe_raven", "neck": "scarf_raven", "head": "hat_raven"}, "all"], ["house of the badger", {"body": "robe_huffle", "neck": "scarf_huffle", "head": "hat_huffle"}, "all"]]
const CARS := ["rx7", "r34", "miata", "f40", "959"]
var missing := []
func _ready() -> void:
	var only := "wearables,collectibles,join"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--only="): only = a.trim_prefix("--only=")
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	for k in only.split(","): await call(k)
	print("QA_V3 ", "missing: " + ", ".join(missing) if missing else "complete")
	get_tree().quit()
func has(id: String) -> bool:
	if Data.items.has(id) and Data.finished(id): return true
	if not id in missing: missing.append(id)
	return false
## Every look on a sleek grown cat and on Spooks: sitting from the front, walking from behind.
func wearables() -> void:
	begin()
	var t := []
	for L in LOOKS:
		var w := {}
		for s in L[1]: if has(L[1][s]): w[s] = L[1][s]
		for q in ([[4, 2], [4, 0]] if "Spooks" in L[0] else [[0, 2], [4, 1]]):
			var c := Cat3D.make(q[0], q[1], w)
			stage3.add_child(c)
			c.auto_emote = false
			for v in ([["sit", 2.55], ["walk", 2.0]] if L[2] == "back" else [["sit", -0.42], ["walk", 0.9]]):
				c.play(v[0], 0)
				c.rotation.y = v[1]
				await get_tree().create_timer(0.35).timeout
				c._bt = -1.0
				var h := c.head_pos()
				if L[2] == "head": look(h + Vector3(0, 0.40, 3.6), h + Vector3(0, 0.02, 0), 25)
				elif L[2] == "chest": look(h + Vector3(0, 0.10, 3.4), h + Vector3(0, -0.36, 0), 22)
				else: look(Vector3(0, 1.3, 5.6), Vector3(0, 0.72 if q[1] else 0.55, 0), 26)
				for i in 2: await get_tree().process_frame
				t.append(await snap())
			c.queue_free()
	save(t, 8, "qa_v3_wearables_fix")
func prop_shot(id: String, way: Vector3, fill := 1.0) -> Image:
	var n := Data.prop(id)
	stage3.add_child(n)
	var b := Data.bounds(id)
	var hung: bool = Data.items.has(id) and Room.hung(id)
	var f := Data.tiled("wall_cream" if hung and Data.has_tile("wall_cream") else "floor_wood", Rect2(-6, -6, 12, 12))
	if hung: f.position.z = b.position.z - 0.001
	else:
		f.rotation.x = -PI / 2
		f.position.y = b.position.y - 0.001
	stage3.add_child(f)
	look(b.get_center() + way.normalized() * b.size.length() * 3.1 * fill, b.get_center(), 18)
	await get_tree().create_timer(0.12).timeout
	var im := await snap()
	n.free()
	f.free()
	return im
## A room corner as the player would build it, seen from the player's side.
func room_shot(things: Array, from: Vector3, to: Vector3, fov: float) -> Image:
	var r := Room.new()
	stage3.add_child(r)
	r.build({"wall": "wall_paint", "floor": "floor_wood", "curtain": "", "lights": "", "things": things.filter(func(x): return has(x.id))})
	look(from, to, fov)
	await get_tree().create_timer(0.4).timeout
	var im := await snap()
	r.queue_free()
	return im
func collectibles() -> void:
	begin()
	var t := []
	for k in CARS: if has("car_" + k): t.append(await prop_shot("car_" + k, Vector3(-0.75, 0.38, 1.0), 0.95))
	for k in CARS: if has("card_" + k): t.append(await prop_shot("card_" + k, Vector3(-0.28, 0.14, 1.0)))
	for id in ["polybius", "beanbag", "papasan", "guitar_stand", "guitar_wall", "clock_gear", "lamp_edison", "pc_ibm", "pc_modern", "pc_x220t", "trophy_crashy", "trophy_tower", "trophy_zoomies", "trophy_duel", "gachapon"]:
		if id == "gachapon" or has(id): t.append(await prop_shot(id, Vector3(-0.45, 0.35, 1.0)))
	# shelves stocked through the room's own rules
	for s in ["shelf_e_wood", "shelf_e_y2k", "case_glass", "case_wood", "shelf_wave"]:
		if not has(s): continue
		var wall: bool = Data.items[s].cat == "poster" or Room.hung(s)
		var r := Room.new()
		stage3.add_child(r)
		r.build({"wall": "wall_paint", "floor": "floor_wood", "curtain": "", "lights": "", "things": [{"id": s, "x": 0.0, "y": 1.6, "z": -1.2, "r": 0.0}]})
		var ids := ["car_rx7", "trophy_tower", "car_f40", "card_r34", "mini_ramen", "car_miata", "trophy_crashy", "mini_ufo", "car_959", "card_miata", "car_r34", "mini_luna", "trophy_zoomies"]
		for i in 13:
			if not has(ids[i]): continue
			var p := r.free_level(ids[i], 0.0)
			if not p.is_empty(): r.add_thing({"id": ids[i], "x": p[0], "y": p[1], "z": p[2], "r": 0.0})
		look(Vector3(0.35, 1.95 if wall else 1.5, 2.6), Vector3(0, 1.72 if wall else 1.0, -1.3), 21 if wall else 34)
		await get_tree().create_timer(0.4).timeout
		t.append(await snap())
		r.queue_free()
	for q in [["desk_wood", "pc_ibm"], ["desk_cute", "pc_modern"], ["desk_goth", "pc_x220t"]]:
		t.append(await room_shot([{"id": q[0], "x": 0.0, "z": -0.9, "r": 0.0}, {"id": q[1], "x": 0.1, "z": -0.9, "r": 0.0}, {"id": "lamp_edison", "x": -0.8, "z": -0.95, "r": 0.0}], Vector3(0.3, 2.0, 3.4), Vector3(0, 0.95, -0.9), 30))
	t.append(await room_shot([{"id": "papasan", "x": -0.3, "z": -0.6, "r": 0.3}, {"id": "lamp_arch", "x": -1.3, "z": -1.0, "r": 0.0}], Vector3(0.2, 1.9, 3.8), Vector3(-0.5, 0.8, -0.7), 38))
	save(t, 7, "qa_v3_collectibles")
const JOIN := {
	"rooms_balcony": ["rooms_lamps", "rooms_den", "rooms_nook", "fun_birds", "rooms_filled", "art_rooms_morning", "art_rooms_night"],
	"stores_gacha": ["world_town_day", "world_town_night", "world_signs", "world_gacha", "world_shop0", "world_shop1", "world_shop2"],
	"care_games": ["care_feeding", "care_water", "care_bubbles", "games_tower", "games_howto", "games_duel"]}
func join() -> void:
	for k in JOIN:
		var rows := []
		var h := 0
		for f in JOIN[k]:
			var p := ProjectSettings.globalize_path("res://evidence/qa_v3_%s.png" % f)
			if not FileAccess.file_exists(p):
				missing.append(f)
				continue
			var im := Image.load_from_file(p)
			im.convert(Image.FORMAT_RGB8)
			im.resize(2000, im.get_height() * 2000 / im.get_width(), Image.INTERPOLATE_LANCZOS)
			rows.append(im)
			h += im.get_height()
		if rows.is_empty(): continue
		var cols := [[0, []], [0, []]]                          # two columns, so the sheet stays readable
		for im in rows:
			var c: Array = cols[0] if cols[0][0] <= h / 2 - im.get_height() / 3 else cols[1]
			c[1].append([im, c[0]])
			c[0] += im.get_height()
		var o := Image.create(4000 if cols[1][0] else 2000, maxi(cols[0][0], cols[1][0]), false, Image.FORMAT_RGB8)
		for i in 2: for q in cols[i][1]: o.blit_rect(q[0], Rect2i(0, 0, 2000, q[0].get_height()), Vector2i(i * 2000, q[1]))
		o.save_png("res://evidence/qa_v3_%s.png" % k)
