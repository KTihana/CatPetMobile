class_name CamView
extends Node
## The live camera as a texture for the 3D background, or a painted room when there is no camera.
var real := false
var front := false
var mat: ShaderMaterial
var cv: ShaderMaterial              # same picture for the small colour sampler
var pan := Vector2.ZERO
var sv: SubViewport
var turn := 0
var texs: Array[CameraTexture] = []
const CODE := "uniform sampler2D ty : filter_linear, repeat_disable; uniform sampler2D tc : filter_linear, repeat_disable; uniform int mode = 0; uniform int turn = 0; uniform float mirror = 0.0; uniform vec2 pan = vec2(0.0); uniform float asp = 0.5625; uniform float src = 1.777;
vec3 cam(vec2 uv) { vec2 p = uv - 0.5; if (mirror > 0.5) p.x = -p.x; float s = (turn == 1 || turn == 3) ? 1.0 / src : src; if (asp > s) p.y *= s / asp; else p.x *= asp / s;
	if (turn == 1) p = vec2(p.y, -p.x); else if (turn == 2) p = -p; else if (turn == 3) p = vec2(-p.y, p.x); p += 0.5 + pan;
	if (mode == 0) return texture(ty, p).rgb; float y = texture(ty, p).r; vec2 c = (mode == 1 ? texture(tc, p).rg : texture(ty, p).gb) - 0.5; return clamp(vec3(y + 1.402 * c.y, y - 0.344 * c.x - 0.714 * c.y, y + 1.772 * c.x), 0.0, 1.0); }\n"
func _ready() -> void:
	mat = _m("shader_type spatial;\nrender_mode unshaded, cull_disabled;\n" + CODE + "void fragment(){ALBEDO=cam(UV);}")
	cv = _m("shader_type canvas_item;\n" + CODE + "void fragment(){COLOR=vec4(cam(mix(vec2(0.38,0.42),vec2(0.62,0.58),UV)),1.0);}")
	sv = SubViewport.new()
	sv.size = Vector2i(16, 16)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new()
	r.size = Vector2(16, 16)
	r.material = cv
	sv.add_child(r)
	add_child(sv)
	turn = int(State.s.set.get("camturn", 1 if OS.has_feature("mobile") else 0))
	start()
func _m(c: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = c
	var m := ShaderMaterial.new()
	m.shader = s
	return m
func both(k: String, v: Variant) -> void:
	mat.set_shader_parameter(k, v)
	cv.set_shader_parameter(k, v)
func start() -> void:
	real = false if State.test_mode else Phone.camera(true, front)
	if real: _hook()
	else:
		both("ty", load("res://assets/testroom.png"))
		both("mode", 0)
		both("src", 1.0)
		both("turn", 0)
		if not State.test_mode and State.s.set.cam:            # phones list their cameras a moment after permission
			for i in 20:
				await get_tree().create_timer(0.5).timeout
				if not is_inside_tree(): return
				if Phone.camera(true, front):
					real = true
					return _hook()
func _hook() -> void:
	var f := Phone.cam_feed
	texs.clear()
	var ty := CameraTexture.new()
	ty.camera_feed_id = f.get_id()
	ty.which_feed = CameraServer.FEED_RGBA_IMAGE
	ty.camera_is_active = true
	texs.append(ty)
	both("ty", ty)
	var mode := 0
	match f.get_datatype():
		CameraFeed.FEED_YCBCR_SEP:
			mode = 1
			var tc := CameraTexture.new()
			tc.camera_feed_id = f.get_id()
			tc.which_feed = CameraServer.FEED_CBCR_IMAGE
			tc.camera_is_active = true
			texs.append(tc)
			both("tc", tc)
		CameraFeed.FEED_YCBCR: mode = 2
	both("mode", mode)
	both("mirror", 1.0 if front else 0.0)
	both("turn", turn)
	pan = Vector2.ZERO
	both("pan", pan)
func rotate_view() -> void:
	turn = (turn + 1) % 4
	State.s.set.camturn = turn
	State.touch()
	if real: both("turn", turn)
func flip() -> void:
	front = not front
	Phone.camera(false)
	start()
func stop() -> void: Phone.camera(false)
func look(rel: Vector2) -> void:
	if real: return
	pan = (pan - rel * 0.0006).clamp(Vector2(-0.2, -0.0), Vector2(0.2, 0.0))
	both("pan", pan)
func _process(_dt: float) -> void:
	var z := get_viewport().get_visible_rect().size
	both("asp", z.x / z.y)
	if real and texs.size():
		var w := texs[0].get_width()
		if w > 0: both("src", float(w) / maxf(1, texs[0].get_height()))
	elif Phone.tilt.length() > 0.1: look(Phone.tilt * -4.0)
func quad(d: float, c: Camera3D) -> MeshInstance3D:
	var h := 2.0 * d * tan(deg_to_rad(c.fov / 2))
	var z := get_viewport().get_visible_rect().size
	var q := Data.quad(h * z.x / z.y, h, mat, false)
	c.add_child(q)
	q.position.z = -d
	return q
## The main colour in the middle of the picture: [hue name, strength 0..1]
func colour() -> Array:
	var im := sv.get_texture().get_image()
	if im == null: return ["", 0.0]
	var n := {}
	for y in range(1, 15):
		for x in range(1, 15):
			var k := name_of(im.get_pixel(x, y))
			n[k] = n.get(k, 0) + 1
	var b := ""
	for k in n:
		if k != "" and (b == "" or n[k] > n[b]): b = k
	return [b, n.get(b, 0) / 196.0]
static func name_of(c: Color) -> String:
	if c.v < 0.16: return "black"
	if c.s < 0.20: return "white" if c.v > 0.72 and c.s < 0.13 else ""
	if c.s < 0.32: return ""
	var h := c.h * 360
	if h < 14 or h >= 345: return "red" if c.v > 0.3 else ""
	if h < 42: return "orange" if c.v > 0.62 else "brown"
	if h < 70: return "yellow" if c.v > 0.45 else ""
	if h < 165: return "green"
	if h < 255: return "blue"
	if h < 295: return "purple"
	return "pink"
