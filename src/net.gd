extends Node
## Finds other Cat Pets on the same Wi-Fi while the Meet-up screen is open. Small messages, no server.
## Everything received is checked with the same rules as a postcard.
const PORT := 47810
signal peer_joined(id)
signal peer_left(id)
signal emote(id, k)
signal duel(id, msg)             # Paw Duel, see clean_duel
signal invited(id)               # they would like a duel
var peers := {}          # id -> {card, ip, port, last, x, z}
var on := false
var udp: PacketPeerUDP
var code := ""
var port := PORT
var _t := 0.0
var _card := ""
var pos := Vector2.ZERO
var extra: Array = []    # addresses joined by code

func local_ip() -> String:
	for f in IP.get_local_interfaces():                # the Wi-Fi first: mobile data can look like a home network too
		if String(f.name).begins_with("wlan") or f.name == "en0":
			for a: String in f.addresses: if a.count(".") == 3 and not a.begins_with("169.254."): return a
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10."): return a
		if a.begins_with("172.") and a.get_slice(".", 1).to_int() in range(16, 32): return a
	return ""
func start() -> bool:
	if on: return true
	udp = PacketPeerUDP.new()
	port = PORT
	while udp.bind(port) != OK:
		port += 1
		if port > PORT + 3: return false
	udp.set_broadcast_enabled(true)
	_card = State.postcard()
	peers.clear()
	extra.clear()
	var p := local_ip().split(".")
	code = "%d-%d" % [p[2].to_int(), p[3].to_int()] if p.size() == 4 else ""
	on = true
	_t = 0
	return true
func stop() -> void:
	if not on: return
	_all({"k": "bye"})
	udp.close()
	on = false
	peers.clear()
## The other phone's code is the end of its address on this Wi-Fi.
func join(c: String) -> bool:
	var p := local_ip().split(".")
	var n := c.replace(" ", "-").replace(".", "-").split("-", false)
	if p.size() != 4 or n.size() != 2: return false
	for v in n: if not v.is_valid_int() or v.to_int() < 0 or v.to_int() > 255: return false
	extra.append("%s.%s.%d.%d" % [p[0], p[1], n[0].to_int(), n[1].to_int()])
	_t = 0
	return true
func send_emote(k: int) -> void: _all({"k": "e", "e": k})
func send_duel(id: String, d: Dictionary) -> void:
	if not on or not peers.has(id): return
	d.k = "hands"
	_put(peers[id].ip, peers[id].port, d)
## m: what happened, mt: which match, n: which turn, up: ready to play, at and r: turn and outcome, t: a clock to echo. {} if anything is odd.
const DUEL := {"m": 7, "mt": 9999, "n": 9999, "up": 1, "at": 9999, "r": 3, "t": 1000000}
static func clean_duel(d: Dictionary) -> Dictionary:
	var o := {}
	for k in DUEL:
		var v: Variant = d.get(k, 0.0)
		if not (v is float or v is int) or is_nan(v) or v < 0 or v > DUEL[k]: return {}
		o[k] = int(v)
	return o
func invite(id: String) -> void: if on and peers.has(id): _put(peers[id].ip, peers[id].port, {"k": "i"})
func _put(ip: String, prt: int, d: Dictionary) -> void:
	d.g = "catpet1"
	d.id = str(int(State.s.id))
	udp.set_dest_address(ip, prt)
	udp.put_packet(JSON.stringify(d).to_utf8_buffer())
func _all(d: Dictionary) -> void:
	for p in peers.values(): _put(p.ip, p.port, d)
func _process(dt: float) -> void:
	if not on: return
	_t -= dt
	if _t <= 0:
		_t = 1.0
		var hi := {"k": "hi", "c": _card, "x": snappedf(pos.x, 0.01), "z": snappedf(pos.y, 0.01)}
		for i in 4: _put("255.255.255.255", PORT + i, hi.duplicate())
		for a in extra: _put(a, PORT, hi.duplicate())
		_all(hi)
	for n in 40:
		if udp.get_available_packet_count() == 0: break
		var b := udp.get_packet()
		var ip := udp.get_packet_ip()
		var prt := udp.get_packet_port()
		if b.size() > 1500: continue
		var js := JSON.new()                     # quiet about rubbish, unlike parse_string
		if js.parse(b.get_string_from_ascii()) == OK: _read(js.data, ip, prt)
	var now := Time.get_ticks_msec()
	for id in peers.keys():
		if now - peers[id].last > 6000: _drop(id)
func _drop(id: String) -> void:
	peers.erase(id)
	peer_left.emit(id)
func _read(d: Variant, ip: String, prt: int) -> void:
	if not (d is Dictionary) or d.get("g") != "catpet1" or not (d.get("id") is String): return
	var id: String = d.id
	if id == str(int(State.s.id)) or id.length() > 12: return
	match d.get("k"):
		"hi":
			if not (d.get("c") is String) or not (d.get("x") is float) or not (d.get("z") is float): return
			var fresh := not peers.has(id)
			if fresh:
				if peers.size() >= 7: return
				var c := State.read_postcard(d.c)
				if c.is_empty() or c.from != id: return
				peers[id] = {"card": c}
			peers[id].merge({"ip": ip, "port": prt, "last": Time.get_ticks_msec(), "x": clampf(d.x, -3, 3), "z": clampf(d.z, -3, 3)}, true)
			if fresh:
				peer_joined.emit(id)
				_t = 0
		"e":
			if peers.has(id) and d.get("e") is float: emote.emit(id, clampi(int(d.e), 0, 3))
		"hands":
			var m := clean_duel(d)
			if peers.has(id) and m.size():
				peers[id].last = Time.get_ticks_msec()
				duel.emit(id, m)
		"i": if peers.has(id): invited.emit(id)
		"bye":
			if peers.has(id): _drop(id)
