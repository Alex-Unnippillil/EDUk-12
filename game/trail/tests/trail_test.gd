extends SceneTree
## godot --headless --path game --script res://trail/tests/trail_test.gd
const Trail = preload("res://trail/trail.gd")
const Plan = preload("res://trail/plan.gd")
const Stage = preload("res://trail/trail.tscn")
var view: Trail
var wins: Array[int] = []
var ends := 0
var moves := 0
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _start(i: int, reduced: bool) -> void:
	view = Stage.instantiate()
	view.start_index = i
	view.reduced_motion = reduced
	root.add_child(view)
	view.set_process(false)
	view.round_completed.connect(func(index): wins.append(index))
	view.finished.connect(func(): ends += 1)
	view.placed.connect(func(): moves += 1)


func _run() -> void:
	_start(2, true)
	_check(view.plan.index == 2 and not view.pond.petals[0].visible, "resume and reduced motion")
	_check(not view.plan.valid(-1) and not view.plan.valid(4), "invalid directions")
	view.command(0)
	_check(view.hint > 0 and view.plan.history.is_empty(), "water prompts an alternate move")
	_tap(view.pond.screen(view.plan.cell + Vector2i.LEFT), true)
	_check(view.plan.pending.is_empty(), "cancelled tap")
	_tap(view.pond.screen(view.plan.cell + Vector2i.LEFT))
	_check(view.plan.pending == [3], "tap adjacent pad to plan")
	view.undo()
	_check(view.plan.pending.is_empty(), "undo planned move")
	for down in [true, false]:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		mouse.pressed = down
		mouse.position = view.pond.camera.unproject_position(view.pond.friend.position) if down else view.pond.screen(view.plan.cell + Vector2i.LEFT)
		view._input(mouse)
	_check(view.plan.pending == [3], "guide the firefly to an adjacent pad")
	_tap(Trail.CENTER)
	_check(view.fly > 0 and moves == 1, "run partial plan and emit one move")
	view._process(0.5)
	view.undo()
	view._process(0.5)
	_check(view.plan.cell == Vector2i(2, 0), "undo recorded move")
	var key := InputEventKey.new()
	key.keycode = KEY_LEFT
	key.pressed = true
	view._input(key)
	view._process(2)
	view._process(0.5)
	_check(view.plan.cell == Vector2i(1, 0), "idle launches short plan")
	_check(moves == 2, "cancel, hints and undo stay silent")
	moves = 0
	view.free()
	_start(0, false)
	for i in Plan.ROUNDS.size():
		_check(view.plan.index == i, "enter round %d" % i)
		_check(view.plan.pads.size() == view.plan._distance.size(), "no isolated pads")
		for tile in view.plan.pads:
			var p := view.pond.screen(tile)
			_check(Rect2(115, 250, 675, 305).has_point(p), "play area %s" % p)
		var steps := 0
		while view.celebrate == 0 and steps < 32:
			var d := view.plan.suggest()
			_check(view.plan.valid(d), "hint advances toward flower")
			if d < 0:
				break
			_tap(Trail.CENTER + Vector2(Plan.DIRS[d])*130)
			while view.fly > 0:
				view.undo()
				view._process(0.45)
			steps += 1
		_check(view.celebrate > 0 and wins.size() == i+1, "round completed once")
		view._process(1.25)
	view._process(4)
	_check(wins == [0, 1, 2, 3, 4, 5] and ends == 1, "ordered wins and finish once")
	_check(moves == 22, "each auto-launched step emits placed")
	print("Lily Trail: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _tap(at: Vector2, cancel := false) -> void:
	for down in [true, false]:
		var touch := InputEventScreenTouch.new()
		touch.position = at
		touch.pressed = down
		touch.canceled = not down and cancel
		view._input(touch)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
