extends Node
## Two copies on one computer meet in the park, duel over the network, play again, and one leaves.
## --test=net_duel --name=A   and   --test=net_duel --name=B
var nm := "A"
func say(t: String) -> void: print(nm, " ", t)
func until(f: Callable, secs: float) -> bool:
	var t := 0.0
	while not f.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > secs: return false
	return true
func duel() -> Node: return Main.me.scr if Main.me.name_now == "game:duel" and not Main.me.busy else null
func _ready() -> void:
	for a in OS.get_cmdline_user_args(): if a.begins_with("--name="): nm = a.trim_prefix("--name=")
	State.fresh()
	State.s.id = 1111 if nm == "A" else 2222
	State.hatch(0 if nm == "A" else 4)
	State.cat().grown = 2
	State.cat().name = "Cat" + nm
	await Main.me.go("meet", null, true)
	if not await until(func(): return Net.peers.size() > 0, 15): return bad("nobody came")
	say("met " + str(Net.peers.values()[0].card.name))
	await get_tree().create_timer(1.0).timeout
	var id: String = Net.peers.keys()[0]
	if nm == "A": Main.me.scr.challenge()
	else:
		if not await until(func(): return Main.me.dialogs.get_child_count() > 0, 10): return bad("no invitation")
		say("was invited")
		Net.invite(id)
		Main.me.scr.fight(id)
	if not await until(func(): return duel() != null, 10): return bad("no duel")
	var d := duel()
	say("ready screen up, attacker is " + ("me" if d.H.atk == 0 else "them"))
	await get_tree().create_timer(0.5 if nm == "A" else 1.4).timeout          # one is ready earlier
	d.start()
	if nm == "A" and d.state != 0: return bad("started before the other was ready")
	d.auto = true
	for round_ in 2:
		if not await until(func(): return d.state == 2, 240): return bad("the duel never ended")
		say("round %d: me %d, them %d after %d turns, %d ms there and back" % [round_ + 1, d.H.pts[0], d.H.pts[1], d.H.turn, d.rtt * 1000])
		await get_tree().create_timer(1.5).timeout
		if round_ == 0:
			d.again()
			if not await until(func(): return d.state == 1, 10): return bad("no rematch")
			say("rematch")
	if nm == "A": d.quit()
	else:
		if not await until(func(): return not is_instance_valid(d) or d.gone, 12): return bad("never noticed the goodbye")
		say("saw them leave")
	await get_tree().create_timer(1.5).timeout
	say("fine, now at " + Main.me.name_now)
	get_tree().quit()
func bad(w: String) -> void:
	say("FAILED: " + w)
	get_tree().quit(1)
