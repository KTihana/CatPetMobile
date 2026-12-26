class_name Badges
## Milestones in the Cat Diary. They fill up by living; the reward comes by itself, once.
## id, name, how, how many, picture, reward {item, coins, sticker, frame}
const LIST := [
	["fashion", "Fashion Icon", "Own 20 things to wear", 20, "ic_wear", {"coins": 100, "frame": "ribbon"}],
	["cars", "Car Collector", "Own all 5 cars", 5, "car_rx7", {"item": "plaque_cars"}],
	["decor", "Master Decorator", "Put up 20 things", 20, "ic_room", {"coins": 100, "sticker": 1}],
	["tower", "Icy Tower Pro", "Win the Icy Tower medal", 1, "card_tower", {"coins": 80, "frame": "ice"}],
	["bff", "Best Friends Forever", "Reach friendship 10", 10, "ic_love", {"item": "buddy_star"}],
	["gacha", "Gacha Master", "Find 15 capsule treasures", 15, "ic_gacha", {"coins": 120, "sticker": 1}],
	["tricks", "Star Pupil", "Teach all 5 tricks", 5, "ic_trick", {"coins": 80, "frame": "stars"}],
	["wishes", "Wish Granter", "Make 20 wishes come true", 20, "ic_wish", {"coins": 80, "sticker": 1}],
	["photo", "Shutterbug", "Snap 10 photo ideas", 10, "ic_photo", {"frame": "film", "sticker": 1}],
	["champ", "Champion", "Win all four cups", 4, "ic_trophy", {"coins": 150, "sticker": 1}],
	["storm", "Storm Hugger", "Comfort a cat 5 times", 5, "st_cloud", {"coins": 60, "sticker": 1}],
	["birds", "Bird Watcher", "Chirp at 10 birds", 10, "birdfeeder", {"coins": 60, "sticker": 1}]]
static func info(id: String) -> Array:
	for b in LIST: if b[0] == id: return b
	return []
static func count(id: String) -> int:
	var st: Dictionary = State.s.stats
	match id:
		"fashion":
			var n := 0
			for i in State.s.inv: if Data.items.get(i, {}).get("cat", "") in Data.SLOTS and State.have(i) > 0: n += 1
			return n
		"cars": return ["rx7", "r34", "miata", "f40", "959"].filter(func(k): return State.have("car_" + k) or State.have("card_" + k) or State.have("car_%s_rare" % k)).size()
		"decor":
			var n := 0
			for r in State.all_rooms(): n += r.things.size()
			return n
		"tower": return 1 if Trophies.has("medal_tower") else 0
		"bff": return State.s.cats.reduce(func(a, c): return maxi(a, State.bond_level(c)), 0)
		"gacha": return State.s.gacha.get("got", {}).size()
		"tricks": return Tricks.known_to_all()
		"wishes": return int(st.get("wish", 0))
		"photo": return int(st.get("prompt", 0))
		"champ": return Trophies.MARKS.keys().filter(func(g): return Trophies.has("trophy_" + g)).size()
		"storm": return int(st.get("comforted", 0))
		"birds": return int(st.get("chirped", 0))
	return 0
static func has(id: String) -> bool: return id in State.s.badges
## For the diary: [{id, name, text, icon, have, need, done, reward}], done ones first.
static func list() -> Array:
	var o := LIST.map(func(b): return {"id": b[0], "name": b[1], "text": b[2], "icon": b[4], "have": b[3] if has(b[0]) else mini(count(b[0]), b[3]), "need": b[3], "done": has(b[0]), "reward": b[5]})
	return o.filter(func(b): return b.done) + o.filter(func(b): return not b.done)
## Looks whether anything is full. New ones pay at once and wait in s.badge_new for their moment at home.
static func check() -> Array:
	var o := []
	if not State.has_cat(): return o
	for b in LIST:
		if has(b[0]) or count(b[0]) < int(b[3]): continue
		State.s.badges.append(b[0])
		var r: Dictionary = b[5]
		if r.has("item") and State.have(r.item) == 0: State.give(r.item)
		if r.has("coins"): State.add_coins(int(r.coins))
		var got := ""
		if r.has("sticker"):
			got = Stickers.surprise()
			if got == "": State.add_coins(30)
		if not State.s.get("badge_new") is Array: State.s.badge_new = []
		State.s.badge_new.append([b[0], got])
		State.remember("star", "Badge: %s" % b[1])
		o.append(b[0])
	return o
