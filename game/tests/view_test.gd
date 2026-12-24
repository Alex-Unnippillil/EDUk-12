extends SceneTree
## Exercise gestures and transitions on the real scene without wall-clock waits.

const View = preload("res://ui/ferry_view.gd")
const LEFT = Vector2(352, 559)
const RIGHT = Vector2(928, 559)
var view: View = preload("res://ui/ferry.tscn").instantiate()
var failures := 0
var checks := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	root.add_child(view)
	view.set_process(false)
	var game := view.game
	var set_3d := view.cove
	_check(view is Node3D and set_3d.camera.projection == Camera3D.PROJECTION_PERSPECTIVE, "perspective scene")
	_check(set_3d.get_node("Water").mesh is PlaneMesh and set_3d.has_node("Shore"), "3D set")
	_check(set_3d.boats.size() == 2 and set_3d.insects.size() >= 5, "model pool")
	_check(set_3d.wings[0][0] != null and set_3d.wings[0][1] != null, "wing pivots")
	_check(view._dock(0).distance_to(LEFT) < 25 and view._dock(1).distance_to(RIGHT) < 25, "camera and touch alignment")
	var start_angle: float = set_3d.wings[0][0].rotation.y
	view._process(0.1)
	_check(set_3d.wings[0][0].rotation.y != start_angle, "wing flap")
	_check(view.ready_to_play and game.index == 0, "load ferry scene")
	_check(not game.return_one(-1) and not game.return_one(2) and not game.return_one(0), "invalid returns")
	_click(View.HELP)
	_check(view.hint > 0 and game.hint_side() == 0, "mouse requests help")
	view._process(3.1)
	_check(view.hint == 0, "hint expires")
	_drag(RIGHT, true)
	_check(view.pointer == View.NONE and view.grab == -1 and game.remaining == 3, "cancel drag")
	_drag(LEFT, false)
	_check(game.counts == [1, 0] and game.hint_side() == 1, "drag boards passenger")
	_tap(LEFT)
	_click(RIGHT)
	_check(game.counts == [2, 1] and game.hint_side() == -1, "overfill then board other boat")
	_tap(LEFT)
	_check(game.counts == [1, 1] and game.remaining == 1, "tap overload returns only its passenger")
	_click(View.UNDO)
	_check(game.counts == [1, 0], "undo preserves order after targeted return")
	_tap(RIGHT)
	_tap(RIGHT)
	_cross(0)
	for i in range(1, 4):
		for side in 2:
			for passenger in game.targets[side]:
				_tap(LEFT if side == 0 else RIGHT)
		_cross(i)
	_check(game.open_split, "last round accepts different splits")
	for passenger in 5:
		_tap(RIGHT)
	_check(not game.solved() and game.counts == [0, 5], "both boats need a passenger")
	_tap(RIGHT)
	_tap(LEFT)
	_check(game.counts == [1, 4], "free split corrected")
	_cross(4)
	_tap(View.AGAIN)
	_check(not view.finished and game.index == 0 and game.remaining == 3 and not game.undo(), "replay")
	print("Ferry scene tests: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _cross(i: int) -> void:
	_tap(View.UNDO)
	_check(view.game.solved() and view.flight > 0, "lock last flight %d" % i)
	view._process(View.FLIGHT + 0.01)
	_tap(View.HELP)
	_tap(View.UNDO)
	_check(view.travel > 0 and view.hint == 0 and view.game.solved(), "lock crossing %d" % i)
	view._process(0.72)
	_check(view.cove.boats[0].position.z < 1.0 and view.cove.camera.position.z < 17.0, "3D crossing %d" % i)
	view._process(View.CROSSING)
	_check(view.finished == (i == 4) and view.game.index == mini(i + 1, 4), "advance %d" % i)


func _drag(to: Vector2, cancel: bool) -> void:
	_touch(view._waiting(0), true)
	var motion := InputEventScreenDrag.new()
	motion.position = to
	view._input(motion)
	_check(view.grab == 0 and view.cursor == to, "drag follows finger")
	_touch(to, false, cancel)


func _tap(at: Vector2) -> void:
	_touch(at, true)
	_touch(at, false)


func _touch(at: Vector2, down: bool, cancel := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	event.canceled = cancel
	view._input(event)


func _click(at: Vector2) -> void:
	for down in [true, false]:
		var event := InputEventMouseButton.new()
		event.position = at
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = down
		view._input(event)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
