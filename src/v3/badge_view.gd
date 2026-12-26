extends RefCounted
## The tabs of the Cat Diary: moments, photos, badges.
const Moments := preload("res://src/v3/moments.gd")
const NAMES := ["Moments", "Photos", "Badges"]
static func tabs(now: int, home: Screen) -> Control:
	var o := []
	for i in NAMES.size():
		o.append(UI.button(NAMES[i], func() -> void:
			if i == now: return
			Main.me.close_sheet()
			show(i, home), [UI.PINK, UI.SKY, UI.GOLD][i] if i == now else Color("eadff2"), 38))
	return UI.row(o, 14)
static func show(i: int, home: Screen) -> void:
	match i:
		0: home.diary()
		1: load("res://src/v3/scrapbook.gd").album(home)
		2: badges(home)
static func badges(home: Screen) -> void:
	var col: VBoxContainer = Main.me.sheet("")
	col.add_child(tabs(2, home))
	var L := Badges.list()
	var n := L.filter(func(b): return b.done).size()
	col.add_child(UI.label("%d of %d badges" % [n, L.size()], 40, UI.DIM))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 18)
	for b in L: g.add_child(_one(b))
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(820, clampf(home.size().y * 0.56, 500, 1160))
	sc.add_child(g)
	col.add_child(sc)
	col.add_child(UI.button("Close", Main.me.close_sheet, UI.LILAC))
static func _one(b: Dictionary) -> Control:
	var done: bool = b.done
	var im := UI.image(b.icon if UI.icon(b.icon) else "ic_star", 128)
	im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	if not done: im.modulate = Color(0.42, 0.36, 0.52, 0.42)
	var how := UI.wrap(UI.label(b.text, 28, UI.DIM), 330)
	how.custom_minimum_size.y = 72
	var v := UI.column([im, UI.wrap(UI.label(b.name, 36, UI.ROSE if done else UI.INK), 330), how], 4)
	if done:
		var r := Moments.reward(b.reward)
		r.custom_minimum_size.y = 60
		for k in r.find_children("*", "TextureRect", true, false): k.custom_minimum_size = Vector2(56, 56)
		if r is TextureRect: r.custom_minimum_size = Vector2(56, 56)
		for k in r.get_children(): if k is TextureRect: k.custom_minimum_size = Vector2(56, 56)
		for k in r.find_children("*", "Label", true, false): k.add_theme_font_size_override("font_size", 28)
		v.add_child(r)
	else:
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = b.need
		bar.value = b.have
		bar.custom_minimum_size = Vector2(300, 30)
		bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", UI.box(Color("e4d8ef"), 15, 4, 0, 0, 0))
		bar.add_theme_stylebox_override("fill", UI.box(UI.GOLD, 15, 4, 0, 0, 0))
		v.add_child(UI.column([bar, UI.label("%d / %d" % [b.have, b.need], 28, UI.DIM)], 0))
	var p := UI.panel(v, Color("fff1c4") if done else Color("f6eef8"))
	p.add_theme_stylebox_override("panel", UI.box(Color("fff1c4") if done else Color("f6eef8"), 28, 5, 5, 14, 14))
	p.custom_minimum_size = Vector2(394, 330)
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	return p
