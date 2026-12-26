extends Node
## Draws the eight small cat faces (assets/icons/cat_0 to cat_7) from the real cats:  --test=make_faces   then import.
func _ready() -> void:
	Main.me.fade.color.a = 0
	State.light_mood(State.MOODS.afternoon)
	var vp := SubViewport.new()
	vp.size = Vector2i(768, 768)
	vp.own_world_3d = true
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var st := Screen.new()
	vp.add_child(st)
	for k in 8:
		var c := Cat3D.make(k, 2)
		st.add_child(c)
		c.rotation.y = 0.32
		c.play("sit", 0.0)
		for i in 40: await get_tree().process_frame
		c.set_process(false)
		var h: Vector3 = c.head_pos()
		h.y += c.S.head * 0.12
		st.aim(h + Vector3(0, 0.05, 1.0).normalized() * c.S.head * 12.5, h, 13)
		for i in 4: await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGBA8)
		im.resize(256, 256, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://assets/icons/cat_%d.png" % k)
		c.free()
	print("gd: make_faces done")
	get_tree().quit()
