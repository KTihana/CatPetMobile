extends RefCounted
## The cards that say "look what you won". One at a time, never over a game or a scene.
const Show := preload("res://src/v3/show3d.gd")
static func card(title: String, id: String, line: String, extra := [], colour := UI.GOLD) -> void:
	var col: VBoxContainer = Main.me.sheet(title)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(Show.make(id, 480, colour))
	col.add_child(UI.wrap(UI.label(line, 42), 780))
	for e in extra: col.add_child(e)
	Sfx.play("tada")
	Sfx.buzz(80)
static func close() -> void: Main.me.close_sheet()
static func trophy(ids: Array) -> void:
	if ids.is_empty(): return
	var id: String = ids[0]
	var rest := ids.slice(1)
	var game: String = Wishes.GAMES.get(id.get_slice("_", 1), "")
	var cup := id.begins_with("trophy")
	var go := func() -> void:
		close()
		trophy(rest)
	card("You won the cup!" if cup else "You won the medal!", id, "%s. It's yours to keep: %s" % [game, "stand it on a shelf." if cup else "hang it on the wall."], [UI.button("Lovely", go, UI.MINT, 52)], UI.GOLD if cup else UI.PINK)
static func reward(r: Dictionary, sticker := "") -> Control:
	var o := []
	if r.has("item"): o.append(UI.image(r.item, 120) if UI.icon(r.item) else UI.image("ic_gift", 110))
	if r.has("coins"): o.append(UI.row([UI.image("ic_coin", 72), UI.label("+%d" % int(r.coins), 48)], 6))
	if sticker != "": o.append(UI.image(sticker, 120))
	elif r.has("sticker"): o.append(UI.label("a sticker", 36, UI.DIM))
	if r.has("frame"): o.append(UI.label("a photo frame", 36, UI.DIM))
	return UI.row(o, 26)
static func badge(id: String, sticker := "") -> void:
	var b := Badges.info(id)
	if b.is_empty(): return
	var big: String = b[5].get("item", "")
	card("New badge!", big if big != "" else b[4], "%s\n%s" % [b[1], b[2]], [reward(b[5], sticker), UI.button("Lovely", close, UI.MINT, 52)], UI.GOLD if big != "" else UI.LILAC)
