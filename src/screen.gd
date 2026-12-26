class_name Screen
extends Node3D
## Base for every screen: a camera, a layer of controls, and one way to hear fingers and mouse.
var arg: Variant
var ui: Control
var cam: Camera3D
var fx: Sparks
var show_coins := true
var fingers := {}                 # index -> last position
var time := 0.0
var shake := 0.0
var cam_base := Transform3D()
var sun: DirectionalLight3D
var back_z := INF                 # where the back wall stands, if there is one: set it and shadows get much finer

func _init() -> void:
	cam = Camera3D.new()
	cam.fov = 38
	cam.keep_aspect = Camera3D.KEEP_HEIGHT
	add_child(cam)
	sun = DirectionalLight3D.new()
	sun.light_energy = 1.0
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 26.0
	sun.directional_shadow_fade_start = 0.97
	sun.shadow_blur = 0.8
	sun.shadow_bias = 0.05
	sun.shadow_normal_bias = 2.0
	sun.basis = Basis.looking_at(Vector3(0.46, -0.66, -0.78))
	add_child(sun)
	fx = Sparks.new()
	add_child(fx)
	var l := CanvasLayer.new()
	add_child(l)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_child(ui)

func setup() -> void: pass
func leave() -> void: pass
func back() -> void: Main.me.go("home")
func press(_i: int, _p: Vector2) -> void: pass
func drag(_i: int, _p: Vector2, _rel: Vector2) -> void: pass
func release(_i: int, _p: Vector2) -> void: pass

func _enter_tree() -> void:
	ui.theme = UI.theme
	cam.make_current()

func aim(from: Vector3, to: Vector3, fov := 38.0) -> void:
	cam.fov = fov
	# a tight shadow map keeps small things crisp, most of all on phones: it ends just behind the back wall
	var way := (to - from).normalized()
	var deep := from.distance_to(to) * 1.25 + 3.0
	if back_z < INF: deep = maxf(maxf((Vector3(to.x, 0, back_z) - from).dot(way), (Vector3(to.x, 4.6, back_z) - from).dot(way)) + 0.25, 3.0)
	sun.directional_shadow_max_distance = clampf(ceilf(deep * 2.0) * 0.5, 3.0, 30.0)      # in steps, so edges stay still while the view glides
	cam_base = Transform3D(Basis.IDENTITY, from).looking_at(to, Vector3.UP)
	cam.transform = cam_base

func _process(dt: float) -> void:
	time += dt
	tick(minf(dt, 0.05))
	shake = maxf(0, shake - dt * 2.2)
	cam.transform = cam_base
	if shake > 0: cam.h_offset = randf_range(-1, 1) * shake * 0.10; cam.v_offset = randf_range(-1, 1) * shake * 0.10
	else: cam.h_offset = 0; cam.v_offset = 0
func tick(_dt: float) -> void: pass

func _unhandled_input(e: InputEvent) -> void:
	if Main.me.busy: return
	if e is InputEventScreenTouch:
		if e.pressed:
			fingers[e.index] = e.position
			press(e.index, e.position)
		elif fingers.has(e.index):
			fingers.erase(e.index)
			release(e.index, e.position)
	elif e is InputEventScreenDrag:
		if fingers.has(e.index):
			fingers[e.index] = e.position
			drag(e.index, e.position, e.relative)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			fingers[0] = e.position
			press(0, e.position)
		elif fingers.has(0):
			fingers.erase(0)
			release(0, e.position)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and fingers.has(0):
		fingers[0] = e.position
		drag(0, e.position, e.relative)

func on_plane(p: Vector2, plane := Plane(Vector3.UP, 0)) -> Vector3:
	var h: Variant = plane.intersects_ray(cam.project_ray_origin(p), cam.project_ray_normal(p))
	return h if h != null else Vector3(0, 0, 0)
func size() -> Vector2: return get_viewport().get_visible_rect().size

