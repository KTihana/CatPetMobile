class_name Game
extends Screen
## Shared rules of every mini game: get ready, score, lives, combo, pause, result, coins.
var gid := ""
var tune := "theme"
var score := 0
var lives := 3
var combo := 0
var best_combo := 0
var state := 0                 # 0 get ready, 1 playing, 2 over
var how := ""
var how_icon := ""             # ic_tilt, ic_mic...: shown with the hint
var paused := false
var per_coin := 20.0           # points for one coin
var half := Vector2(2.8, 5)
var lab: Label
var com: Label
var hearts: HBoxContainer
var ready_box: Control
var auto := false              # tests let the game play itself
var show_lives := true
var pause_b: Button
var ended := 0.0

func setup() -> void:
	show_coins = false
	var sf := UI.safe()
	lab = UI.label("0", 110, Color.WHITE, 26)
	lab.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	lab.offset_left = -300
	lab.offset_right = 300
	lab.offset_top = 20 + sf.y
	lab.offset_bottom = 150 + sf.y
	ui.add_child(lab)
	com = UI.label("", 56, UI.GOLD, 18)
	com.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	com.offset_left = -300
	com.offset_right = 300
	com.offset_top = 145 + sf.y
	com.offset_bottom = 215 + sf.y
	ui.add_child(com)
	hearts = UI.row([], 2)
	hearts.position = Vector2(28 + sf.x, 40 + sf.y)
	ui.add_child(hearts)
	pause_b = UI.button("", pause, UI.LILAC, 44, "ic_pause")
	ui.add_child(pause_b)
	pause_b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE)
	pause_b.offset_left -= 26 + sf.z
	pause_b.offset_right -= 26 + sf.z
	pause_b.offset_top += 26 + sf.y
	pause_b.offset_bottom += 26 + sf.y
	Sfx.music(tune)
	build()
	draw_lives()
	var pic := how_picture()
	var col := UI.column(([pic] if pic else []) + [UI.wrap(UI.label(how, 50 if not pic else 42), 700)], 16)
	if how_icon != "": col.add_child(UI.image(how_icon, 170))
	more(col)
	col.add_child(UI.label("Tap to start", 44, UI.ROSE))
	ready_box = UI.full(CenterContainer.new())
	ready_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := UI.panel(col)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ready_box.add_child(p)
	ui.add_child(ready_box)
func build() -> void: pass                     # override
func how_picture() -> Control: return null     # override: the controls, drawn, above the words
func more(_col: VBoxContainer) -> void: pass    # override: buttons under the picture
func play(_dt: float) -> void: pass            # override
func begin() -> void: pass                     # override
func bot(_dt: float) -> void: pass             # override: plays for tests
func down(_i: int, _p: Vector2) -> void: pass
func move(_i: int, _p: Vector2, _rel: Vector2) -> void: pass
func up(_i: int, _p: Vector2) -> void: pass
func idle(_dt: float) -> void: pass            # runs before and after play too

## Look straight at a field at least 5.6 wide and 10 tall, whatever the phone's shape.
func field(y := 0.0) -> void:
	var a := size().x / size().y
	var h := maxf(5.0, 2.8 / a)
	half = Vector2(h * a, h)
	aim(Vector3(0, y, h / tan(deg_to_rad(20))), Vector3(0, y, 0), 40)
func at(p: Vector2) -> Vector3: return on_plane(p, Plane(Vector3.BACK, 0))
## A model scaled so its longest side is s, centred on its own middle.
func fit(id: String, s: float) -> Node3D:
	var b := Data.bounds(id)
	var k := s / maxf(b.size.x, maxf(b.size.y, b.size.z))
	var n := Node3D.new()
	var m := Data.prop(id, k)
	m.position = -b.get_center() * k
	n.add_child(m)
	return n
## Load models and wallpapers before the game starts, and draw each once far below, so nothing hitches in play.
func warm(ids: Array, rooms := []) -> void:
	var h := Node3D.new()
	for i in ids.size():
		var m := Data.prop(ids[i], 0.02)
		m.position = Vector3((i % 8) * 0.03 - 0.1, 0, -1.2 - (i / 8) * 0.03)
		h.add_child(m)
	for r in rooms:
		for id in r:
			if id is String and Data.has_tile(id):
				var t := Data.tiled(id, Rect2(0, 0, 0.01, 0.01))
				t.position = Vector3(0, 0, -1.3)
				h.add_child(t)
	cam.add_child(h)
	get_tree().create_timer(0.25).timeout.connect(h.queue_free)
func flat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	return m
## A countdown in the corner for the timed games.
func clock_label() -> Label:
	var l := UI.label("", 64, Color.WHITE, 18)
	l.position = Vector2(40, 40 + UI.safe().y)
	ui.add_child(l)
	return l
