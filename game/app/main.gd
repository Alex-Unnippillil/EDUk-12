extends Node
## Activity host. The journal has no network, identifiers or time-based rewards.
const Journal = preload("res://app/journal.gd")
const MAP = preload("res://app/islands.tscn")
const Islands = preload("res://app/islands.gd")
const FERRY = preload("res://ui/ferry.tscn")
const BOARD = preload("res://garden/workshop.tscn")
const TRAIL = preload("res://trail/trail.tscn")
const ACTIVITIES = [FERRY,BOARD,BOARD,TRAIL]
const TITLES = ["Firefly Ferry","Pattern Pier","Shape Studio","Lily Trail"]
const POP = preload("res://audio/drop.wav")
const CHIME = preload("res://audio/spark.wav")
const UNDO := Vector2(103,90)
const HINT := Vector2(1177,90)
const HOME := Vector2(640,65)
const SOUND := Vector2(1194,77)
const MOTION := Vector2(628,640)
const ECO := Vector2(917,640)
const CONTINUE := Vector2(323,640)
const NONE := -99
var journal := Journal.new()
var activity := -1
var current: Node
var current_round := 0
var clock := 0.0
var sparkle := 0.0
var did_finish := -1
var saved := true
var _finger := NONE
var _target := -1
var _fade := 0.0
var _next := -1
var _selected := 0
@onready var hud: Node2D = $Overlay/Interface


func _ready() -> void:
	$Pop.stream = POP
	$Twinkle.stream = CHIME
	journal.restore()
	var best := -1
	for i in 4:
		if journal.marks[i]<Journal.LENGTHS[i] and journal.marks[i]>best:
			_selected=i
			best=journal.marks[i]
	_quality()
	_show(-1)
	get_tree().auto_accept_quit = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST and activity>=0:
			_transition(-1)
		else:
			get_tree().quit()
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()


func _quality() -> void:
	Engine.max_fps = 30 if journal.eco else 60
	get_viewport().scaling_3d_scale = 0.78 if journal.eco else 1.0
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if journal.eco else Viewport.MSAA_2X


func _click() -> void:
	if journal.sound:
		$Pop.play()


func _completed(round_id: int) -> void:
	if journal.complete(activity,round_id):
		saved = journal.save()
	current_round = mini(round_id+1, Journal.LENGTHS[activity]-1)
	sparkle = 1.2
	if journal.sound:
		$Twinkle.play()


func _finished() -> void:
	did_finish = activity
	_selected = (activity+1)%4
	_transition(-1)


func _show(id: int) -> void:
	_cancel()
	if is_instance_valid(current):
		$Stage.remove_child(current)
		current.queue_free()
	activity = id
	if id<0:
		current = MAP.instantiate()
		current.reduced_motion = journal.reduced_motion
		if did_finish>=0:
			sparkle = 1.85
			current.reward = did_finish
			did_finish = -1
		$Stage.add_child(current)
		return
	sparkle = 0
	_selected = id
	current = ACTIVITIES[id].instantiate()
	current_round = journal.marks[id] % Journal.LENGTHS[id]
	current.start_index = current_round
	current.reduced_motion = journal.reduced_motion
	if id==0:
		current.hosted = true
		current.activity_finished.connect(_finished)
	else:
		current.finished.connect(_finished)
		if id in [1,2]:
			current.shapes = id==2
	current.round_completed.connect(_completed)
	current.placed.connect(_click)
	$Stage.add_child(current)


func _transition(to: int) -> void:
	if _fade!=0:
		return
	_cancel()
	_next = to
	current.process_mode = Node.PROCESS_MODE_DISABLED
	_fade = 0.001


func _process(dt: float) -> void:
	clock += dt
	sparkle = maxf(0,sparkle-dt)
	if _fade!=0:
		var amount := dt*(14.0 if journal.reduced_motion else 4.6)
		if _fade>0:
			_fade = minf(1.0,_fade+amount)
			if _fade>=1.0:
				_show(_next)
				_fade = -1.0
		else:
			_fade = minf(0.0,_fade+amount)
	hud.queue_redraw()


func _cancel() -> void:
	_finger = NONE
	_target = -1
	if activity<0 and is_instance_valid(current):
		current.selected = -1


func _at(p: Vector2) -> int:
	if activity>=0:
		if p.distance_to(HOME)<61:
			return 4
		if activity!=0 and p.distance_to(UNDO)<65:
			return 5
		if activity!=0 and p.distance_to(HINT)<65:
			return 6
		return -1
	if p.distance_to(SOUND)<61:
		return 7
	if absf(p.y-640)<46:
		if absf(p.x-MOTION.x)<137:
			return 8
		if absf(p.x-ECO.x)<137:
			return 9
		if absf(p.x-CONTINUE.x)<145:
			return 10
	for i in 4:
		var v: Vector2 = p-Islands.CENTRES[i]
		if absf(v.x)<=137 and v.y>=-145 and v.y<=173:
			return i
	return -1


func _activate(id: int) -> void:
	if id in [0,1,2,3,10]:
		_click()
		_transition(_selected if id==10 else id)
	elif id==4:
		_click()
		_transition(-1)
	elif id==5:
		current.undo()
	elif id==6:
		current.request_hint()
	elif id in [7,8,9]:
		match id:
			7:
				journal.sound = not journal.sound
				if not journal.sound:
					$Pop.stop()
					$Twinkle.stop()
			8:
				journal.reduced_motion = not journal.reduced_motion
				current.reduced_motion = journal.reduced_motion
				current.get_node("Bay/Habitat").reduced_motion = journal.reduced_motion
			9:
				journal.eco = not journal.eco
				_quality()
		_click()
		saved = journal.save()


func _input(event: InputEvent) -> void:
	if _fade!=0:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode==KEY_ESCAPE and activity>=0:
			_transition(-1)
		elif activity<0 and event.keycode>=KEY_1 and event.keycode<=KEY_4:
			_activate(event.keycode-KEY_1)
		elif activity<0 and event.keycode in [KEY_ENTER,KEY_SPACE]:
			_activate(10)
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if event.index==_finger:
				_cancel()
		else:
			_point(event.position,event.index,event.pressed)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_point(event.position,-1,event.pressed)


func _point(p: Vector2, finger: int, pressed: bool) -> void:
	var target := _at(p)
	if pressed and _finger==NONE and target>=0:
		_finger = finger
		_target = target
		if activity<0 and target<4:
			current.selected = target
	elif not pressed and _finger==finger:
		var click := _target==target
		_cancel()
		if click:
			_activate(target)
