class_name Main
extends Node3D
## Swaps screens and owns the things that sit above all of them: coins, messages, dialogs.
static var me: Main
var scr: Screen
var layer: CanvasLayer
var top: Control
var coin_pill: PanelContainer
var coin_label: Label
var fade: ColorRect
var toast_box: Control
var dialogs: Control
var busy := false
var shown := 0.0
var name_now := ""

func _ready() -> void:
	me = self
	get_tree().set_auto_accept_quit(true)
	layer = CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	top = UI.full(Control.new())
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.theme = UI.theme
	layer.add_child(top)
	coin_label = UI.label("0", 42)
	coin_pill = UI.panel(UI.row([UI.image("ic_coin", 54), coin_label], 8))
	coin_pill.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 30, 5, 5, 16, 5))
	coin_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(coin_pill)
	toast_box = UI.full(Control.new())
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(toast_box)
	dialogs = UI.full(Control.new())
	dialogs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(dialogs)
	var pl := CanvasLayer.new()              # paper grain over the 3D picture, under every button
	pl.layer = -1
	add_child(pl)
	var paper := ColorRect.new()
	var pm := ShaderMaterial.new()
	pm.shader = load("res://shaders/paper.gdshader")
	pm.set_shader_parameter("grain", load("res://assets/models/paper.png"))
	paper.material = pm
	paper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UI.full(paper)
	pl.add_child(paper)
	fade = ColorRect.new()
	fade.color = UI.INK
	UI.full(fade)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(fade)
	shown = float(State.s.coins)
	retro()
	add_child(load("res://src/v3/brain.gd").new())       # wishes, badges and photo ideas listen to State.did from here
	var start := "splash"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--screen="): start = a.trim_prefix("--screen=")
		if a.begins_with("--test="):
			var t: Node = load("res://tests/%s.gd" % a.trim_prefix("--test=")).new()
			add_child(t)
			start = ""
	if start != "": go(start)

func retro() -> void:
	var v := get_viewport()
	if State.s.set.retro:
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_NEAREST
		v.scaling_3d_scale = clampf(420.0 / maxf(1, DisplayServer.window_get_size().y), 0.1, 1.0)
		v.msaa_3d = Viewport.MSAA_DISABLED
	else:
		v.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
		v.scaling_3d_scale = 1.0
		v.msaa_3d = Viewport.MSAA_4X

static func make(n: String, arg: Variant = null) -> Screen:
	var s: Screen
	if n.begins_with("game:"): s = load("res://src/games/%s.gd" % n.trim_prefix("game:")).new()
	else: s = load("res://src/screens/%s.gd" % n).new()
	s.arg = arg
	return s

func go(n: String, arg: Variant = null, quick := false) -> void:
	if busy: return
	busy = true
	name_now = n
	fade.mouse_filter = Control.MOUSE_FILTER_STOP
	if not quick and scr:
		var t := create_tween()
		t.tween_property(fade, "color:a", 1.0, 0.16)
		await t.finished
	if scr:
		scr.leave()
		scr.queue_free()
		scr = null
		if Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) > 320e6:      # phones share this memory with everything else
			await get_tree().process_frame
			Data.trim()
	Sfx.purr(false)
	for d in dialogs.get_children() + toast_box.get_children(): d.queue_free()
	State.set_tint(Color.WHITE)
	State.light_mood(State.MOODS.afternoon)
	scr = make(n, arg)
	add_child(scr)
	scr.setup()
	await get_tree().process_frame
	await get_tree().process_frame
	busy = false
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_tween().tween_property(fade, "color:a", 0.0, 0.22)

func _process(dt: float) -> void:
	shown = move_toward(shown, float(State.s.coins), dt * maxf(40, absf(shown - State.s.coins) * 4))
	coin_label.text = str(int(round(shown)))
	coin_pill.visible = scr != null and scr.show_coins
	coin_pill.reset_size()
	var sf := UI.safe()
	coin_pill.position = Vector2(top.size.x - coin_pill.size.x - 24 - sf.z, 24 + sf.y)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and e.keycode == KEY_ESCAPE: back()
func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST: back()
func back() -> void:
	if busy: return
	if dialogs.get_child_count():
		var d := dialogs.get_child(-1)
		if d.has_meta("cancel"): (d.get_meta("cancel") as Callable).call()
		return
	if scr: scr.back()

func toast(t: String, ic := "", secs := 1.9) -> void:
	for c in toast_box.get_children(): c.queue_free()
	var l := UI.wrap(UI.label(t, 40), 0)
	l.custom_minimum_size.x = minf(720, UI.font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x + 12)
	var p := UI.panel(UI.row(([UI.image(ic, 64)] if ic != "" else []) + [l], 12))
	p.add_theme_stylebox_override("panel", UI.box(UI.PAPER, 34, 6, 6, 24, 12))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.modulate.a = 0.0
	toast_box.add_child(p)
	await get_tree().process_frame
	if not is_instance_valid(p): return
	p.reset_size()
	var ty: float = scr.toast_y if is_instance_valid(scr) and "toast_y" in scr else 250.0
	p.position = Vector2((top.size.x - p.size.x) / 2, ty + UI.safe().y)
	p.modulate.a = 1.0
	UI.pop(p)
	var tw := p.create_tween()
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.3)
	tw.tween_callback(p.queue_free)

## A card over a dimmed screen. Returns the column to fill. Tapping outside closes it.
func sheet(title: String, cancel := Callable(), wide := 900.0) -> VBoxContainer:
	var root := UI.full(Control.new()) as Control
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := UI.full(ColorRect.new()) as ColorRect
	bg.color = Color(UI.INK, 0.55)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(bg)
	var cc := UI.full(CenterContainer.new())
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(cc)
	var col := UI.column([], 22)
	col.custom_minimum_size.x = wide - 80
	if title != "": col.add_child(UI.wrap(UI.label(title, 58, UI.ROSE), wide - 80))
	var p := UI.panel(col)
	cc.add_child(p)
	var close := func():
		root.queue_free()
		if cancel.is_valid(): cancel.call()
	root.set_meta("cancel", close)
	root.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed: (root.get_meta("cancel") as Callable).call())
	dialogs.add_child(root)
	p.ready.connect(func(): pass)
	(func(): if is_instance_valid(p): UI.pop(p)).call_deferred()
	return col
func close_sheet() -> void:
	if dialogs.get_child_count():
		var d := dialogs.get_child(-1)
		dialogs.remove_child(d)
		d.queue_free()

func ask(title: String, text: String, yes: String, cb: Callable, no := "Not now", danger := false) -> void:
	var c := sheet(title)
	c.add_child(UI.wrap(UI.label(text, 42), 800))
	c.add_child(UI.row([UI.button(no, func(): (dialogs.get_child(-1).get_meta("cancel") as Callable).call(), UI.GREY if danger else UI.LILAC), UI.button(yes, func():
		close_sheet()
		cb.call(), UI.ROSE if danger else UI.MINT)], 30))

