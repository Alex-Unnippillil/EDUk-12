extends Node
## The game shell owns navigation, the journal and the active 3D scene.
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
const BOOK := -5
const QUEST := -6
const PLAY := -7
const ALPHABET := -8
const ROOM := -9
const ALBUM := -10
const PARADE := -11
const Guide = preload("res://festival/festival.gd")
const AZ := Vector2(823,65)
const FRIENDS := Vector2(640,74)
const CARD = preload("res://app/visit.tscn")
const Visit = preload("res://app/visit.gd")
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
var _room_id := 0
var _album_from := MENU
var _parade_from := ALBUM
var _room_points := {}
var _found := [0,0,0,0,0,0]
var _spawn := -1
var _resume := false
var _location := Vector3.ZERO
var _discoveries := []
var _pal := 0
var _reward := false
var _from_book := false
var _literacy := 4
var _chosen := -1
var _order := ""
var _next_redraw := 0.0
@onready var hud: Node2D = $Overlay/Interface


func _ready() -> void:
	$Pop.stream = POP
	$Twinkle.stream = CHIME
	journal.restore()
	var pack = JSON.parse_string(FileAccess.get_file_as_string("res://content/literacy.json"))
	for row in pack.rounds:
		_order+=row.letter
	get_viewport().size_changed.connect(_quality)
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
	# Keep UI and text at display resolution. Bound the pixel cost of the
	# world on high-density phones, including the landscape web build.
	var viewport := get_viewport()
	var scale_3d := 0.78 if journal.eco else 1.0
	if OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or DisplayServer.is_touchscreen_available():
		var height := maxf(1.0,viewport.get_window().size.y)
		scale_3d = minf(scale_3d, (720.0 if journal.eco else 1080.0)/height)
	viewport.scaling_3d_scale = maxf(0.25,scale_3d)
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED if journal.eco else Viewport.MSAA_2X


func _click() -> void:
	if journal.sound:
		$Pop.play()


func _completed(round_id: int) -> void:
	if journal.complete(activity,round_id):
		saved = journal.save()
	current_round = mini(round_id+1, Journal.LENGTHS[activity]-1)
	if activity>=4 and journal.marks[activity]<Journal.LENGTHS[activity]:
		current_round=(round_id+1)%Journal.LENGTHS[activity]
		while journal.earned(activity,current_round):
			current_round=(current_round+1)%Journal.LENGTHS[activity]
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


func _open_room(id:int) -> void:
	if _fade or id<0 or id>=Guide.ROOMS.size():
		return
	_room_id=id
	_spawn=id
	_resume=false
	_click()
	_transition(ROOM)


func _rooms() -> void:
	if _fade:
		return
	_album_from=activity
	if activity==VILLAGE:
		_location=current.get_player_position()
		_resume=true
	_click()
	_transition(ALBUM)


func _parade() -> void:
	if journal.lamps()!=6 or _fade:
		return
	_parade_from=activity
	_click()
	_transition(PARADE)


func _checkpoint(step:int) -> void:
	if journal.advance(_room_id,step):
		saved=journal.save()
		if step>1 and journal.sound:
			$Twinkle.play()


func _exit_room() -> void:
	_spawn=_room_id
	_resume=false
	_transition(VILLAGE)


func _outfit() -> void:
	if _fade:
		return
	_studio_from=activity
	if activity==VILLAGE:
		_location=current.get_player_position()
		_resume=true
	_click()
	_transition(STYLE)


func _meet(id: int) -> void:
	if _fade:
		return
	_from_book=activity==BOOK
	if not _from_book:
		_location=current.get_player_position()
		_resume=true
	_pal=id
	_reward=false
	_click()
	_transition(QUEST)


func _play() -> void:
	if journal.quests[_pal]==Journal.AVAILABLE:
		journal.quests[_pal]=Journal.ACTIVE
		saved=journal.save()
	_reward=false
	_click()
	_transition(PLAY)


func _thank() -> void:
	if journal.quests[_pal]!=Journal.DONE:
		journal.quests[_pal]=Journal.DONE
		saved=journal.save()
	_reward=true
	if journal.sound:
		$Twinkle.play()
	_transition(QUEST)


func _choose_letter(i: int) -> void:
	_chosen=_order.find(Visit.ABC[i])
	_click()
	_transition(_literacy)


func _back() -> void:
	if _fade:
		return
	if activity==ROOM:
		current.back()
	elif activity==ALBUM:
		_transition(_album_from)
	elif activity==PARADE:
		_transition(_parade_from)
	elif activity==CINEMA:
		_movie_end()
	elif activity==STYLE:
		_transition(_studio_from)
	elif activity==VILLAGE:
		_transition(MENU)
	elif activity in [BOOK,QUEST,PLAY]:
		_transition(VILLAGE)
	elif activity==ALPHABET:
		_chosen=current_round
		_transition(_literacy)
	elif activity>=0:
		_transition(_source)


