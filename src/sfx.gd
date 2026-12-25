extends Node
## Music, effects, meows, purring and vibration.
const PITCH := [1.45, 1.12, 0.92]      # kitten, teen, adult
var pool: Array[AudioStreamPlayer] = []
var pi := 0
var mus: AudioStreamPlayer
var purr_p: AudioStreamPlayer
var rain_p: AudioStreamPlayer
var song := ""
var cache := {}
var purring := 0.0
var _buzz := 0.0

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for b in ["Music", "Fx"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	for i in 14:
		var p := AudioStreamPlayer.new()
		p.bus = "Fx"
		add_child(p)
		pool.append(p)
	mus = _loop(null, "Music")
	purr_p = _loop("purr", "Fx")
	rain_p = _loop("rain", "Fx")
	volumes()

func _loop(n: Variant, bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	p.volume_db = -60
	add_child(p)
	if n:
		var s: AudioStreamWAV = load("res://assets/sfx/%s.wav" % n).duplicate()
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = int(s.get_length() * s.mix_rate)
		p.stream = s
	return p

func volumes() -> void:
	var s: Dictionary = State.s.get("set", {})
	var q: bool = s.get("quiet", false)
	for a in [["Music", s.get("music", 0.7)], ["Fx", s.get("sound", 0.9)]]:
		var i := AudioServer.get_bus_index(a[0])
		if i >= 0:
			AudioServer.set_bus_volume_db(i, linear_to_db(maxf(a[1], 0.0001)))
			AudioServer.set_bus_mute(i, q or a[1] <= 0.01)

func play(n: String, pitch := 1.0, vol := 0.0) -> void:
	if not cache.has(n): cache[n] = load("res://assets/sfx/%s.wav" % n)
	pi = (pi + 1) % pool.size()
	var p := pool[pi]
	p.stream = cache[n]
	p.pitch_scale = maxf(0.05, pitch * randf_range(0.97, 1.04))
	p.volume_db = vol
	p.play()

func meow(cat: int, stage: int, kind := "hi", pitch := 1.0, vol := 0.0) -> void:
	play("meow_%d_%s" % [cat, kind], PITCH[stage] * pitch, vol)

func music(n: String) -> void:
	if song == n: return
	song = n
	var t := create_tween()
	if mus.playing: t.tween_property(mus, "volume_db", -40.0, 0.35)
	t.tween_callback(func():
		if song == "":
			mus.stop()
			return
		var s: AudioStreamOggVorbis = load("res://assets/music/%s.ogg" % song)
		s.loop = true
		mus.stream = s
		mus.volume_db = -6
		mus.play())

func song_time() -> float: return mus.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency() if mus.playing else 0.0
func purr(on: bool) -> void: purring = 1.0 if on else 0.0
func rain(on: bool) -> void: _fade(rain_p, on, -14.0)

var _rain_tw: Tween
func _fade(p: AudioStreamPlayer, on: bool, v: float) -> void:
	if _rain_tw: _rain_tw.kill()
	if on and not p.playing: p.play()
	var t := create_tween()
	_rain_tw = t
	t.tween_property(p, "volume_db", v if on else -60.0, 0.6)
	if not on: t.tween_callback(p.stop)

func buzz(ms: int, amp := 0.6) -> void:
	if State.s.get("set", {}).get("haptics", true): Input.vibrate_handheld(ms, clampf(amp, 0.05, 1.0))

func _process(dt: float) -> void:
	if purring > 0 and not purr_p.playing: purr_p.play()
	if purr_p.playing:
		purr_p.volume_db = lerpf(purr_p.volume_db, -3.0 if purring > 0 else -62.0, 1.0 - exp(-dt * (6.0 if purring > 0 else 3.0)))
		if purring == 0 and purr_p.volume_db < -58: purr_p.stop()
	if purring > 0:            # you can feel it too
		_buzz -= dt
		if _buzz <= 0:
			_buzz = 0.16
			buzz(70, 0.18)
