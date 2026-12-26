extends Node
## Look of every button, panel and label.
const INK := Color("2e1a3c")
const PAPER := Color("fff7fa")
const PINK := Color("f7a3c4")
const ROSE := Color("d85486")
const LILAC := Color("cdb0f6")
const MINT := Color("8cdebe")
const GOLD := Color("ffce54")
const SKY := Color("8cccf8")
const GREY := Color("aca6c4")
const DIM := Color("786892")
var font: Font
var theme := Theme.new()
var _icons := {}

func _enter_tree() -> void:
	font = load("res://assets/fonts/LilitaOne-Regular.ttf")
	theme.default_font = font
	theme.default_font_size = 44
	theme.set_color("font_color", "Label", INK)
	theme.set_stylebox("panel", "PanelContainer", box(PAPER))
	for st in ["normal", "hover", "pressed", "disabled", "focus"]: theme.set_stylebox(st, "Button", box(PINK if st != "disabled" else GREY, 26, 6, 0 if st == "pressed" else 8, 26, 14) if st != "focus" else StyleBoxEmpty.new())
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: theme.set_color(st, "Button", INK)
	theme.set_color("font_disabled_color", "Button", DIM)
	theme.set_stylebox("normal", "LineEdit", box(Color.WHITE, 22, 6, 0, 24, 14))
	theme.set_stylebox("focus", "LineEdit", box(Color.WHITE, 22, 6, 0, 24, 14))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("caret_color", "LineEdit", ROSE)
	theme.set_color("font_placeholder_color", "LineEdit", GREY)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	theme.set_stylebox("panel", "ScrollContainer", sb)
	var track := box(Color("e4d8ef"), 14, 4, 0, 0, 10)
	theme.set_stylebox("slider", "HSlider", track)
	theme.set_stylebox("grabber_area", "HSlider", box(PINK, 14, 4, 0, 0, 10))
	theme.set_stylebox("grabber_area_highlight", "HSlider", box(PINK, 14, 4, 0, 0, 10))
	var g := _knob()
	for n in ["grabber", "grabber_highlight", "grabber_disabled"]: theme.set_icon(n, "HSlider", g)
	var thin := StyleBoxFlat.new()
	thin.bg_color = Color(INK, 0.35)
	thin.set_corner_radius_all(6)
	thin.content_margin_left = 10
	for n in ["grabber", "grabber_highlight", "grabber_pressed"]: theme.set_stylebox(n, "VScrollBar", thin)

func _knob() -> Texture2D:
	var im := Image.create(60, 60, false, Image.FORMAT_RGBA8)
	for y in 60:
		for x in 60:
			var d := Vector2(x - 29.5, y - 29.5).length()
			var c := Color.WHITE if d < 22 else INK
			c.a = clampf(29.0 - d, 0, 1)
			im.set_pixel(x, y, c)
	return ImageTexture.create_from_image(im)

func box(c: Color, r := 34, line := 6, drop := 8, mx := 28, my := 22) -> StyleBoxFlat:
	var b := StyleBoxFlat.new()
	b.bg_color = c
	b.border_color = INK
	b.set_border_width_all(line)
	b.border_width_bottom = line + drop
	b.set_corner_radius_all(r)
	b.corner_detail = 10
	b.content_margin_left = mx
	b.content_margin_right = mx
	b.content_margin_top = my
	b.content_margin_bottom = my + drop
	return b

func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var p := "res://assets/icons/%s.png" % id
		_icons[id] = load(p) if ResourceLoader.exists(p) else null
	return _icons[id]

func label(t: String, size := 44, c := INK, outline := 0, oc := INK) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", c)
	if outline:
		l.add_theme_constant_override("outline_size", outline)
		l.add_theme_color_override("font_outline_color", oc)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l
func wrap(l: Label, w := 0.0) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if w: l.custom_minimum_size.x = w
	return l

func button(t: String, cb: Callable, c := PINK, size := 46, ic := "") -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_size_override("font_size", size)
	tint_button(b, c)
	if ic != "":
		b.icon = icon(ic)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # icons are painted at 256 and shrink cleanly
		b.add_theme_constant_override("icon_max_width", int(size * 1.7))
		b.expand_icon = false
	b.pressed.connect(func():
		Sfx.play("ok", 1.0, -6)
		Sfx.buzz(12, 0.3)
		cb.call())
	return b
func tint_button(b: Button, c: Color, r := 26, mx := 26, my := 14) -> void:
	b.add_theme_stylebox_override("normal", box(c, r, 6, 8, mx, my))
	b.add_theme_stylebox_override("hover", box(c.lightened(0.08), r, 6, 8, mx, my))
	var p := box(c.darkened(0.06), r, 6, 0, mx, my)
	p.content_margin_top = my + 8
	p.content_margin_bottom = my
	p.expand_margin_top = -8
	b.add_theme_stylebox_override("pressed", p)
	b.add_theme_stylebox_override("disabled", box(Color("d5cde0"), r, 6, 8, mx, my))

## Square picture button with an optional caption under it.
func pic(id: String, cb: Callable, c := PAPER, sz := 150, cap := "", badge := "") -> Control:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var b := button("", cb, c)
	b.name = "b"
	b.custom_minimum_size = Vector2(sz, sz)
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var t := TextureRect.new()
	t.texture = icon(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var m := int(sz * 0.075)                      # small rim, so the picture fills the button
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_KEEP_SIZE, m + 3)
	t.offset_bottom -= 8
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(t)
	if badge != "":
		var l := label(badge, 30, Color.WHITE, 10)
		l.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.offset_top = -56
		l.offset_right = -14
		l.offset_bottom = -10
		b.add_child(l)
	v.add_child(b)
	if cap != "": v.add_child(label(cap, 31, Color.WHITE, 10))
	return v

func image(id: String, sz: float) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icon(id)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(sz, sz)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
func row(items: Array, sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", sep)
	for i in items: h.add_child(i)
	return h
func column(items: Array, sep := 16) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	for i in items: v.add_child(i)
	return v
func panel(child: Control, c := PAPER) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(c))
	p.add_child(child)
	return p
func full(c: Control) -> Control:
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return c
func pop(c: Control) -> void:
	c.pivot_offset = c.size / 2
	c.scale = Vector2(0.8, 0.8)
	c.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(c, "scale", Vector2.ONE, 0.25)
## Space the phone keeps for its notch and home bar, in our units.
func safe() -> Vector4:
	if not OS.has_feature("mobile"): return Vector4(0, 0, 0, 0)
	var r := DisplayServer.get_display_safe_area()
	var w := DisplayServer.window_get_size()
	var k := get_viewport().get_visible_rect().size.x / maxf(1, w.x)
	return Vector4(r.position.x, r.position.y, w.x - r.end.x, w.y - r.end.y) * k
