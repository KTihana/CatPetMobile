extends Node
## Looks at a list of screens and saves pictures:  --test=check -- see tests/README.md
func _ready() -> void:
	await get_tree().create_timer(0.3).timeout
	var c := Node3D.new()
	add_child(c)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.2, 9)
	cam.fov = 40
	add_child(cam)
	cam.make_current()
	Main.me.fade.color.a = 0
	var anims := ["sit", "happy", "groom", "stretch", "loaf", "sleep", "knead", "eat", "bat", "walk", "run", "roll"]
	var ch := "sheet"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--what="): ch = a.trim_prefix("--what=")
	for i in 12:
		var k := i % 8
		var w := {"neck": Data.cats[k].neck} if Data.cats[k].neck else {}
		if ch == "wear": w = {"head": Data.by_cat.head[i], "face": Data.by_cat.face[i % 8], "back": Data.by_cat.back[i % 9], "body": Data.by_cat.body[i], "neck": Data.by_cat.neck[i % 10]}
		if ch == "wear2": w = {"head": Data.by_cat.head[12 + i], "back": Data.by_cat.back[i % 9], "body": Data.by_cat.body[11 - i]}
		var ct := Cat3D.make(k, 2 if ch != "sheet" else [2, 1, 0][i / 4], w)
		c.add_child(ct)
		ct.position = Vector3((i % 3 - 1) * 1.75, 2.9 - (i / 3) * 1.95, 0)
		ct.rotation.y = [0.35, -0.5, 0.9][i % 3]
		if ch == "poses": ct.rotation.y = 0.9
		ct.play(anims[i] if ch != "sheet" else "sit", 0)
		if ch == "wear2": ct.play(["walk", "run", "loaf", "sit"][i % 4], 0)
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://evidence/_%s.png" % ch)
	get_tree().quit()
