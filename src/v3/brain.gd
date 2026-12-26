extends Node
## Listens to everything that happens (State.did) and lets wishes, badges and photo ideas answer. Lives above all screens.
signal wish(w)                    # a wish came true
signal photo(answers)             # photo ideas answered by the last picture
static var me: Node
var answers := []                 # of the last picture
func _ready() -> void:
	me = self
	State.did.connect(_did)
	State.bond_up.connect(func(_c, _l): _later())
func _did(what: String, info: Variant) -> void:
	for w in Wishes.hear(what, info):
		wish.emit(w)
		if Main.me and is_instance_valid(Main.me.scr) and not "fun" in Main.me.scr:      # away from home: a word now, the stars when you are back
			w.told = true
			Main.me.toast("A wish came true! +%d" % Wishes.COINS, Wishes.icon(w), 2.4)
	if what == "photo":
		answers = Prompts.hear(info)
		photo.emit(answers)
	_later()
var _asked := false
func _later() -> void:            # once a frame is plenty
	if _asked: return
	_asked = true
	(func() -> void:
		_asked = false
		Badges.check()).call_deferred()
