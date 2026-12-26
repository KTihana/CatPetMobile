extends Control
## A little stage for one model, turning in front of slow golden rays. For cups, medals and other finds.
var id := ""
var box: SubViewport
var pivot: Node3D
var flat := false
var t := 0.0
var glow := UI.GOLD
static func make(id_: String, px := 460.0, c := UI.GOLD) -> Control:
	var s: Control = load("res://src/v3/show3d.gd").new()
	s.id = id_
	s.glow = c
	s.custom_minimum_size = Vector2(px, px)
	s.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.clip_contents = true
	return s
func _ready() -> void:
	var ms := Data.mesh_of(id)
	if not Data.has_model(ms):                              # a sticker, or a model that is not there
		var im := UI.image(id, custom_minimum_size.x * 0.62)
		im.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
		add_child(im)
		UI.pop(im)
		return
	var c := SubViewportContainer.new()
	c.stretch = true
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.modulate = Color(1.32, 1.28, 1.22)                    # its own little spotlight, whatever the hour in the room
	UI.full(c)
	add_child(c)
	box = SubViewport.new()
	box.own_world_3d = true
	box.transparent_bg = true
	box.msaa_3d = Viewport.MSAA_4X
	c.add_child(box)
	var cam := Camera3D.new()
	cam.fov = 26
	box.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.basis = Basis.looking_at(Vector3(0.46, -0.66, -0.78))
	box.add_child(sun)
	pivot = Node3D.new()
	box.add_child(pivot)
	var n := Data.prop(id)
	var b := Data.bounds(id)
	n.position = -b.get_center()
	pivot.add_child(n)
	flat = b.size.z < b.size.x * 0.35
	var r := maxf(b.size.y, Vector2(b.size.x, 0.0 if flat else b.size.z).length()) * 0.5
	cam.position = Vector3(0, r * 0.45, r * 4.75)
	cam.look_at_from_position(cam.position, Vector3.ZERO)
	pivot.scale = Vector3.ONE * 0.2
	create_tween().tween_property(pivot, "scale", Vector3.ONE, 0.55).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
func _process(dt: float) -> void:
	t += dt
	if pivot: pivot.rotation.y = (0.55 if flat else 0.80) * sin(t * 1.3)
	queue_redraw()
func _draw() -> void:
	var c := size / 2
	var R := size.x * 0.5
	for i in 12:
		var a := TAU * i / 12.0 + t * 0.12
		var w := 0.13 if i % 2 else 0.08
		var l := R * (0.98 if i % 2 else 0.80)
		draw_colored_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * l, c + Vector2.from_angle(a + w) * l]), Color(glow, 0.42))
	draw_circle(c, R * 0.55, Color(glow.lightened(0.45), 0.75), true, -1.0, true)
