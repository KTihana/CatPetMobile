extends Screen
func setup() -> void:
	var q := Data.tiled("wall_lilac", Rect2(-8, -8, 16, 16))
	q.position.z = -2
	add_child(q)
	show_coins = false
	header("Settings")
	var S: Dictionary = State.s.set
	var col := UI.column([], 24)
	if State.has_cat():
		var e := LineEdit.new()
		e.text = State.cat().name
		e.max_length = 12
		e.custom_minimum_size.x = 460
		e.alignment = HORIZONTAL_ALIGNMENT_CENTER
		e.text_changed.connect(func(t): if t.strip_edges() != "":
			State.cat().name = t.strip_edges()
			State.touch())
		col.add_child(line("Cat's name", e))
	col.add_child(slide("Music", "music"))
	col.add_child(slide("Sounds", "sound"))
	col.add_child(tog("Quiet mode", "quiet", "No sound at all"))
	col.add_child(tog("Vibration", "haptics", "Purrs, landings and bites"))
	col.add_child(tog("Tilt", "tilt", "Peek round the room"))
	col.add_child(tog("Camera", "cam", "Photos with your cat"))
	col.add_child(tog("Retro pixels", "retro", "The chunky look of the first Cat Pet"))
	col.add_child(pick("Asks for care", func(d): S.attention = posmod(int(S.attention) + d, 3), func(): return ["Rarely", "Sometimes", "Often"][int(S.attention)]))
	col.add_child(pick("Bedtime", func(d): S.bed = posmod(int(S.bed) + d * 15, 1440), func(): return "%02d:%02d" % [int(S.bed) / 60, int(S.bed) % 60]))
	col.add_child(pick("Wakes up", func(d): S.wake = posmod(int(S.wake) + d * 15, 1440), func(): return "%02d:%02d" % [int(S.wake) / 60, int(S.wake) % 60]))
	if State.weather_on:
		col.add_child(tog("Real weather", "weather", "Off means a starry sky"))
		col.add_child(pick("Town", func(d):
			var i := 0
			for k in State.cities.size(): if State.cities[k][0] == S.city: i = k
			S.city = State.cities[posmod(i + d, State.cities.size())][0]
			State.s.wx.at = 0
			State._http.cancel_request()
			get_tree().create_timer(1.2).timeout.connect(State.fetch_weather), func(): return S.city))
		col.add_child(pick("Shivers below", func(d): S.cold = clampi(int(S.cold) + d, -15, 20), func(): return "%d°" % int(S.cold)))
	col.add_child(UI.row([UI.button("Redeem code", redeem, UI.GOLD), UI.button("About", about, UI.LILAC)], 24))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(960, 0)
	var p := UI.panel(sc)
	p.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	p.offset_top = 180 + UI.safe().y
	p.offset_left = 30
	p.offset_right = -30
	p.offset_bottom = -30 - UI.safe().w
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	for n in col.find_children("*", "Button", true, false): n.mouse_filter = Control.MOUSE_FILTER_PASS
	ui.add_child(p)
func leave() -> void: State.save_now()
func line(t: String, c: Control, sub := "") -> Control:
	var l := UI.label(t, 44)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var v := UI.column([l], 0)
	if sub != "":
		var s := UI.label(sub, 30, UI.DIM)
		s.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		v.add_child(s)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return UI.row([v, c], 16)
func slide(t: String, k: String) -> Control:
	var h := HSlider.new()
	h.min_value = 0
	h.max_value = 1
	h.step = 0.05
	h.value = State.s.set[k]
	h.custom_minimum_size = Vector2(460, 70)
	h.value_changed.connect(func(v):
		State.s.set[k] = v
		Sfx.volumes()
		if k == "sound": Sfx.play("move")
		State.touch())
	return line(t, h)
func tog(t: String, k: String, sub := "") -> Control:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(170, 90)
	var show_ := func():
		b.text = "On" if State.s.set[k] else "Off"
		UI.tint_button(b, UI.MINT if State.s.set[k] else UI.GREY)
	show_.call()
	b.pressed.connect(func():
		State.s.set[k] = not State.s.set[k]
		show_.call()
		Sfx.volumes()
		Sfx.play("ok")
		if k == "retro": Main.me.retro()
		if k == "haptics": Sfx.buzz(80)
		if k == "weather" and State.s.set[k]: State.fetch_weather()
		State.touch())
	return line(t, b, sub)
func pick(t: String, ch: Callable, get_: Callable) -> Control:
	var l := UI.label(get_.call(), 40)
	l.custom_minimum_size.x = 270
	var f := func(d: int):
		ch.call(d)
		l.text = get_.call()
		State.touch()
	return line(t, UI.row([UI.button("‹", f.bind(-1), UI.LILAC, 48), l, UI.button("›", f.bind(1), UI.LILAC, 48)], 6))
func about() -> void:
	var c := Main.me.sheet("Cat Pet")
	c.add_child(UI.wrap(UI.label("By KittyCo. Version %s.\n\nWeather by Open-Meteo.com (CC BY 4.0).\nLetters: Lilita One, by Juan Montoreano (OFL).\nMade with Godot Engine (MIT).\n\nNo adverts, no tracking, no account. Your cats, photos and sounds stay on this phone." % ProjectSettings.get_setting("application/config/version"), 38), 800))
	c.add_child(UI.button("Close", Main.me.close_sheet, UI.LILAC))
func redeem() -> void:
	var c := Main.me.sheet("Redeem code")
	var e := LineEdit.new()
	e.placeholder_text = "Type a code"
	e.max_length = 24
	e.custom_minimum_size.x = 640
	e.alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(e)
	var use := func():
		var n := State.redeem(e.text)
		if n == 0:
			Sfx.play("no")
			Main.me.toast("That code doesn't do anything", "ic_close")
			return
		Main.me.close_sheet()
		Sfx.play("buy")
		Sfx.buzz(80)
		fx.burst(cam.project_position(size() / 2, 5), ["ic_coin", "ic_star"], 40, 3.4, 4, 0.24)
		Main.me.toast("+%d coins!" % n, "ic_coin", 2.6)
	e.text_submitted.connect(func(_t): use.call())
	c.add_child(UI.button("Redeem", use, UI.MINT, 54))
