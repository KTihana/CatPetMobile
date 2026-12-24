extends Node
## Two copies on one computer meet over the network. --name=A or --name=B
func _ready() -> void:
	var nm := "A"
	for a in OS.get_cmdline_user_args(): if a.begins_with("--name="): nm = a.trim_prefix("--name=")
	State.fresh()
	State.hatch(0 if nm == "A" else 3)
	State.cat().grown = 2
	State.cat().name = "Cat" + nm
	Net.peer_joined.connect(func(id): print(nm, " met ", Net.peers[id].card.name))
	Net.emote.connect(func(_id, k): print(nm, " got emote ", k))
	Net.peer_left.connect(func(_id): print(nm, " sees them leave"))
	await Main.me.go("meet", null, true)
	print(nm, " listening on ", Net.port)
	if Net.peers.is_empty(): await get_tree().create_timer(4).timeout
	if nm == "A": Main.me.scr.send(2)
	await get_tree().create_timer(7).timeout
	var img := get_viewport().get_texture().get_image()
	if img: img.save_png("res://evidence/_net%s.png" % nm)
	print(nm, " friends: ", State.s.friends.size() if State.s.has("friends") else "?")
	# rubbish on the port must not hurt
	var u := PacketPeerUDP.new()
	u.set_dest_address("127.0.0.1", Net.port)
	for i in 200:
		var b := PackedByteArray()
		for k in randi() % 400: b.append(randi() % 256)
		u.put_packet(b)
	await get_tree().create_timer(2 if nm == "A" else 4).timeout
	print(nm, " still fine, peers ", Net.peers.size())
	Net.stop()
	get_tree().quit()