func _show(id: int) -> void:
	_cancel()
	if is_instance_valid(current):
		if activity==VILLAGE:
			_discoveries=current.discoveries.duplicate()
		elif activity==ROOM:
			_room_points[current.room]=current.point
			_found[current.room]=current.seen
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
			current.quest_marks=journal.quests.duplicate()
			current.meet_friend.connect(_meet)
			current.spawn_index=_spawn
			current.enter_activity.connect(_open_room)
			current.chapters=journal.chapters.duplicate()
			current.customize_requested.connect(_outfit)
			did_finish=-1
		ROOM:
			current=load("res://festival/room.tscn").instantiate()
			current.room=_room_id
			current.look=journal.look
			current.sound=journal.sound
			current.reduced_motion=journal.reduced_motion
			current.lesson_name=TITLES[_room_id]
			current.point=_room_points.get(_room_id,current.point)
			current.seen=_found[_room_id]
			current.chapter=journal.chapters[_room_id]
			current.lamps=journal.lamps()
			current.placed.connect(_click)
			current.checkpoint.connect(_checkpoint)
			current.lesson.connect(_enter)
			current.exit_requested.connect(_exit_room)
			current.open_book.connect(_rooms)
			current.parade.connect(_parade)
			current.changed.connect(_describe_scene)
			did_finish=-1
		ALBUM,PARADE:
			current=load("res://festival/parade.tscn").instantiate()
			current.chapters=journal.chapters.duplicate()
			current.look=journal.look
			current.sound=journal.sound
			current.reduced_motion=journal.reduced_motion
			current.celebrating=id==PARADE
		BOOK,QUEST,ALPHABET:
			current=CARD.instantiate()
			current.mode=Visit.TRAY if id==ALPHABET else (Visit.BOOK if id==BOOK else Visit.VISIT)
			current.kind=_pal
			current.earned=journal.letters[_literacy-4]
			current.order=_order
			current.marks=journal.quests.duplicate()
			current.reward=_reward and id==QUEST
			current.sound=journal.sound
			current.reduced_motion=journal.reduced_motion
			if current.reward:
				sparkle=2.4
		PLAY:
			current=load("res://play/play.tscn").instantiate()
			current.kind=_pal
			current.replay=journal.quests[_pal]==Journal.DONE
			current.look=journal.look
			current.reduced_motion=journal.reduced_motion
			current.placed.connect(_click)
			current.finished.connect(_thank)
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
			current_round=_chosen if _chosen>=0 else journal.first_open(id)
			_chosen=-1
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
					current.collected=journal.letters[id-4]
					current.sound=journal.sound
					current.look=journal.look
			current.round_completed.connect(_completed)
			current.placed.connect(_click)
	$Stage.add_child(current)
	if id==VILLAGE and not _discoveries.is_empty():
		current.restore_friends(_discoveries)
	if id==VILLAGE and _resume:
		_resume=false
		if _from_book:
			current.visit_friend(_pal)
			_from_book=false
		else:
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
	var changing := _fade!=0
	if changing:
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
	# Static HUDs are cached. Only transitions and short rewards need
	# continuous updates. Decorative pulses are sampled at a lower rate.
	_next_redraw-=dt
	if changing or sparkle>0 or _next_redraw<=0:
		hud.queue_redraw()
		_next_redraw=0.05 if activity==MENU and not journal.reduced_motion else 0.25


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
			cue="Choose 1 to 6 for an activity, Enter to explore, B for rooms or C to dress up Pip."
		STYLE:
			location="Dress up Pip"
			cue="Choose 1 to 6 for a look, left or right for colour, Enter to save or Escape to cancel."
		VILLAGE:
			location="Village"
			cue="Arrows to fly. Choose 1 to 6 for doors, 7 to 9 for friends, or F for the friends book. Enter to go inside. B for rooms. Escape returns to the map."
		ALBUM:
			location="Village rooms"
			cue="Choose 1 to 6 for a room. %d of 6 lanterns lit. Escape to go back." % journal.lamps()
			if journal.lamps()==6:
				cue+=" Enter for the parade."
		PARADE:
			location="Lantern parade"
			cue="Six lanterns, six friends! Here comes the lantern parade! Enter to return."
		ROOM:
			match current.mode:
				current.ROAM:
					location=Guide.ROOMS[_room_id]
					cue="Arrows to fly, 1 to 3 to explore, Enter to meet "+Guide.CAST[_room_id]+", L for "+TITLES[_room_id]+", F for rooms or Escape for the village."
				current.GAME:
					location=Guide.GAMES[_room_id]
					cue="Stage %d of 3. " % (current.stage+1)+Guide.TASK[_room_id]+" Number keys to pick, Space for a hint, R to repeat or Escape to go back."
				_:
					var win:bool=current.mode==current.WIN
					location=Guide.CAST[_room_id]+(" lights a lantern" if win else " needs help")
					cue=" ".join(Guide.ENDINGS[_room_id] if win else Guide.STORY[_room_id])+" Enter to continue. Space to listen."
		BOOK:
			location="Village friends"
			cue="Choose 1 for Poppy, 2 for Maple, or 3 for Sunny."
		QUEST:
			location=Visit.NAMES[_pal]+(" says thanks" if _reward else " needs help")
			cue=" ".join(Visit.THANKS[_pal] if _reward else Visit.REQUESTS[_pal])+" Enter to continue. Space to listen."
		PLAY:
			location=Visit.GAMES[_pal]
			cue=" ".join(Visit.REQUESTS[_pal])+" Space for a hint. Escape to return."
		ALPHABET:
			location="Choose a letter"
			cue="Tap or type a letter. Escape returns to your round."
		CINEMA:
			location="Welcome" if did_finish<0 else "Lantern celebration"
			cue="Tap or press Space to skip."
		_:
			location=TITLES[activity]
			cue="Round %d of %d. Escape to go back." % [current_round+1,Journal.LENGTHS[activity]]
			if activity in [4,5]:
				cue+=" Choose a tile with a number key. Space for help or replay. Tab to pick a letter."
	doc.title = location+" | Lantern Cove"
	var canvas = doc.getElementById("canvas")
	if canvas:
		canvas.setAttribute("aria-label","%s. %d of %d stars. Outfit %s. %s" % [location,journal.total(),Journal.CAP,Dress.TITLES[journal.look],cue])


