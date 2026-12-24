extends Node
## Renders the app icon from the live cat: full, foreground and background.
func _ready() -> void:
	for part in ["full", "fg"]:
		var sv := SubViewport.new()
		sv.size = Vector2i(1024, 1024)
		sv.own_world_3d = true
		sv.msaa_3d = Viewport.MSAA_8X
		sv.transparent_bg = part == "fg"
		sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(sv)
		var cam := Camera3D.new()
		cam.fov = 30
		sv.add_child(cam)
		var c := Cat3D.make(0, 2, {"neck": "bandana_green"})
		sv.add_child(c)
		c.shadow.visible = false
		c.mood = "open"
		if part == "full":
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.albedo_color = Color("cdb0f6")
			var q := Data.quad(9, 9, m)
			q.position.z = -2.5
			sv.add_child(q)
			for s in [[-1.0, 1.75, 0.5], [1.05, 1.95, 0.36], [1.15, 0.55, 0.42], [-1.15, 0.4, 0.3]]:
				var st := Data.prop("ic_star", s[2])
				st.position = Vector3(s[0], s[1], -1.4)
				st.rotation.z = s[0] * 0.3
				sv.add_child(st)
		cam.position = Vector3(0, 0.98, 3.7 if part == "full" else 5.6)
		await get_tree().create_timer(0.6).timeout
		var i := sv.get_texture().get_image()
		if part == "full": i.convert(Image.FORMAT_RGB8)
		i.save_png("res://assets/app_%s.png" % part)
	get_tree().quit()
