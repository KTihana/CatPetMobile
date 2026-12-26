extends "res://src/life/scene.gd"
## A fish cracker, tossed. It forgives everything.
var was := false
var fish: Node3D
func begin() -> void:
	step = 1
	var from: Vector3 = me.position
	var to := from
	for k in 14:
		var an := [0.6, -0.6, 0.0, 1.0, -1.0, 1.5, -1.5, 2.2, -2.2, PI, 0.3, -0.3, 0.8, -0.8][k] as float
		to = from + Vector3(sin(an), 0, cos(an)) * 1.5
		if me.gap(Vector2(to.x, to.z)) > 0.55 and to.z < 1.6 and absf(to.x) < Pet.wide and me.clear(from, to): break
	view = [to + Vector3(0, 1.9, 5.0), to + Vector3(0, 0.6, 0), 40]
	fish = Data.prop("treat_fish", 1.5)
	add_child(fish)
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		fish.position = to.lerp(to + Vector3(0.6, 0, 2.4), 1.0 - k) + Vector3(0, 3.0 * k * (1.0 - k) + 0.8 * (1.0 - k), 0)
		fish.rotation.x = k * TAU, 0.0, 1.0, 0.6)
	tw.tween_callback(func() -> void: Sfx.play("soft", 1.5))
	me.a.mood = "smug_mischief" if me.way.get("main", "") == "goth_grunge" else "starry_awe"
	me.a.emote("!")
	var d: Vector3 = (to - from).normalized()
	if not await wait(0.55): return
	me.walk_to(to - d * (me.reach() + 0.16), func() -> void:
		me.look_to(to)
		me._pivot_then(eat), true)
func eat() -> void:
	me.a.play("chew", 0.5)
	me.a.mood = "purr_bliss"
	if not await wait(0.35): return
	for i in 5:
		if not await wait(0.38): return
		Sfx.play("crunch", randf_range(0.95, 1.15), -4)
		Sfx.buzz(25, 0.4)
		fish.scale = Vector3.ONE * 1.5 * (1.0 - (i + 1) * 0.2)
		h.fx.burst(fish.position + Vector3(0, 0.1, 0.1), ["ball:gold"], 4, 0.8, 6, 0.04, 0.4)
	fish.visible = false
	State.treat(me.c)
	State.note("treat")
	me.a.play("lick", 0.5)
	if was: Main.me.toast("All forgiven!", "ic_love")
	if not await wait(1.3): return
	h.finish("ic_love", h.cheer(me, was))
