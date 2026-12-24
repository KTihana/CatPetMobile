extends Node
## Plays a script of steps:  --test=shot -- --plan="go:home;wait:1;tap:540:900;shot:home"
func _ready() -> void:
	var plan := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--plan="): plan = a.trim_prefix("--plan=")
	await get_tree().process_frame
	for step in plan.split(";", false):
		var p := step.strip_edges().split(":")
		match p[0]:
			"go": await Main.me.go(p[1] if p[1] != "game" else "game:" + p[2], p[-1].to_int() if p[-1].is_valid_int() else null, true)
			"wait": await get_tree().create_timer(p[1].to_float()).timeout
			"tap":
				touch(V(p, 1), true)
				await get_tree().create_timer(0.06).timeout
				touch(V(p, 1), false)
				await get_tree().create_timer(0.1).timeout
			"hold":
				touch(V(p, 1), true)
				await get_tree().create_timer(p[3].to_float()).timeout
				touch(V(p, 1), false)
			"drag":
				var A := V(p, 1)
				var B := V(p, 3)
				var secs := p[5].to_float()
				touch(A, true)
				var n := maxi(3, int(secs * 60))
				var last := A
				for i in n:
					var q := A.lerp(B, float(i + 1) / n)
					var e := InputEventMouseMotion.new()
					e.position = q
					e.global_position = q
					e.relative = q - last
					e.button_mask = MOUSE_BUTTON_MASK_LEFT
					get_viewport().push_input(e, true)
					last = q
					await get_tree().process_frame
				touch(B, false)
			"key":
				for d in [true, false]:
					var e := InputEventKey.new()
					e.keycode = OS.find_keycode_from_string(p[1])
					e.pressed = d
					Input.parse_input_event(e)
				await get_tree().process_frame
			"do":
				var ex := Expression.new()
				var er := ex.parse(step.strip_edges().substr(3), ["State", "Main", "scr", "Data", "Phone"])
				if er: print("BAD ", step)
				else:
					var r: Variant = ex.execute([State, Main.me, Main.me.scr, Data, Phone])
					if ex.has_execute_failed(): print("FAILED ", step)
					elif r != null and not (r is Object): print(step, " -> ", str(r).left(300))
			"shot":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("res://evidence/_%s.png" % p[1])
			_: print("?? ", step)
	get_tree().quit()
func V(p: Array, i: int) -> Vector2: return Vector2(p[i].to_float(), p[i + 1].to_float())
func touch(p: Vector2, on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	e.position = p
	e.global_position = p
	e.button_mask = MOUSE_BUTTON_MASK_LEFT if on else 0
	get_viewport().push_input(e, true)
