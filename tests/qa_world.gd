extends "res://tests/qa_shots.gd"
## Shops, town and the capsule machine: pictures of each (evidence/qa_v3_world_*.png) and every item opened, tried on and bought in its shop.
##   --test=qa_world [--only=shops,town,signs,specials,gacha,fit,items,taps] [--phone]     --phone: the shadow map a phone gets
var both := []
func still(secs: float) -> void: await get_tree().create_timer(secs).timeout
func rich() -> void:
	State.test_mode = true
	State.fresh()
	State.hatch(0).grown = 2
	State.s.coins = 9999999
	if "--phone" in OS.get_cmdline_user_args(): RenderingServer.directional_shadow_atlas_set_size(2048, false)
func by_day(day := 1.0, wx := 0) -> void:
	State.day_force = day
	State.wx_force = wx
func shop(w: int) -> Node:
	await Main.me.go("shop", w)
	await still(2.6)
	return Main.me.scr
## Each shop as you come in, then one thing from several drawers.
func shops() -> void:
	rich()
	by_day()
	var want := [["bed", "@tech", "@lamps", "@shelves", "trinket", "poster", "rug"], ["head", "body", "back", "neck", "face"], ["food", "toy", "bowl", "@cars", "@cars"]]
	for w in 3:
		var sh: Node = await shop(w)
		var t := [await snap()]
		var n := 0
		for k in want[w]:
			for i in sh.TB[w].size(): if k in sh.TB[w][i][1]: sh.tab = i
			sh.unpick()
			sh.fill()
			var l: Array = sh.list()
			if l.is_empty(): continue
			sh.pick(l[-1] if n % 2 else l[mini(1, l.size() - 1)])
			n += 1
			await still(2.0)
			t.append(await snap())
		save(t, 4, "qa_v3_world_shop%d" % w)
func town() -> void:
	rich()
	var S = load("res://src/screens/town.gd")
	for v in [[1.0, 0, "day"], [0.0, 0, "night"]]:
		by_day(v[0], v[1])
		var t := []
		for x in [0.0, 4.35, 7.55, 8.7, 13.05, 17.4, 21.75, 30.4]:
			if Main.me.name_now == "town": Main.me.scr.x = x
			S.last_x = x
			await Main.me.go("town")
			await still(1.2)
			t.append(await snap())
		save(t, 4, "qa_v3_world_town_" + v[2])
	by_day(-1.0, -1)
## The four fronts that changed, close up and without cats in the way.
func signs() -> void:
	rich()
	by_day()
	await Main.me.go("town")
	var s = Main.me.scr
	s.set_process(false)
	s.ui.visible = false
	s.c.visible = false
	for f in s.folk: f.c.visible = false
	var t := []
	for i in 4:
		s.sky.position.x = i * s.GAP
		s.aim(Vector3(i * s.GAP + 0.1, 2.0, 7.6), Vector3(i * s.GAP + 0.1, 2.0, 0), 36)
		s.cam.transform = s.cam_base
		await still(0.4)
		t.append(await snap())
	s.aim(Vector3(1.7, 1.7, 3.2), Vector3(0.8, 1.05, -0.6), 36)
	s.cam.transform = s.cam_base
	await still(0.4)
	t.append(await snap())
	s.aim(Vector3(7.9, 1.5, 3.3), Vector3(7.55, 0.8, -0.4), 36)
	s.cam.transform = s.cam_base
	await still(0.4)
	t.append(await snap())
	save(t, 3, "qa_v3_world_signs")
func specials() -> void:
	rich()
	var t := []
	for v in [[1.0, 2], [0.0, 0]]:
		by_day(v[0], v[1])
		for w in 3:
			var sh: Node = await shop(w)
			t.append(await snap())
			if sh.season != "":
				sh.pick(sh.special)
				await still(1.9)
				t.append(await snap())
	save(t, 4, "qa_v3_world_specials")
	by_day(-1.0, -1)
