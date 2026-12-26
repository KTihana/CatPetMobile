extends "res://tests/qa_wear.gd"
## The clothes of v3 on every age and build, and the full wardrobe:  --test=qa_wear3 --only=sizes,screen,sets [--ids=a,b] [--pose=sit,walk,loaf]
const KINDS := [[0, 0], [4, 0], [0, 1], [4, 1], [0, 2], [4, 2]]          # orange is sleek, spooks fluffy
func _ready() -> void:
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	for k in opt("only", "sizes,screen").split(","): await call(k)
	get_tree().quit()
## One row for each piece: six cats. Turned a little further each time, so that every side is seen.
func sizes() -> void:
	begin()
	var ids := opt("ids", "").split(",")
	for ps in opt("pose", "sit,walk,loaf").split(","):
		var t := []
		var n := 0
		for id in ids:
			for k in KINDS:
				var w := {}
				for x in id.split("+"): if x != "none": w[Data.items[x].cat] = x
				var c := Cat3D.make(k[0], k[1], w)
				stage3.add_child(c)
				c.auto_emote = false
				c.play(ps, 0)
				c.rotation.y = [0.45, -0.7, 1.45, 2.5, 0.2, -1.6][n % 6] if opt("turn", "") == "" else float(opt("turn", "0"))
				n += 1
				await get_tree().create_timer(0.22).timeout
				c._bt = -1.0
				var y: float = [0.46, 0.62, 0.66][k[1]]
				look(Vector3(0, y + 0.42, 5.0), Vector3(0, y - 0.02, 0), [18.0, 23.0, 24.0][k[1]])
				await get_tree().process_frame
				await get_tree().process_frame
				t.append(await snap())
				c.free()
			n += 1
		save(t, int(opt("cols", "6")), "%s_%s" % [opt("out", "o_sizes"), ps])
## The wardrobe with everything in it.
func screen() -> void:
	if not State.has_cat(): State.hatch(0)
	State.cat().stage = 2
	for id in Data.items: if Data.items[id].cat in Data.SLOTS and Data.finished(id): State.s.inv[id] = 1
	await Main.me.go("wear", null, true)
	var scr: Node = Main.me.scr
	var t := []
	for q in [[0, "", "hat_gryff"], [0, "steampunk", "aviator_steam"], [3, "", "wings_steam"], [4, "", "raincoat"], [4, "magic", "robe_raven"], [2, "magic", "scarf_slyth"]]:
		scr.tab = q[0]
		scr.style = q[1]
		scr.put(q[2])
		scr.turn()
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		t.append(get_viewport().get_texture().get_image())
	save(t, 3, "qa_v3_wear_screen")
	for sl in Data.SLOTS: print("gd: ", sl, " ", scr.owned(sl).size(), " pieces")
## Whole outfits on a sleek grown-up and on Spooks: sitting, walking, from behind.
const SETS := {"magic": ["hat_gryff+robe_gryff+scarf_gryff+glasses_round", "hat_slyth+robe_slyth+scarf_slyth", "hat_raven+robe_raven+scarf_raven", "hat_huffle+robe_huffle+scarf_huffle"],
	"stories": ["bee_hood+bee_tunic+wings_bee", "dragon_hood+dragon_hoodie", "vault_suit", "bread+chain_heart"],
	"steam": ["tophat_steam+vest_steam+wings_steam", "aviator_steam+vest_steam+wings_steam", "rainhat+raincoat", "raincoat+umbrella"],
	"style": ["shades_visor+jacket_holo+wings_cyber", "skirt_y2k+chain_heart", "coat_goth+tophat_steam", "beanie_plum+skirt_goth"],
	"street": ["varsity", "vest_cargo+shades_visor", "beanie_cream+hoodie_ribbon", "skirt_cute+chain_heart"]}
func sets() -> void:
	for g in opt("sets", ",".join(SETS.keys())).split(","):
		begin()
		var t := []
		for s in SETS[g]:
			var w := {}
			for x in s.split("+"): w[Data.items[x].cat] = x
			for k in [0, 4]:
				var c := Cat3D.make(k, 2, w)
				stage3.add_child(c)
				c.auto_emote = false
				for q in [["sit", 0.35], ["walk", 1.0], ["stand", 2.55]]:
					c.play(q[0], 0)
					c.rotation.y = q[1]
					await get_tree().create_timer(0.35).timeout
					c._bt = -1.0
					look(Vector3(0, 1.22, 5.6), Vector3(0, 0.76, 0), 24)
					await get_tree().process_frame
					await get_tree().process_frame
					t.append(await snap())
				c.free()
		save(t, 6, "qa_v3_wear_" + g)
## Close looks on kitten, teen and grown-up, sleek and fluffy: front sitting, behind and above sitting and standing, side.
func close() -> void:
	for id in opt("ids", "vault_suit").split(","):
		begin()
		var t := []
		for v in [["sit", 0.35, 0.35, 0.40], ["sit", 2.9, 2.6, 0.45], ["stand", 2.9, 3.2, 0.50], ["walk", 1.35, 0.5, 0.45], ["sleep", 0.35, 2.2, 0.28], ["sleep", 2.4, 2.2, 0.28]]:
			for k in KINDS:
				var w := {}
				for x in id.split("+"): if x != "none": w[Data.items[x].cat] = x
				var c := Cat3D.make(k[0], k[1], w)
				stage3.add_child(c)
				c.auto_emote = false
				c.play(v[0], 0)
				c.rotation.y = v[1]
				await get_tree().create_timer(0.3).timeout
				c._bt = -1.0
				var g: float = [0.72, 0.9, 1.0][k[1]]
				look(Vector3(0, (v[3] + v[2]) * g, 4.6), Vector3(0, v[3] * g, 0), (15.0 if v[0] != "sleep" else 21.0) * g)
				await get_tree().process_frame
				await get_tree().process_frame
				t.append(await snap())
				c.free()
		save(t, 6, "qa_v3_wear_close_" + id.replace("+", "_"))
