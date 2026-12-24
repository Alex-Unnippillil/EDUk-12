extends Node3D
## The scene owns gestures and animation. The rules know only groups of passengers.

signal round_completed(index: int)
signal activity_finished
signal placed

var start_index := 0
var reduced_motion := false
var hosted := false

const Ferry = preload("res://domain/ferry.gd")
const UNDO = Vector2(103, 90)
const HELP = Vector2(1177, 90)
const AGAIN = Vector2(640, 494)
const FLIGHT = 0.32
const CROSSING = 2.1
const NONE = -99

const Cove = preload("res://world/cove.gd")
@onready var cove: Cove = $Cove
@onready var controls: Node2D = $Interface/Controls

var game := Ferry.new()
var pack: Dictionary
var clock := 0.0
var idle := 0.0
var hint := 0.0
var travel := 0.0
var finished := false
var flight := 0.0
var landing := -1
var origin := Vector3.ZERO
var pointer := NONE
var grab := -1
var cursor := Vector2.ZERO
var _down := Vector2.ZERO
var ready_to_play := false


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/k_ferry.json"))
	if data is Dictionary and game.load_pack(data):
		pack = data
		game.index = clampi(start_index, 0, game.round_count - 1)
		game.reset_round()
		if cove.has_node("Habitat"):
			cove.get_node("Habitat").reduced_motion = reduced_motion
		ready_to_play = true
		cove.place_cast(self)
		return
	push_error("Missing or invalid ferry pack. Include content/*.json in the export.")
	var error := Label.new()
	error.text = "Could not open the ferry activities. Check the content pack."
	error.position = Vector2(180, 320)
	error.add_theme_font_size_override("font_size", 28)
	add_child(error)
	set_process(false)


func _process(delta: float) -> void:
	clock += delta
	idle += delta
	hint = maxf(0, hint - delta)
	flight = maxf(0, flight - delta)
	if game.solved() and not finished and flight == 0:
		travel += delta
		if travel >= (0.55 if reduced_motion else CROSSING):
			round_completed.emit(game.index)
			finished = not game.advance()
			if finished:
				activity_finished.emit()
			travel = 0
			idle = 0
	cove.place_cast(self)
	controls.queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		pointer = NONE
		grab = -1


func _input(event: InputEvent) -> void:
	if not ready_to_play or (hosted and finished):
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if event.index == pointer:
				_notification(NOTIFICATION_APPLICATION_FOCUS_OUT)
		elif event.pressed:
			_press(event.position, event.index)
		else:
			_release(event.position, event.index)
	elif event is InputEventScreenDrag and event.index == pointer:
		cursor = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position, -1)
		else:
			_release(event.position, -1)
	elif event is InputEventMouseMotion and pointer == -1:
		cursor = event.position


func _press(p: Vector2, finger: int) -> void:
	if pointer != NONE or (game.solved() and not finished):
		return
	pointer = finger
	_down = p
	cursor = p
	if finished:
		return
	for i in game.remaining:
		if p.distance_to(_waiting(i)) <= 68:
			grab = i
			return


func _release(p: Vector2, finger: int) -> void:
	if finger != pointer:
		return
	pointer = NONE
	var dragging := grab >= 0
	grab = -1
	idle = 0
	hint = 0
	if finished:
		if p.distance_to(AGAIN) < 92 and _down.distance_to(AGAIN) < 92:
			finished = false
			game.load_pack(pack)
		return
	if not dragging and p.distance_to(UNDO) < 65 and _down.distance_to(UNDO) < 65:
		flight = 0
		game.undo()
		return
	if not dragging and p.distance_to(HELP) < 65 and _down.distance_to(HELP) < 65:
		hint = 3
		return
	var side := _boat_at(p)
	if side < 0 or (not dragging and _boat_at(_down) != side):
		if dragging:
			hint = 1.6
		return
	if not dragging and _overloaded(side):
		flight = 0
		game.return_one(side)
	elif game.remaining > 0:
		origin = cove.camera.project_position(p - Vector2(0,40), 14.4) if dragging else cove.waiting(0, game.remaining, clock)
		if game.board(side):
			landing = side
			flight = 0.08 if reduced_motion else FLIGHT
			placed.emit()
	else:
		hint = 2


func _boat_at(p: Vector2) -> int:
	for side in 2:
		if _overloaded(side) and p.distance_to(_dock(side) + Vector2(0, -165)) <= 48:
			return side
		if absf(p.x - _dock(side).x) <= 274 and absf(p.y - (_dock(side).y - 10)) <= 118:
			return side
	return -1


func _overloaded(side: int) -> bool:
	if game.open_split:
		return game.counts[side] == game.total
	return game.counts[side] > game.targets[side]



func _dock(side: int) -> Vector2:
	return cove.camera.unproject_position(cove.boats[side].position + Vector3.UP * 0.3)


func _waiting(i: int) -> Vector2:
	return cove.camera.unproject_position(cove.waiting(i, game.remaining, clock))
