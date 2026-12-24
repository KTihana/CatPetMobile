extends Node
## Phone senses: tilt, shake, swing, microphone and camera, each with a keyboard stand-in on a PC.
signal shaken(strength)
signal swung(strength)
signal clapped
var tilt := Vector2.ZERO          # -1..1, x right, y towards you
var _rest := Vector3.ZERO
var _low := Vector3.ZERO
var _shake := 0.0
var _swing_cool := 0.0
var has_motion := false
# microphone
var listening := false
var level := 0.0                  # smoothed loudness 0..1
var pitch := 0.0                  # Hz, 0 = none
var noise := 0.02
var _mic: AudioStreamPlayer
var _cap: AudioEffectCapture
var _clap := 0.0
var fake_voice := -1.0            # tests and the V key
# camera
var cam_tex: Texture2D
var cam_feed: CameraFeed

func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS

func _process(dt: float) -> void:
	var a := Input.get_accelerometer()
	var g := Input.get_gravity()
	if g == Vector3.ZERO: g = a
	var key := Vector2(Input.get_axis("ui_left", "ui_right"), Input.get_axis("ui_up", "ui_down"))
	if g.length() > 1.0:
		has_motion = true
		var u := g.normalized()
		if _rest == Vector3.ZERO: _rest = u
		_rest = _rest.lerp(u, 1.0 - exp(-dt * 0.08))       # slowly learn how you hold it
		tilt = tilt.lerp(Vector2(clampf((u.x - _rest.x * 0.3) * 2.0, -1, 1), clampf((u.z - _rest.z) * 2.0, -1, 1)), 1.0 - exp(-dt * 12.0))
		_low = _low.lerp(a, 1.0 - exp(-dt * 6.0))
		var jolt := (a - _low).length()
		_shake = maxf(0, _shake - dt * 9.0) + (jolt * dt * 6.0 if jolt > 7.0 else 0.0)
		if _shake > 3.2:
			_shake = 0
			shaken.emit(clampf(jolt / 20.0, 0.3, 1.0))
		_swing_cool -= dt
		if jolt > 13.0 and _swing_cool <= 0:
			_swing_cool = 0.8
			swung.emit(clampf(jolt / 28.0, 0.35, 1.0))
	else: tilt = tilt.lerp(key, 1.0 - exp(-dt * 8.0))
	if not State.s.get("set", {}).get("tilt", true): tilt = key
	if listening: _hear(dt)

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo:
		if e.keycode == KEY_R:
			shaken.emit(0.7)
			swung.emit(0.8)
		if e.keycode == KEY_C and listening: clapped.emit()

# --- microphone. Sound is measured and thrown away at once; nothing is stored or sent.
func listen(on: bool) -> bool:
	if on == listening: return listening
	if on:
		if not State.s.set.mic: return false
		if OS.get_name() == "Android" and not ("android.permission.RECORD_AUDIO" in OS.get_granted_permissions()):
			OS.request_permission("android.permission.RECORD_AUDIO")
		if not _mic and not State.test_mode:
			AudioServer.add_bus()
			var b := AudioServer.bus_count - 1
			AudioServer.set_bus_name(b, "Mic")
			AudioServer.set_bus_mute(b, true)
			_cap = AudioEffectCapture.new()
			AudioServer.add_bus_effect(b, _cap)
			_mic = AudioStreamPlayer.new()
			_mic.stream = AudioStreamMicrophone.new()
			_mic.bus = "Mic"
			add_child(_mic)
		if _mic: _mic.play()
	elif _mic: _mic.stop()
	listening = on
	level = 0
	pitch = 0
	return listening

func _hear(dt: float) -> void:
	var rms := 0.0
	_clap -= dt
	if fake_voice >= 0 or Input.is_key_pressed(KEY_V):
		rms = 0.35
		pitch = fake_voice if fake_voice > 0 else 260.0 + 160.0 * sin(Time.get_ticks_msec() * 0.004)
	elif _cap:
		var n := _cap.get_frames_available()
		if n < 1024: return
		var f := _cap.get_buffer(n)
		var peak := 0.0
		var step := 4
		var m := mini(f.size() / step, 512)
		var x := PackedFloat32Array()
		for i in m:
			var v := f[f.size() - (m - i) * step].x
			x.append(v)
			rms += v * v
			peak = maxf(peak, absf(v))
		rms = sqrt(rms / m)
		noise = lerpf(noise, rms, 0.002 if rms > noise else 0.08)
		if peak > 0.45 and rms < peak * 0.34 and _clap <= 0:
			_clap = 0.5
			clapped.emit()
		pitch = _find_pitch(x, AudioServer.get_mix_rate() / step) if rms > noise * 2.5 + 0.008 else 0.0
	else:
		pitch = 0.0
	var l := clampf((rms - noise * 1.5) * 5.0, 0, 1)
	level = lerpf(level, l, 0.6 if l > level else 0.25)

## Autocorrelation over the human singing range.
static func _find_pitch(x: PackedFloat32Array, rate: float) -> float:
	var lo := int(rate / 900.0)
	var hi := mini(int(rate / 90.0), x.size() / 2)
	var w := x.size() - hi
	var e0 := 0.0
	for i in range(0, w, 2): e0 += x[i] * x[i]
	if e0 < 1e-6: return 0.0
	var best := 0.0
	var bl := 0
	var r := PackedFloat32Array()
	for lag in range(lo, hi):
		var c := 0.0
		var e := 0.0
		for i in range(0, w, 2):
			c += x[i] * x[i + lag]
			e += x[i + lag] * x[i + lag]
		var k := c / sqrt(e0 * e + 1e-9)
		r.append(k)
		best = maxf(best, k)
	if best < 0.6: return 0.0
	for i in range(1, r.size() - 1):      # first strong peak, so we don't drop an octave
		if r[i] > best * 0.9 and r[i] >= r[i - 1] and r[i] >= r[i + 1]:
			bl = lo + i
			break
	return rate / bl if bl > 0 else 0.0

# --- camera. Frames are shown and measured on the phone only.
func camera(on: bool, front := false) -> bool:
	if not on:
		if cam_feed: cam_feed.feed_is_active = false
		cam_feed = null
		cam_tex = null
		return false
	if not State.s.set.cam: return false
	if OS.get_name() == "Android" and not ("android.permission.CAMERA" in OS.get_granted_permissions()): OS.request_permission("android.permission.CAMERA")
	CameraServer.monitoring_feeds = true
	return _pick(front)
func _pick(front: bool) -> bool:
	var best: CameraFeed = null
	for f in CameraServer.feeds():
		if best == null or f.get_position() == (CameraFeed.FEED_FRONT if front else CameraFeed.FEED_BACK): best = f
	if best == null: return false
	if best.formats.size():
		var pick := 0
		for i in best.formats.size():
			if absi(int(best.formats[i].get("width", 0)) - 1280) < absi(int(best.formats[pick].get("width", 0)) - 1280): pick = i
		best.set_format(pick, {})
	best.feed_is_active = true
	cam_feed = best
	return true
