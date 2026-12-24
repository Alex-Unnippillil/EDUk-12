extends Node
## Host the six activities and independent village, story and outfit scenes.
const Journal = preload("res://app/journal.gd")
const MAP = preload("res://app/islands.tscn")
const Islands = preload("res://app/islands.gd")
const FERRY = preload("res://ui/ferry.tscn")
const BOARD = preload("res://garden/workshop.tscn")
const TRAIL = preload("res://trail/trail.tscn")
const LITERACY = preload("res://literacy/literacy.tscn")
const STUDIO = preload("res://app/studio.tscn")
const STORY = preload("res://app/story.tscn")
const Studio = preload("res://app/studio.gd")
const Dress = preload("res://app/wardrobe.gd")
const ACTIVITIES = [FERRY,BOARD,BOARD,TRAIL,LITERACY,LITERACY]
const TITLES = ["Firefly Ferry","Pattern Pier","Shape Studio","Lily Trail","Letter Grove","Sound Safari"]
const POP = preload("res://audio/drop.wav")
const CHIME = preload("res://audio/spark.wav")
const UNDO := Vector2(103,90)
const HINT := Vector2(1177,90)
const HOME := Vector2(640,65)
const SOUND := Vector2(1194,77)
const MOTION := Vector2(995,559)
const ECO := Vector2(995,642)
const CONTINUE := Vector2(640,587)
const OUTFIT := Vector2(251,587)
const NONE := -99
const MENU := -1
const VILLAGE := -2
const STYLE := -3
const CINEMA := -4
const VILLAGE_FILE := "res://village/village.tscn"
var journal := Journal.new()
var activity := MENU
var current: Node
var current_round := 0
var clock := 0.0
var sparkle := 0.0
var did_finish := -1
var saved := true
var _finger := NONE
var _target := -1
var _fade := 0.0
var _next := MENU
var _selected := 0
var _source := MENU
var _studio_from := MENU
var _after_movie := VILLAGE
var _spawn := -1
var _resume := false
var _location := Vector3.ZERO
var _discoveries := []
@onready var hud: Node2D = $Overlay/Interface


func _ready() -> void:
	$Pop.stream = POP
	$Twinkle.stream = CHIME
	journal.restore()
	_quality()
	_show(MENU)
	_describe_scene()
	get_tree().auto_accept_quit = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if what == NOTIFICATION_WM_GO_BACK_REQUEST and activity!=MENU:
			_back()
		elif not OS.has_feature("web"):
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
	_describe_scene()
	sparkle = 1.2
	if journal.sound:
		$Twinkle.play()


func _finished() -> void:
	did_finish = activity
	_selected = (activity+1)%ACTIVITIES.size()
	_after_movie = _source
	_transition(_source if journal.reduced_motion else CINEMA)


func _explore() -> void:
	_spawn=-1
	_resume=false
	_after_movie=VILLAGE
	did_finish=-1
	if not journal.intro_seen and not journal.reduced_motion:
		_transition(CINEMA)
	else:
		_transition(VILLAGE)


func _movie_end() -> void:
	if did_finish<0:
		journal.intro_seen=true
		saved=journal.save()
	_transition(_after_movie)


func _enter(id:int) -> void:
	if _fade or id<0 or id>=ACTIVITIES.size():
		return
	_source = activity
	_spawn=id
	_resume=false
	_click()
	_transition(id)


func _outfit() -> void:
	if _fade:
		return
	_studio_from=activity
	if activity==VILLAGE:
		_location=current.get_player_position()
		_resume=true
	_click()
	_transition(STYLE)


func _back() -> void:
	if _fade:
		return
	if activity==CINEMA:
		_movie_end()
	elif activity==STYLE:
		_transition(_studio_from)
	elif activity==VILLAGE:
		_transition(MENU)
	elif activity>=0:
		_transition(_source)


func _show(id: int) -> void:
	_cancel()
	if is_instance_valid(current):
		if activity==VILLAGE:
			_discoveries=current.discoveries.duplicate()
		$Stage.remove_child(current)
		current.queue_free()
	activity = id
	sparkle = 0
	Dress.colour=journal.colour
	match id:
		MENU:
			current=MAP.instantiate()
			current.look=journal.look
			current.reduced_motion=journal.reduced_motion
			current.reward=did_finish
			if did_finish>=0:
				sparkle=1.85
			did_finish=-1
		VILLAGE:
			current=load(VILLAGE_FILE).instantiate()
			current.look=journal.look
			current.reduced_motion=journal.reduced_motion
			current.progress=journal.marks.duplicate()
			current.spawn_index=_spawn
			current.enter_activity.connect(_enter)
			current.customize_requested.connect(_outfit)
			did_finish=-1
		STYLE:
			current=STUDIO.instantiate()
			current.look=journal.look
			current.colour=journal.colour
			current.reduced_motion=journal.reduced_motion
		CINEMA:
			current=STORY.instantiate()
			current.earned=did_finish
			current.look=journal.look
			current.finished.connect(_movie_end)
		_:
			_selected=id
			current=ACTIVITIES[id].instantiate()
			current_round=journal.marks[id]%Journal.LENGTHS[id]
			current.start_index=current_round
			current.reduced_motion=journal.reduced_motion
			if id==0:
				current.hosted=true
				current.activity_finished.connect(_finished)
			else:
				current.finished.connect(_finished)
				if id in [1,2]:
					current.shapes=id==2
				if id in [4,5]:
					current.phonics=id==5
					current.sound=journal.sound
					current.look=journal.look
			current.round_completed.connect(_completed)
			current.placed.connect(_click)
	$Stage.add_child(current)
	if id==VILLAGE and not _discoveries.is_empty():
		current.restore_friends(_discoveries)
	if id==VILLAGE and _resume:
		_resume=false
		current.restore_position(_location)
	if id==0:
		Dress.dress(current.cove.insects[0],journal.look)
	elif id in [1,2]:
		Dress.dress(current.companion,journal.look)
	elif id==3:
		Dress.dress(current.pond.friend,journal.look)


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
		var amount := dt*(14.0 if journal.reduced_motion else 5.4)
		if _fade>0:
			_fade = minf(1.0,_fade+amount)
			if _fade>=1.0:
				_show(_next)
				current.process_mode=Node.PROCESS_MODE_DISABLED
				_fade = -1.0
		else:
			_fade = minf(0.0,_fade+amount)
			if _fade==0.0:
				current.process_mode=Node.PROCESS_MODE_INHERIT
				_describe_scene()
	hud.queue_redraw()


