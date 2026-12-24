extends SceneTree
## Run both real workshop scenes without waiting for frame timers or a GPU.

const Workshop = preload("res://garden/workshop.gd")
const SCENE = preload("res://garden/workshop.tscn")
var game: Workshop
var failures := 0
var checks := 0
var completions: Array[int] = []
var finishes := 0
var placements := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for shapes in [false, true]:
		_validate_pack(shapes)
		_start(shapes, 0, false)
		_check(game.rows.size() == 6, "six authored rounds in each pack")
		for i in 6:
			_play_round(i)
		_check(completions == [0, 1, 2, 3, 4, 5], "one completion signal per round")
		_check(finishes == 1 and game.phase == "end", "one activity completion")
		game._process(2.0)
		_check(finishes == 1, "no duplicate end signal")
		game.free()
		# Recreate the activity from a later save, with short transitions.
		_start(shapes, 4, true)
		_check(game.index == 4 and game.step == 0, "resume at the saved round")
		_check(not game.get_node("Bay/Habitat").is_processing(), "reduced scenery motion")
		_play_round(4)
		_check(game.index == 5 and completions == [4], "resume advances to next round")
		game.free()
	print("Workshop tests: %d checks, %d failures" % [checks, failures])
	quit(0 if failures == 0 else 1)


func _validate_pack(shapes: bool) -> void:
	var pack: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Workshop.PACKS[int(shapes)]))
	_check(Workshop.valid(pack, shapes), "accept authored pack")
	_check(not Workshop.valid(pack, not shapes), "reject opposite activity")
	_check(not Workshop.valid({}, shapes), "missing version and rounds")
	_check(not Workshop.valid({"version": 1, "rounds": []}, shapes), "empty rounds")
	var broken := pack.duplicate(true)
	broken.version = 4
	_check(not Workshop.valid(broken, shapes), "unsupported version")
	broken = pack.duplicate(true)
	broken.rounds.append(broken.rounds[0])
	_check(not Workshop.valid(broken, shapes), "duplicate round ID")
	for bad_choices in [[], ["circle"], ["star", "star"], ["star", "unknown"]]:
		broken = pack.duplicate(true)
		broken.rounds[0].choices = bad_choices
		_check(not Workshop.valid(broken, shapes), "invalid choice list")
	if shapes:
		broken = pack.duplicate(true)
		broken.rounds[0].erase("picture")
		_check(not Workshop.valid(broken, true), "reject missing picture name")
		for tile in [["circle", 0, 0, 20, 0], ["square", 0], ["square", 0, 0, -2, 0],
				["square", 170, 0, 30, 0], ["square", 0, 0, 20, "bad"]]:
			broken = pack.duplicate(true)
			broken.rounds[0].tiles = [tile]
			_check(not Workshop.valid(broken, true), "reject malformed or unreachable shape")
	else:
		for holes in [[], [-1], [6], [0.5], [2, 2], [1, 2, 3, 4]]:
			broken = pack.duplicate(true)
			broken.rounds[0].holes = holes
			_check(not Workshop.valid(broken, false), "invalid pattern holes")
		broken = pack.duplicate(true)
		broken.rounds[0].unit = ["star", "triangle"]
		_check(not Workshop.valid(broken, false), "missing pattern solution")


func _start(shapes: bool, index: int, quiet: bool) -> void:
	completions.clear()
	finishes = 0
	placements = 0
	game = SCENE.instantiate()
	game.shapes = shapes
	game.start_index = index
	game.reduced_motion = quiet
	game.round_completed.connect(func(i: int): completions.append(i))
	game.finished.connect(func(): finishes += 1)
	game.placed.connect(func(): placements += 1)
	root.add_child(game)
	game.set_process(false)


func _play_round(index: int) -> void:
	var label := "Round %d " % index
	_check(game.index == index and game.phase == "play" and game.step == 0, label + "opens cleanly")
	var count := game.holes.size()
	var start := placements
	game.undo()
	_check(game.step == 0, label + "undo at start is safe")
	_click(Vector2(145, 536))
	game._process(0.1)
	var solution := _expected()
	var hint_at := game.camera.unproject_position(game.tokens[solution].global_position)
	_check(game.helpful > 0 and hint_at.y < game.choice_position(solution).y, label + "hint lifts answer")
	game._process(3.0)
	_check(game.helpful == 0, label + "hint expires")
	var pos := game.choice_position(_expected())
	_touch(pos, true)
	_touch(pos, false, 2)
	_check(game.finger == 1, label + "ignore another finger")
	_touch(pos, false, 1, true)
	_check(game.holding == -1 and game.step == 0, label + "cancel drag")
	_touch(pos, true)
	_touch(Vector2(8, 8), false)
	_check(game.phase == "play" and placements == start, label + "release off board")
	var wrong := (_expected() + 1) % game.tokens.size()
	_click(game.choice_position(wrong))
	_check(game.step == 0 and game.missed_id == wrong and game.helpful > 0, label + "wrong and retry")
	_check(game.phase == "play" and placements == start, label + "no credit for incorrect choice")
	if count > 1:
		_place(true)
		_check(game.phase == "play", label + "accept next placement")
		if game.phase != "play":
			return
		game._process(0.6)
		_check(game.step == 1, label + "waiting does not place another piece")
		game.undo()
		_check(game.step == 0 and game.sockets[game.holes[0]].visible, label + "undo a piece")
	for step in count:
		_check(game.step == step and game.phase == "play", label + "active hole")
		if game.step != step or game.phase != "play":
			return
		_place(step % 2 == 0)
	_check(game.step == count and game.phase == "cheer", label + "completion")
	_check(not completions.is_empty() and completions.back() == index, label + "correct round signal")
	game.undo()
	_check(game.step == count, label + "lock during celebration")
	game._process(2.0)


func _expected() -> int:
	# Read the authored unit or picture directly, independently of answer().
	var at: int = game.holes[game.step]
	var key: String = game.row.tiles[at][0] if game.shapes else game.row.unit[at % game.row.unit.size()]
	return game.row.choices.find(key)


func _place(drag: bool) -> void:
	var i := _expected()
	var start := game.choice_position(i)
	var prev := placements
	var step := game.step
	var hole: int = game.holes[step]
	_check(i >= 0 and game.answer() == i, "solution agrees with content")
	if drag:
		var dest := game.camera.unproject_position(game.sockets[hole].global_position)
		_touch(start, true)
		var event := InputEventScreenDrag.new()
		event.index = 1
		event.position = dest
		game._input(event)
		_check(game.cursor == dest, "drag follows finger")
		_touch(dest, false)
	else:
		_click(start)
	_check(game.phase == "place" and placements == prev + 1, "accept one placement")
	_click(start)
	game.undo()
	_check(game.step == step and placements == prev + 1, "ignore input in flight")
	game._process(0.1 if game.reduced_motion else 0.4)
	_check(game.step == step + 1 and game.tiles[hole].visible, "visible tile lands")


func _touch(pos: Vector2, pressed: bool, id := 1, cancelled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position = pos
	event.index = id
	event.pressed = pressed
	event.canceled = cancelled
	game._input(event)


func _click(pos: Vector2) -> void:
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.position = pos
		event.pressed = pressed
		game._input(event)


func _check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
