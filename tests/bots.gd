extends Node
## Each game is played by its bot until it ends, several times, at speed.
func _ready() -> void:
	seed(11)
	State.fresh()
	State.hatch(1)
	State.cat().grown = 2
	var only := ""
	var runs := 3
	var ts := 4.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="): only = a.trim_prefix("--only=")
		if a.begins_with("--runs="): runs = a.trim_prefix("--runs=").to_int()
	for g in load("res://src/screens/games.gd").G:
		if only != "" and not (g[0] in only.split(",")): continue
		var out := []
		for r in runs:
			await Main.me.go("game:" + g[0], "games", true)
			var s: Game = Main.me.scr
			s.auto = true
			Engine.time_scale = ts if g[0] != "beat" else 1.0
			var t0 := s.time
			while s.state != 2 and s.time - t0 < 200: await get_tree().process_frame
			out.append("%d in %ds%s" % [s.score, s.time - t0, "" if s.state == 2 else " (still going)"])
			Engine.time_scale = 1.0
			if s.state == 2: await get_tree().create_timer(1.3).timeout
			if g[0] == "beat": break
		print("%-8s %s  coins today %d" % [g[0], "; ".join(out), int(State.s.day_coins)])
		State.s.day_coins = 0
	get_tree().quit()
