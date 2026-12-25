extends "res://tests/qa_shots.gd"
## Shops and town: pictures of each (evidence/qa_stores_town.png) and every item opened, tried on and bought in its shop.
##   --test=qa_world [--only=shops,town,items]
var both := []
func still(secs: float) -> void: await get_tree().create_timer(secs).timeout
func rich() -> void:
	State.test_mode = true
	State.fresh()
	State.hatch(0).grown = 2
	State.s.coins = 9999999
func shops() -> void:
	rich()
	State.day_force = 1.0
	State.wx_force = 0
	var t := []
	var want := [["bed", "furn", "poster"], ["head", "body", "back"], ["food", "toy", "bowl"]]
	for w in 3:
		await Main.me.go("shop", w)
		await still(2.6)
		t.append(await snap())
		for k in want[w]:
			var id: String = Data.by_cat[k].filter(func(i): return int(Data.items[i].price) > 0)[1 if k != "back" else 0]
			Main.me.scr.pick(id)
			await still(1.9)
			t.append(await snap())
	for i in [0, 1, 4, 6, 8, 9]: both.append(t[i])
	State.cat().grown = 0                    # and a kitten on the podium
	await Main.me.go("shop", 1)
	await still(2.6)
	t.append(await snap())
	for id in ["helm_rosso" if Data.items.has("helm_rosso") else Data.by_cat["head"][1], Data.by_cat["body"][3], Data.by_cat["back"][2]]:
		Main.me.scr.pick(id)
		await still(1.9)
		t.append(await snap())
	save(t, 4, "qa_stores")
func town() -> void:
	rich()
	var t := []
	for v in [[1.0, 0], [0.0, 0]]:
		State.day_force = v[0]
		State.wx_force = v[1]
		for x in ([0.0, 4.35, 8.7, 13.05, 17.4, 21.75, 26.1, 30.4] if v[0] > 0.5 else [0.0, 8.7, 13.05, 32.6]):
			var S = load("res://src/screens/town.gd")
			if Main.me.name_now == "town": Main.me.scr.x = x
			S.last_x = x
			await Main.me.go("town")
			await still(1.2)
			t.append(await snap())
	save(t, 4, "qa_town")
	if both.size(): save(both + [t[1], t[4], t[8], t[9]], 5, "qa_stores_town")
	State.day_force = -1.0
	State.wx_force = -1
func items() -> void:
	rich()
	var seen := {}
	var bad := []
	for w in 3:
		await Main.me.go("shop", w)
		await still(0.2)
		var sh = Main.me.scr
		for tb in sh.TB[w].size():
			sh.tab = tb
			sh.unpick()
			sh.fill()
			for id in sh.list():
				var have: int = State.have(id)
				sh.pick(id)
				await get_tree().process_frame
				if sh.sel != id or sh.card == null: bad.append(id + " did not open")
				if w == 1 and sh.c.wear.get(Data.items[id].cat) != id: bad.append(id + " not tried on")
				if have == 0 or not sh.single(id):
					sh.buy()
					if State.have(id) <= have: bad.append(id + " not bought")
				seen[id] = true
				await get_tree().process_frame
	for id in Data.items: if int(Data.items[id].price) > 0 and not seen.has(id): bad.append(id + " is in no shop")
	print("gd: qa_world items: %d opened, tried and bought, %d problems %s" % [seen.size(), bad.size(), bad])
func tap(p: Vector3) -> void:
	var s = Main.me.scr
	var q: Vector2 = s.cam.unproject_position(p)
	s.press(0, q)
	s.release(0, q)
## Taps where a finger would: doors, neighbours, goods, the keeper, Buy and Back.
func taps() -> void:
	rich()
	var bad := []
	var T = load("res://src/screens/town.gd")
	State.cat().grump = false
	for i in T.BL.size():
		T.last_x = maxf(0.0, T.GAP * i - 1.0)
		if Main.me.name_now == "town": Main.me.scr.x = T.last_x
		await Main.me.go("town")
		await still(0.3)
		for f in Main.me.scr.folk: f.c.position.y += 50.0      # nobody in front of the door for this one
		tap(Vector3(T.GAP * i + T.DOOR, 0.9, T.HZ + 1.05))
		await still(3.4)
		var want: String = T.BL[i][2]
		if Main.me.name_now != want: bad.append("door %d led to %s" % [i, Main.me.name_now])
	T.last_x = T.GAP * 0.5
	await Main.me.go("town")
	await still(0.6)
	var f: Dictionary = Main.me.scr.folk[1]
	tap(f.c.position + Vector3(0, 0.55, 0))
	await still(0.2)
	if f.c.anim != "wave": bad.append("the neighbour did not wave")
	for w in 3:
		await Main.me.go("shop", w)
		await still(2.6)
		var s = Main.me.scr
		var hit := 0
		for g in s.slots.duplicate():
			if not is_instance_valid(g.node): continue
			var q: Vector2 = s.cam.unproject_position(g.p)
			if not Rect2(Vector2(20, 160), s.size() - Vector2(40, 560)).has_point(q): continue
			s.press(0, q)
			s.release(0, q)
			if s.sel != "": hit += 1
			s.unpick()
			s.fill()
			await still(1.6)
			break
		if hit == 0: bad.append("nothing on the shelves of shop %d could be tapped" % w)
		var id: String = s.list(0)[0]
		s.pick(id)
		await still(0.4)
		s.back()
		if s.sel != "" or Main.me.name_now != "shop": bad.append("Back did not put the item away")
		State.s.coins = 0
		State.s.inv.erase(id)
		s.pick(id)
		s.buy()
		if State.have(id) > 0: bad.append("bought without coins")
		State.s.coins = 9999999
		s.back()
		s.back()
		await still(0.6)
		if Main.me.name_now != "town": bad.append("Back did not lead to town")
	print("gd: qa_world taps: %d problems %s" % [bad.size(), bad])
