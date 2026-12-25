extends Node
## Rematch over Wi-Fi when messages come early, late or get lost. --test=duel_rules
func _ready() -> void:
	State.fresh()
	State.hatch(0)
	await Main.me.go("game:duel", {"net": "x"}, true)
	var d: Node = Main.me.scr
	var bad := 0
	var fresh := func(): return d.state == 1 and d.P[0].pts == 0 and d.P[1].pts == 0
	var check := func(ok: bool, w: String) -> int:
		print("ok   " if ok else "FAIL ", w)
		return 0 if ok else 1
	d.set_process(false)
	d.start()
	d.age = 20.0
	d.P[0].pts = 6
	d.heard("x", 5, 0, 0)
	d.heard("x", 6, 7, 7)
	bad += check.call(d.state == 2, "the last hit arrives late and still ends the round")
	d.again()
	bad += check.call(fresh.call(), "a rematch asked for before our round ended is remembered")
	d.heard("x", 6, 7, 7)
	bad += check.call(fresh.call(), "an old score cannot end the new round")
	d.age = 1.0
	d.heard("x", 5, 0, 0)
	bad += check.call(fresh.call() and not d.rematch_you and d.answered == 1.0, "a friend who missed our answer is told again")
	d.age = 1.2
	d.heard("x", 5, 0, 0)
	bad += check.call(d.answered == 1.0, "but not in a flood")
	d.state = 2
	d.beat = 0.1
	d.silent = 0.0
	d.tick(0.2)
	bad += check.call(d.beat > 0.5 and d.silent > 0.1, "phones keep telling each other the score after a round")
	print("duel rules: ", "all fine" if bad == 0 else "%d FAILED" % bad)
	get_tree().quit(bad)