func _cancel() -> void:
	_finger = NONE
	_target = -1
	if activity==MENU and is_instance_valid(current):
		current.selected = -1


func _at(p: Vector2) -> int:
	if activity==ROOM:
		return -1
	if activity==PARADE:
		return 11 if absf(p.x-640)<191 and p.y>592 else -1
	if activity==ALBUM:
		if p.distance_to(Guide.DOOR)<95:
			return 11
		if journal.lamps()==6 and absf(p.x-640)<220 and p.y>602:
			return 46
		for i in 6:
			var gap:=p-Guide.portrait(i)
			if absf(gap.x)<172 and gap.y>=-105 and gap.y<133:
				return 90+i
		return -1
	if activity==MENU and absf(p.x-Guide.MENU_LAMPS.x)<170 and p.y>650:
		return 45
	if activity==VILLAGE and absf(p.x-Guide.LANTERN.x)<127 and absf(p.y-Guide.LANTERN.y)<52:
		return 45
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
	if activity in [BOOK,QUEST,ALPHABET]:
		if p.distance_to(UNDO)<75 and (activity!=ALPHABET or p.y<147):
			return 11
		if activity==BOOK:
			for i in 3:
				var delta := p-Visit.slot(i)
				if absf(delta.x)<172 and delta.y>=-235 and delta.y<=334:
					return 50+i
		elif activity==QUEST:
			if p.distance_to(Visit.PORTRAIT)<210 or p.distance_to(Visit.VOICE)<64:
				return 43
			if absf(p.x-Visit.START.x)<157 and absf(p.y-Visit.START.y)<58:
				return 42
			if _reward and p.distance_to(Vector2(907,651))<97 and absf(p.y-651)<43:
				return 44
		else:
			for i in 26:
				if absf(p.x-Visit.key(i).x)<64 and absf(p.y-Visit.key(i).y)<72:
					return 60+i
		return -1
	if activity==VILLAGE:
		if absf(p.x-FRIENDS.x)<152 and absf(p.y-FRIENDS.y)<54:
			return 40
		if p.distance_to(HINT)<79:
			return 12
		if p.distance_to(UNDO)<80:
			return 11
		return -1
	if activity>=0 or activity==PLAY:
		if activity>=4 and absf(p.x-AZ.x)<123 and absf(p.y-AZ.y)<56:
			return 41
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
	hud.queue_redraw()
	if id==45:
		_rooms()
	elif id==46:
		_parade()
	elif id>=90:
		_open_room(id-90)
	elif id==40:
		_location=current.get_player_position()
		_resume=true
		_click()
		_transition(BOOK)
	elif id==41:
		_literacy=activity
		_click()
		_transition(ALPHABET)
	elif id==42:
		if _reward:
			_back()
		else:
			_play()
	elif id==43:
		current.speak()
	elif id==44:
		_play()
	elif id>=60:
		_choose_letter(id-60)
	elif id>=50:
		_meet(id-50)
	elif id>=0 and id<ACTIVITIES.size():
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
		elif activity in [MENU,VILLAGE] and key==KEY_B:
			_rooms()
		elif activity==ALBUM:
			if key>=KEY_1 and key<=KEY_6:
				_open_room(key-KEY_1)
			elif key==KEY_ENTER:
				_parade()
		elif activity==PARADE and key in [KEY_ENTER,KEY_SPACE]:
			_back()
		elif activity==VILLAGE and key==KEY_F:
			_activate(40)
		elif activity==BOOK and key>=KEY_1 and key<=KEY_3:
			_activate(50+key-KEY_1)
		elif activity==QUEST and key in [KEY_ENTER,KEY_SPACE]:
			_activate(42 if key==KEY_ENTER else 43)
		elif activity>=4 and key==KEY_TAB:
			_activate(41)
		elif activity==ALPHABET and key>=KEY_A and key<=KEY_Z:
			_choose_letter(key-KEY_A)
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
