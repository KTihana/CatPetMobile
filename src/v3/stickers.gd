class_name Stickers
## Inked stickers for the scrapbook: pictures called st_*. You find them; you never use them up.
const START := 5
static var _all: Array = []
static func all() -> Array:
	if _all.is_empty():
		for f in ResourceLoader.list_directory("res://assets/icons"):
			if f.begins_with("st_") and f.ends_with(".png"): _all.append(f.get_basename())
		_all.sort()
	return _all
## The first few are a present, so nobody meets an empty sticker sheet.
static func owned() -> Array:
	var o: Array = State.s.stickers
	var fresh := all().filter(func(i): return not i in o)
	if o.is_empty() and fresh.size() > START:
		for k in START: o.append(fresh[int(fresh.size() * k / float(START))])
		State.touch()
	return o.filter(func(i): return i in all())
static func missing() -> Array:
	var o := owned()
	return all().filter(func(i): return not i in o)
## True when it is a new one.
static func give(id: String) -> bool:
	owned()
	if id in State.s.stickers: return false
	State.s.stickers.append(id)
	State.touch()
	return true
## A new sticker, or "" when you have them all.
static func surprise() -> String:
	var m := missing()
	var easy := m.filter(func(i): return Gacha.rarity(i) == 1)      # the fine ones come from the capsule machine while others are left
	if m.is_empty(): return ""
	var id: String = (easy if easy.size() else m).pick_random()
	give(id)
	return id
