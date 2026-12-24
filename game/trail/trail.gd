extends Node3D
## Build directions by tapping arrows or neighbouring pads. Short plans fly automatically.
signal round_completed(index: int)
signal finished
signal placed

const Plan = preload("res://trail/plan.gd")
const Pond = preload("res://trail/pond.gd")
const CENTER = Vector2(1030, 393)
const RUN = 4
const ASK = 5
const GUIDE = 6
const NONE = -99
var reduced_motion := false:
	set(value):
		reduced_motion = value
		if is_node_ready():
			$Pond/Habitat.reduced_motion = value
var start_index := 0

@onready var pond: Pond = $Pond
@onready var compass: Node2D = $Layer/Compass
var plan := Plan.new()
var clock := 0.0
var idle := 0.0
var hint := 0.0
var fly := 0.0
var celebrate := 0.0
var complete := false
var pressed := -1
var last := -1
var feedback := 0.0
var previous: Vector2i
var _finger := NONE


func _ready() -> void:
	$Pond/Habitat.reduced_motion = reduced_motion
	_begin(start_index)


func _begin(i: int) -> void:
	plan.begin(i)
	previous = plan.cell
	celebrate = 0
	idle = 0
	hint = 3.0 if i == 0 else 0.0
	feedback = 0
	pond.prepare(plan)
	_animate()


func _process(delta: float) -> void:
	if complete:
		return
	clock += delta
	idle += delta
	feedback = maxf(0, feedback - delta)
	hint = maxf(0, hint - delta)
	if celebrate > 0:
		celebrate += delta
		if celebrate >= 1.15:
			if plan.index == Plan.ROUNDS.size() - 1:
				complete = true
				finished.emit()
				return
			_begin(plan.index + 1)
	elif fly > 0:
		fly = maxf(0.0, fly - delta / (0.12 if reduced_motion else 0.38))
		if fly == 0:
			if plan.cell == plan.goal:
				celebrate = 0.001
				round_completed.emit(plan.index)
				return
			if not plan.pending.is_empty():
				_launch()
	elif not plan.pending.is_empty() and idle > 1.85 and _finger == NONE:
		_launch()
	_animate()


func _animate() -> void:
	pond.pose(plan.cell, previous, 1.0 - fly, clock, smoothstep(0.0, 0.52, celebrate), reduced_motion)
	compass.queue_redraw()


func busy() -> bool:
	return complete or fly > 0 or celebrate > 0


func request_hint() -> void:
	if not busy():
		hint = 3.5
		idle = 0


func undo() -> void:
	if busy():
		return
	_clear_touch()
	previous = plan.cell
	plan.undo()
	if previous != plan.cell:
		fly = 1.0
	hint = 0
	idle = 0
	feedback = 0


func command(d: int) -> void:
	if busy():
		return
	_clear_touch()
	idle = 0
	hint = 0
	if d == ASK:
		request_hint()
		return
	if d == RUN:
		if plan.pending.is_empty():
			request_hint()
		else:
			_launch()
		return
	if d < 0 or d >= 4:
		return
	last = d
	feedback = 0.32
	if not plan.valid(d):
		request_hint()
		return
	plan.pending.append(d)
	if plan.pending.size() >= Plan.ROUNDS[plan.index].batch or plan.destination() == plan.goal:
		_launch()


func _launch() -> void:
	previous = plan.cell
	plan.commit_one()
	fly = 1.0
	idle = 0
	hint = 0
	placed.emit()


func _at(p: Vector2) -> int:
	for d in 4:
		if p.distance_to(CENTER + Vector2(Plan.DIRS[d]) * 130) <= 65:
			return d
	if p.distance_to(CENTER) < 57:
		return RUN
	if plan.pending.is_empty() and p.distance_to(pond.camera.unproject_position(pond.friend.position)) < 55:
		return GUIDE
	for tile in plan.pads:
		if p.distance_to(pond.screen(tile)) <= 67:
			var d := Plan.DIRS.find(tile - plan.destination())
			return d if d >= 0 else ASK
	return -1


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear_touch()


func _clear_touch() -> void:
	_finger = NONE
	pressed = -1


func _input(event: InputEvent) -> void:
	if busy():
		return
	if event is InputEventScreenTouch:
		_pointer(event.position, event.index, event.pressed, event.canceled)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(event.position, -1, event.pressed, false)
	elif event is InputEventKey and event.pressed and not event.echo:
		var d := [KEY_UP, KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_SPACE].find(event.keycode)
		if d >= 0:
			command(d)
			get_viewport().set_input_as_handled()


func _pointer(p: Vector2, finger: int, down: bool, canceled: bool) -> void:
	if down and not canceled:
		if _finger != NONE:
			return
		pressed = _at(p)
		if pressed < 0:
			return
		_finger = finger
	elif _finger == finger:
		_finger = NONE
		var d := pressed
		pressed = -1
		var released := _at(p)
		if not canceled and d == GUIDE:
			command(released if released >= 0 and released < 4 else ASK)
		elif not canceled and d == released:
			command(d)
	else:
		return
	get_viewport().set_input_as_handled()