func _describe_scene() -> void:
	# Give the browser a useful accessible canvas name and keep the current
	# location visible in the tab title. All state stays inside this page.
	if not OS.has_feature("web"):
		return
	var doc = JavaScriptBridge.get_interface("document")
	if not doc:
		return
	var location: String
	var cue: String
	match activity:
		MENU:
			location="Island map"
			cue="Choose 1 to 6 for an activity, Enter to explore, or C to dress up Pip."
		STYLE:
			location="Dress up Pip"
			cue="Choose 1 to 6 for a look, left or right for colour, Enter to save or Escape to cancel."
		VILLAGE:
			location="Village"
			cue="Arrows to fly. Choose 1 to 6 to approach a door. Enter to go inside. Escape returns to the map."
		CINEMA:
			location="Welcome" if did_finish<0 else "Lantern celebration"
			cue="Tap or press Space to skip."
		_:
			location=TITLES[activity]
			cue="Round %d of %d. Escape to go back." % [current_round+1,Journal.LENGTHS[activity]]
			if activity in [4,5]:
				cue+=" Choose a tile with a number key. Space for help or replay."
	doc.title = location+" | Lantern Cove"
	var canvas = doc.getElementById("canvas")
	if canvas:
		canvas.setAttribute("aria-label","%s. %d of 35 stars. Outfit %s. %s" % [location,journal.total(),Dress.TITLES[journal.look],cue])


func _cancel() -> void:
	_finger = NONE
	_target = -1
	if activity==MENU and is_instance_valid(current):
		current.selected = -1


func _at(p: Vector2) -> int:
	if activity==CINEMA:
		return 10
	if activity==STYLE:
		if p.distance_to(Vector2(94,73))<64:
			return 11
		if absf(p.y-Studio.SAVE.y)<46 and absf(p.x-Studio.SAVE.x)<152:
			return 15
		for i in 6:
			if p.distance_to(Studio.spot(i))<88:
				return 20+i
		for i in Dress.COLOURS.size():
			if p.distance_to(Studio.chip(i))<47:
				return 30+i
		if p.distance_to(Studio.PREVIEW)<165:
			return 16
		return -1
	if activity==VILLAGE:
		if p.distance_to(HINT)<79:
			return 12
		if p.distance_to(UNDO)<80:
			return 11
		return -1
	if activity>=0:
		if p.distance_to(HOME)<61:
			return 11
		if activity!=0 and p.distance_to(UNDO)<65:
			return 13
		if activity!=0 and p.distance_to(HINT)<65:
			return 14
		return -1
	if p.distance_to(SOUND)<61:
		return 7
	if absf(p.x-MOTION.x)<141:
		if absf(p.y-MOTION.y)<40:
			return 8
		if absf(p.y-ECO.y)<40:
			return 9
	if absf(p.y-587)<61:
		if absf(p.x-OUTFIT.x)<133:
			return 12
		if absf(p.x-CONTINUE.x)<201:
			return 10
	for i in ACTIVITIES.size():
		var v: Vector2 = p-Islands.CENTRES[i]
		if absf(v.x)<=97 and v.y>=-117 and v.y<=129:
			return i
	return -1


func _activate(id: int) -> void:
	if id>=0 and id<ACTIVITIES.size():
		_enter(id)
	elif id==10:
		_click()
		if activity==CINEMA:
			_movie_end()
		else:
			_explore()
	elif id==11:
		_click()
		_back()
	elif id==12:
		_outfit()
	elif id==13:
		current.undo()
	elif id==14:
		current.request_hint()
	elif activity==STYLE and id>=15:
		_click()
		if id==15:
			journal.look=current.look
			journal.colour=current.colour
			saved=journal.save()
			_back()
		else:
			if id>=30:
				current.colour=id-30
			elif id>=20:
				current.look=id-20
			current.refresh()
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
		var key: int=event.keycode
		if key==KEY_ESCAPE:
			_back()
		elif activity==MENU and key>=KEY_1 and key<=KEY_6:
			_enter(key-KEY_1)
		elif activity in [MENU,CINEMA] and key in [KEY_ENTER,KEY_SPACE]:
			_activate(10)
		elif activity==MENU and key==KEY_C:
			_outfit()
		elif activity==STYLE:
			if key>=KEY_1 and key<=KEY_6:
				_activate(20+key-KEY_1)
			elif key in [KEY_ENTER,KEY_SPACE]:
				_activate(15)
			elif key in [KEY_LEFT,KEY_RIGHT]:
				_activate(30+posmod(current.colour+(1 if key==KEY_RIGHT else -1),Dress.COLOURS.size()))
		elif activity==MENU and key==KEY_R:
			_after_movie=VILLAGE
			_spawn=-1
			_transition(CINEMA)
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
		if activity==MENU and target<6:
			current.selected = target
	elif not pressed and _finger==finger:
		var click := _target==target
		_cancel()
		if click:
			_activate(target)