func my_cat(sc := 1.0) -> Cat3D:
	var c := Cat3D.from_state(State.cat())
	c.scale = Vector3.ONE * sc
	add_child(c)
	return c
func press(i: int, p: Vector2) -> void:
	if paused: return
	if state == 0 and time > 0.25: start()
	elif state == 1: down(i, p)
func drag(i: int, p: Vector2, rel: Vector2) -> void: if state == 1 and not paused: move(i, p, rel)
func release(i: int, p: Vector2) -> void: if state == 1 and not paused: up(i, p)
func start() -> void:
	state = 1
	ready_box.queue_free()
	ready_box = null
	Sfx.play("ok")
	begin()
func tick(dt: float) -> void:
	if paused: return
	if auto and state == 0 and time > 0.3: start()
	if state == 1:
		if auto: bot(dt)
		play(dt)
	idle(dt)
	lab.text = str(score)
func add(n: int, p := Vector3.INF, word := "") -> void:
	score += n
	if p != Vector3.INF: fx.word(p, word if word != "" else "+%d" % n, UI.GOLD if n >= 0 else UI.ROSE, 80)
func hit_combo() -> void:
	combo += 1
	best_combo = maxi(best_combo, combo)
	com.text = "%d combo!" % combo if combo > 1 else ""
	if combo > 1: UI.pop(com)
	if combo in [10, 25, 50]: Sfx.play("combo")
func no_combo() -> void:
	combo = 0
	com.text = ""
func draw_lives() -> void:
	for c in hearts.get_children(): c.queue_free()
	if show_lives: for i in lives: hearts.add_child(UI.image("ic_love", 64))
func lose_life(w := 0.8) -> void:
	lives -= 1
	draw_lives()
	no_combo()
	shake = w
	Sfx.play("hit")
	Sfx.buzz(180, 1.0)
	if lives <= 0: over()
func pause() -> void:
	if state == 2 or paused: return
	paused = true
	var c := Main.me.sheet("Paused", func(): paused = false)
	c.add_child(UI.button("Keep going", func(): (Main.me.dialogs.get_child(-1).get_meta("cancel") as Callable).call(), UI.MINT, 56))
	c.add_child(UI.button("Leave", quit, UI.PINK, 50))
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_PAUSED and state == 1: pause()
func back() -> void:
	if state == 2 or state == 0: quit()
	else: pause()
func quit() -> void:
	Main.me.close_sheet()
	Main.me.go(arg if arg is String and arg in ["town", "friends"] else "games")
## Wishes, badges and trophies hear about every finished game.
func played(points: int) -> void:
	State.note("game", {"name": gid, "score": points})
	if ResourceLoader.exists("res://src/v3/trophies.gd"): load("res://src/v3/trophies.gd").check(gid, points)
func over(title := "Well played!") -> void:
	if state == 2: return
	state = 2
	ended = time
	pause_b.visible = false
	var old := int(State.s.best.get(gid, 0))
	var rec := score > old
	if rec: State.s.best[gid] = score
	State.s.plays[gid] = int(State.s.plays.get(gid, 0)) + 1
	var got := State.earn(clampi(int(round(score / per_coin)), 1 if score > 0 else 0, 18))
	var cups: Array = State.s.trophies.duplicate()
	played(score)
	cups = State.s.trophies.filter(func(t): return not t in cups)
	State.care(3, 16)
	State.care(2, -3)
	State.pers(1, 0.4)
	State.touch()
	await get_tree().create_timer(0.9).timeout
	Sfx.play("win" if rec else "lose")
	var c := UI.column([UI.label("New best!" if rec else title, 74, UI.ROSE), UI.label(str(score), 130), UI.label("Best %d" % maxi(old, score), 42, UI.DIM)], 8)
	c.add_child(UI.row([UI.image("ic_coin", 70), UI.label("+%d" % got, 56)]))
	var aim_ := Trophies.goal(gid)
	if aim_ != "": c.add_child(UI.row([UI.image(Wishes.pick(["ic_trophy", "ic_star"]), 58), UI.label(aim_, 38, UI.DIM)], 10))
	c.add_child(UI.row([UI.button("Leave", quit, UI.LILAC, 50), UI.button("Again!", func(): Main.me.go("game:" + gid, arg), UI.MINT, 56)], 24))
	var cc := UI.full(CenterContainer.new())
	var p := UI.panel(c)
	cc.add_child(p)
	ui.add_child(cc)
	await get_tree().process_frame
	UI.pop(p)
	if rec: fx.burst(cam.project_position(size() / 2, 6), ["ic_star", "ic_love"], 24, 2.6, 2, 0.2)
	if cups.size() and not auto:
		await get_tree().create_timer(0.9).timeout
		if is_inside_tree(): load("res://src/v3/moments.gd").trophy(cups)