## One capsule from coin to prize, then the collection.
func gacha() -> void:
	rich()
	by_day()
	seed(4)
	await Main.me.go("gacha")
	await still(1.2)
	var s = Main.me.scr
	var t := [await snap()]
	s.pay()
	await still(0.62)
	t.append(await snap())
	await still(1.5)
	t.append(await snap())
	var mid: Vector2 = s.cam.unproject_position(s.box.position + s.hub)
	s.press(0, mid + Vector2(150, 0))
	for i in 150:                                   # a finger going round
		if s.phase != "crank": break
		var p := mid + Vector2.from_angle(i * 0.12) * 150.0
		s.drag(0, p, Vector2(10, 10))
		await get_tree().process_frame
		if i == 30: t.append(await snap())
	s.release(0, mid)
	if s.phase != "roll": print("gd: qa_world gacha: the crank did not finish")
	await still(0.45)
	t.append(await snap())
	await still(2.2)
	t.append(await snap())
	s.open()
	await still(0.62)
	t.append(await snap())
	await still(1.3)
	t.append(await snap())
	s.collection()
	await still(0.6)
	t.append(await snap())
	Main.me.close_sheet()
	var before: int = State.s.gacha.pulls
	for k in 24:                                    # and a good many more, quickly
		s.again()
		s.pay()
		s.to("crank")
		s.wind(s.TURN)
		s.to("tap")
		await s.open()
		await get_tree().process_frame
	if int(State.s.gacha.pulls) != before + 24: print("gd: qa_world gacha: %d of 24 capsules" % (int(State.s.gacha.pulls) - before))
	await still(1.4)
	t.append(await snap())
	s.again()
	State.s.coins = 3
	s.pay()
	if s.phase != "ready": print("gd: qa_world gacha: played without coins")
	await still(0.4)
	t.append(await snap())
	save(t, 4, "qa_v3_world_gacha")
## Every finished thing of the given drawers on show: --only=fit --ids=a,b,c
func fit() -> void:
	rich()
	by_day()
	var ids := []
	for a in OS.get_cmdline_user_args(): if a.begins_with("--ids="): ids = a.trim_prefix("--ids=").split(",")
	var S = load("res://src/screens/shop.gd")
	var t := []
	for w in 3:
		var mine := ids.filter(func(i): return S.shop_of(i) == w and Data.finished(i))
		if mine.is_empty(): continue
		var sh: Node = await shop(w)
		for id in mine:
			sh.pick(id)
			await still(1.7)
			t.append(await snap())
	if t.size(): save(t, mini(5, t.size()), "qa_v3_world_fit")
func items() -> void:
	rich()
	var seen := {}
	var bad := []
	for q in 6:
		var w := q % 3
		by_day(0.0 if q > 2 else 1.0, 2 if q < 3 else 0)       # rain by day, then a clear night
		await Main.me.go("shop", w)
		await still(0.2)
		var sh = Main.me.scr
		for tb in sh.TB[w].size():
			sh.tab = tb
			sh.unpick()
			sh.fill()
			for id in sh.list():
				if seen.has(id): continue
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
	for id in Data.items: if int(Data.items[id].price) > 0 and Data.finished(id) and not seen.has(id): bad.append(id + " is in no shop")
	for id in seen: if Data.items[id].get("only", "") in ["gacha", "trophy", "badge"]: bad.append(id + " must not be sold")
	by_day(1.0, 0)
	for w in 3:
		await Main.me.go("shop", w)
		for tb in Main.me.scr.TB[w].size(): for id in Main.me.scr.list(tb): if Data.items[id].has("only"): bad.append(id + " is sold on a dry day")
		if Data.items.get(Main.me.scr.today_special(w), {}).has("only"): bad.append("a seasonal thing is today's special")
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
		if want == "game:duel":                      # asks first against whom
			if Main.me.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree()).size() < 2: bad.append("the duel door shows no choice")
			Main.me.close_sheet()
			await still(0.5)
			continue
		if Main.me.name_now != want: bad.append("door %d led to %s" % [i, Main.me.name_now])
	T.last_x = T.GX - 1.0
	if Main.me.name_now == "town": Main.me.scr.x = T.last_x
	await Main.me.go("town")
	await still(0.3)
	for f in Main.me.scr.folk: f.c.position.y += 50.0
	tap(Vector3(T.GX, 0.8, T.GZ + 0.4))
	await still(2.6)
	if Main.me.name_now != "gacha": bad.append("the capsule machine led to " + Main.me.name_now)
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
