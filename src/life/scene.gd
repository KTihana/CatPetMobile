extends Node3D
## One thing you do together at home: a dinner, a bath, a game, a present. Home owns it and ends it.
var h: Screen                    # the home screen
var me: Pet
var step := 0
var amt := 0.0
var t := 0.0
var view := []                   # [from, to, fov] for the camera, or empty
func begin() -> void: pass
func tick(_dt: float) -> void: pass
func drag(_rel: Vector2) -> void: pass
func press() -> void: pass
func release() -> void: pass
func over() -> bool: return not is_inside_tree() or h.mode == "" or is_queued_for_deletion()
func wait(s: float) -> bool:                       # false when the scene has ended meanwhile
	await get_tree().create_timer(s).timeout
	return is_instance_valid(self) and not over()
func at(p: Vector3) -> Vector2: return h.cam.unproject_position(p)
func finger_on(plane: Plane) -> Vector3: return h.on_plane(h.finger, plane)