## Title with a back arrow, clear of the notch.
func header(t: String, cb := Callable()) -> Control:
	var sf := UI.safe()
	var h := UI.row([UI.button("", func(): (cb if cb.is_valid() else back).call(), UI.LILAC, 46, "ic_left"), UI.label(t, 60, Color.WHITE, 16)], 24)
	h.position = Vector2(24 + sf.x, 20 + sf.y)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(h)
	return h
## Bar pinned to the bottom edge.
func bottom(child: Control, gap := 24.0) -> Control:
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	m.grow_vertical = Control.GROW_DIRECTION_BEGIN
	m.add_theme_constant_override("margin_bottom", int(gap + UI.safe().w))
	m.add_theme_constant_override("margin_left", 20)
	m.add_theme_constant_override("margin_right", 20)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	child.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	m.add_child(child)
	ui.add_child(m)
	return m
func sky_quad(w: float, h: float, z: float, y := 0.0, hills := true) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/sky.gdshader")
	var q := Data.quad(w, h, m, false)
	q.position = Vector3(0, y, z)
	m.set_shader_parameter("aspect", w / h)
	m.set_shader_parameter("hills", hills)
	sky_now(m)
	add_child(q)
	return q
static func sky_now(m: ShaderMaterial) -> void:
	m.set_shader_parameter("kind", State.weather())
	m.set_shader_parameter("day", State.daylight())
	m.set_shader_parameter("dusk", State.dusk())
static func space(m: ShaderMaterial) -> void: m.set_shader_parameter("kind", 6)

## Scrolling grid of item pictures. cap(id) gives the line under each.
func grid(ids: Array, cb: Callable, h: float, sel := "", cap := Callable(), cols := 5) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(1000, h)
	var g := GridContainer.new()
	g.columns = cols
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 12)
	for id in ids:
		var v := UI.pic(id if id != "" else "ic_close", func(): cb.call(id), UI.PINK if id == sel else UI.PAPER, int(980.0 / cols) - 18, "", "×%d" % State.have(id) if State.have(id) > 1 else "")
		if cap.is_valid():
			var l: Control = cap.call(id)
			if l: v.add_child(l)
		(v.get_node("b") as Button).mouse_filter = Control.MOUSE_FILTER_PASS
		v.mouse_filter = Control.MOUSE_FILTER_PASS
		g.add_child(v)
	sc.add_child(g)
	return sc
func tabs(names: Array, sel: int, cb: Callable) -> ScrollContainer:
	var r := []
	for i in names.size():
		var b := UI.button(names[i], func(): cb.call(i), UI.PINK if i == sel else UI.LILAC, 38)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		r.append(b)
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size = Vector2(1000, 104)
	sc.add_child(UI.row(r, 10))
	return sc
## The twilight lookout, behind menus.
func dusk_stage() -> void:
	State.light_mood(State.MOODS.sunset)
	aim(Vector3(0, 1.75, 8.4), Vector3(0, 1.75, 0), 40)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/twilight.gdshader")
	var q := Data.quad(13.6, 13.6, m, false)
	q.position = Vector3(0, 1.95, -9)
	add_child(q)
	for i in 4:
		var g := Data.prop("lo_grass", 1.3)
		g.position = Vector3(-1.5 + i, -0.75, 2.4 + (i % 2) * 0.3)
		add_child(g)
## A small stage with walls and floor, for shops and dressing up.
func stage_room(wall: String, floor_id: String) -> void:
	var w := Data.tiled(wall, Rect2(-6, 0, 12, 9))
	w.position.z = -1.8
	add_child(w)
	var f := Data.tiled(floor_id, Rect2(-6, -7.2, 12, 9))
	f.rotation.x = -PI / 2
	add_child(f)
	var s := Data.solid("box", "white", Vector3(12, 0.18, 0.08))
	s.position = Vector3(0, 0.09, -1.76)
	add_child(s)
