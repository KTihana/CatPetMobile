extends Node
## Every painted icon and sticker at its real size, on the real buttons:  --test=qa_icons   (needs a window)
func _ready() -> void:
	Main.me.fade.color.a = 0
	var ic := []
	var st := []
	for f in ResourceLoader.list_directory("res://assets/icons"):
		if f.ends_with(".png"):
			if f.begins_with("ic_"): ic.append(f.get_basename())
			elif f.begins_with("st_"): st.append(f.get_basename())
	var v := UI.column([], 22)
	var none := func() -> void: pass
	v.add_child(UI.row([["ic_love", "Care", UI.PINK], ["ic_play", "Play", UI.MINT], ["ic_town", "Town", UI.SKY], ["ic_more", "Menu", UI.GOLD]].map(func(k): return UI.pic(k[0], none, k[2], 176, k[1])), 26))
	v.add_child(UI.row(["ic_food", "ic_water", "ic_bath", "ic_play", "ic_sleep", "ic_treat"].map(func(k): return UI.pic(k, none, UI.PAPER, 140, k.trim_prefix("ic_").capitalize())), 18))
	v.add_child(UI.row([UI.button("Clothing", none, UI.PINK, 46, "ic_clothing"), UI.button("Furniture", none, UI.MINT, 46, "ic_furniture"), UI.button("Snacks & Toys", none, UI.GOLD, 46, "ic_snacks"), UI.button("120", none, UI.PAPER, 46, "ic_coin"), UI.button("Photo", none, UI.LILAC, 46, "ic_photo")]))
	var g := GridContainer.new()
	g.columns = 16
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	for i in ic.size(): g.add_child(UI.pic(ic[i], none, [UI.LILAC, UI.PAPER, UI.PINK, UI.MINT, UI.GOLD, UI.SKY][i % 6], 130))
	v.add_child(g)
	var s := GridContainer.new()
	s.columns = 15
	s.add_theme_constant_override("h_separation", 14)
	for k in st: s.add_child(UI.image(k, 130))
	v.add_child(UI.panel(s, Color("d9c7ee")))
	v.add_child(UI.panel(UI.row(ic.map(func(k): return UI.image(k, 25)), 3)))
	var vp := SubViewport.new()
	vp.size = Vector2i(2380, 1590)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var bg := ColorRect.new()
	bg.color = Color("8a6a5c")
	bg.custom_minimum_size = vp.size
	vp.add_child(bg)
	var c := CenterContainer.new()
	c.theme = UI.theme
	vp.add_child(c)
	c.size = vp.size
	c.add_child(v)
	for i in 6: await RenderingServer.frame_post_draw
	vp.get_texture().get_image().save_png("res://evidence/qa_v3_icons.png")
	print("gd: qa_icons %d icons, %d stickers" % [ic.size(), st.size()])
	get_tree().quit()
