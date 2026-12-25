extends "res://tests/qa_shots.gd"
## Draws the app icon from the live cat over the twilight sky:  --test=appicon --resolution 1024x1024   then import.
func _ready() -> void:
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var st := Screen.new()
	vp.add_child(st)
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/twilight.gdshader")
	var sky := Data.quad(5.0, 5.0, m, false)
	st.add_child(sky)
	var c := Cat3D.make(0, 2, {"neck": "bandana_green"})
	st.add_child(c)
	c.play("sit", 0)
	c.mood = "starry_awe"
	c.rotation.y = 0.12
	st.aim(Vector3(0.05, 1.36, 6.2), Vector3(0.05, 1.08, 0), 14.6)
	sky.position = Vector3(0.05, 1.0, -3.2)
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var full := vp.get_texture().get_image()
	full.convert(Image.FORMAT_RGB8)
	full.save_png("res://assets/app_full.png")
	small(full, 192, "app_192")
	small(full, 512, "icon")
	c.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	small(vp.get_texture().get_image(), 432, "app_bg")
	c.visible = true
	sky.visible = false
	vp.transparent_bg = true
	st.aim(Vector3(0.05, 1.36, 6.2), Vector3(0.05, 1.00, 0), 20.5)      # Android cuts the edges off this one
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	small(vp.get_texture().get_image(), 432, "app_fg")
	get_tree().quit()
func small(i: Image, n: int, to: String) -> void:
	var o := i.duplicate() as Image
	o.resize(n, n, Image.INTERPOLATE_LANCZOS)
	o.save_png("res://assets/%s.png" % to)
