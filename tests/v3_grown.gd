extends Node
## The "grew up" card waits for lessons, scenes and visitors, and still comes afterwards.  Needs a window: --test=v3_grown
var bad := 0
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func ok(c: bool, t: String) -> void:
	print(("  ok   " if c else "  FAIL ") + t)
	if not c: bad += 1
func why(h) -> String:
	var p: Pet = h.me
	return "mode '%s' lights %s busy %s sheets %d hold %s stroking %s lock '%s' fun.busy %s event '%s' held %s hunters %d anim %s moving %s seat %s asleep %s" % [h.mode, h.lights, Main.me.busy, Main.me.dialogs.get_child_count(), h.hold, h.stroking, p.lock, h.fun.busy, h.fun.events.now, h.fun.toys.held, h.fun.toys.hunters.size(), p.a.anim, p.moving, not p.seat.is_empty(), p.sleeping()]
func titles() -> String:
	var o := ""
	for l in Main.me.dialogs.find_children("*", "Label", true, false): o += l.text + " | "
	return o.left(160)
func _ready() -> void:
	seed(5)
	await get_tree().process_frame
	for gap in [0.3, 1.0, 1.45, 1.6]:
		for what in ["lesson", "butterfly"]:
			State.fresh()
			var c: Dictionary = State.hatch(1)
			c.born = State.now() - 86400 * 20
			c.bond = 9999.0
			c.seen_grown = 1
			for k in 6: c.need[k] = 85.0
			State.s.hello = State.today()
			State.s.gift = State.now()
			State.day_force = 0.9
			State.wx_force = 0
			Main.me.go("home", null, true)
			for i in 200:
				await get_tree().process_frame
				if not Main.me.busy and Main.me.scr.name != "" and Main.me.scr.fun: break
			var h = Main.me.scr
			c.seen_grown = 2
			await w(3.0)
			c.seen_grown = 1
			State.s.badge_new = []
			while Main.me.dialogs.get_child_count(): 
				Main.me.close_sheet()
				await w(0.5)
			h._grown()
			await w(gap)
			if Main.me.dialogs.get_child_count():
				print("       the card was already there after %.2f s: fine" % gap)
				Main.me.close_sheet()
				await w(0.5)
				continue
			if what == "lesson": h.fun.tricks()
			else: h.fun.events.start("butterfly")
			var seen := ""
			for i in 16:
				await w(0.5)
				if Main.me.dialogs.get_child_count() and seen == "": seen = titles()
				if what == "butterfly" and h.fun.events.now == "": break
			ok(seen == "" and int(c.seen_grown) == 1, "%s begun after %.2f s: nothing opens over it %s" % [what, gap, seen])
			if what == "lesson": h.stop_mode()
			else: h.fun.events.stop()
			var t := 0.0
			while int(c.seen_grown) == 1 and t < 30.0:
				await w(0.5)
				t += 0.5
				if t in [10.0, 29.0]: print("       still waiting: ", why(h))
			ok(int(c.seen_grown) == 2 and titles().contains("grew up"), "and the card comes %.1f s after it" % t)
			Main.me.close_sheet()
			await w(0.5)
	print("V3 GROWN: %d failed" % bad)
	get_tree().quit()
