extends Node
## Phone senses: tilt, shake and camera, each with a keyboard stand-in on a PC.
signal shaken(strength)
var tilt := Vector2.ZERO          # -1..1, x right, y towards you
var _rest := Vector3.ZERO
var _low := Vector3.ZERO
var _shake := 0.0
var has_motion := false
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
	else: tilt = tilt.lerp(key, 1.0 - exp(-dt * 8.0))
	if not State.s.get("set", {}).get("tilt", true): tilt = key

func _unhandled_key_input(e: InputEvent) -> void:
	if e.pressed and not e.echo:
		if e.keycode == KEY_R: shaken.emit(0.7)

# --- camera. Frames are shown and measured on the phone only.
var _asked := false
func camera(on: bool, front := false) -> bool:
	if not on:
		if cam_feed: cam_feed.feed_is_active = false
		cam_feed = null
		cam_tex = null
		return false
	if not State.s.set.cam: return false
	if OS.get_name() == "Android" and not ("android.permission.CAMERA" in OS.get_granted_permissions()):
		if not _asked: OS.request_permission("android.permission.CAMERA")
		_asked = true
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
