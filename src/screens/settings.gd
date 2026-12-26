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
		col.add_child(pick("Weather city", func(d):
			var i := 0
			for k in State.cities.size(): if State.cities[k][0] == S.city: i = k
			S.city = State.cities[posmod(i + d, State.cities.size())][0]
			State.s.wx.at = 0
			State._http.cancel_request()
			get_tree().create_timer(1.2).timeout.connect(State.fetch_weather), func(): return S.city))
		col.add_child(pick("Shivers below", func(d): S.cold = clampi(int(S.cold) + d, -15, 20), func(): return "%d°" % int(S.cold)))
	col.add_child(cheats())
	col.add_child(UI.row([UI.button("Reset / Start Over", reset, UI.ROSE), UI.button("About", about, UI.LILAC)], 24))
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
	sheet = p
	list = sc
## The phone's keyboard must not cover the code box: the list makes room and shows it.
var sheet: Control
var list: ScrollContainer
var _kb := 0.0
func tick(_dt: float) -> void:
	var px := DisplayServer.virtual_keyboard_get_height() if DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD) else 0
	var kb := float(px) * size().y / maxf(1.0, float(DisplayServer.window_get_size().y))
	if is_equal_approx(kb, _kb) or sheet == null: return
	_kb = kb
	sheet.offset_bottom = -maxf(30.0 + UI.safe().w, kb + 16.0)
	if kb > 0.0 and code_box and code_box.has_focus(): list.ensure_control_visible.call_deferred(code_box.get_parent().get_parent())
## Coins and stars flying up in front of everything.
func shower(pics: Array, n: int) -> void:
	for i in n:
		var im := UI.image(pics[i % pics.size()], randf_range(56, 120))
		im.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ui.add_child(im)
		im.set_as_top_level(true)
		var from := Vector2(size().x * randf_range(0.35, 0.65), size().y * 0.80)
		var v := Vector2(randf_range(-560, 560), randf_range(-2100, -1100))
		var spin := randf_range(-5, 5)
		im.position = from
		var tw := im.create_tween()
		tw.tween_method(func(t: float) -> void:
			im.position = from + v * t + Vector2(0, 1500) * t * t
			im.rotation = spin * t
			im.modulate.a = clampf((1.5 - t) * 4.0, 0.0, 1.0), 0.0, 1.5, 1.5).set_delay(randf() * 0.15)
		tw.tween_callback(im.queue_free)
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
# --- cheat codes: a box in the list, always ready for the next one
var code_box: LineEdit
func cheats() -> Control:
	code_box = LineEdit.new()
	code_box.placeholder_text = "Type a code"
	code_box.max_length = 24
	code_box.custom_minimum_size = Vector2(500, 96)
	code_box.alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_box.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_DEFAULT
	code_box.text_submitted.connect(func(_t): cheat())
	var go := UI.button("Use it", cheat, UI.MINT, 46)
	code_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return UI.panel(UI.column([UI.row([UI.image("ic_star", 64), UI.label("Cheat Codes", 48, UI.ROSE), UI.image("ic_star", 64)], 14), UI.row([code_box, go], 20)], 14), Color("fff0c2"))
func cheat() -> void:
	if code_box.text.strip_edges() == "": return code_box.grab_focus()
	var got := State.cheat(code_box.text)
	code_box.release_focus()
	if got.is_empty():
		Sfx.play("no")
		Main.me.toast("That code doesn't do anything", "ic_close")
		return
	Sfx.buzz(80)
	if got.has("rare"):
		code_box.text = ""
		Sfx.play("gift")
		shower(["ic_star"], 26)
		Main.me.toast("Starlight aligned! Your next new cat will be rare!", "ic_star", 3.6)
		return
	Sfx.play("buy")                                  # the code stays in the box: tap again for more
	Sfx.play("coin")
	shower(["ic_coin", "ic_coin", "ic_star"], 32)
	Main.me.toast("Cha-ching! +%s coins!" % _thousands(got.coins), "ic_coin", 2.4)
static func _thousands(n: int) -> String: return "%d,%03d" % [n / 1000, n % 1000] if n >= 1000 else str(n)

# --- a brand-new game, asked twice
func reset() -> void:
	Main.me.ask("Reset / Start Over", "Start a brand-new game? This resets your cats, rooms, and coins.", "Start over", _sure, "Keep playing", true)
func _sure() -> void:
	var who: Array = State.s.cats.map(func(c): return String(c.name))
	var names: String = "Your cat" if who.is_empty() else who[0] if who.size() == 1 else "%s and %s" % [", ".join(who.slice(0, -1)), who[-1]]
	var c := Main.me.sheet("Really start over?")
	if who.size(): c.add_child(UI.row(State.s.cats.map(func(q): return UI.image("cat_%d" % int(q.kind), 170)), 16))
	c.add_child(UI.wrap(UI.label("%s will wave goodbye, and the diary goes too. This can't be undone.\nPhotos in the camera album stay.\nYour sound settings stay as they are." % names, 42), 800))
	c.add_child(UI.button("Keep playing", Main.me.close_sheet, UI.MINT, 54))
	c.add_child(UI.button("Yes, Reset Everything", func() -> void:
		Main.me.close_sheet()
		State.reset()
		Sfx.play("gift", 0.8)
		Main.me.go("hatch"), UI.ROSE, 46))
