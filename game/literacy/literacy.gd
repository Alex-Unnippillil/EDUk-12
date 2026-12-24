extends Node3D
## Letter Grove pairs upper and lower case. Sound Safari connects phonemes
## and letter groups with the same lowercase tiles. Both are playable with sound off.
signal placed
signal round_completed(index: int)
signal finished

const Art = preload("res://literacy/field_kit.gd")
const Type = preload("res://literacy/letter_tiles.gd")
const Toys = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const Wardrobe = preload("res://app/wardrobe.gd")
const FRIEND = preload("res://models/firefly.glb")
const PACK := "res://content/literacy.json"
const GUIDE := Vector2(195,382)
const REPLAY := Vector2(886,301)
const NONE := -99
const HELP := -2
const SPEAK := -3
const SLOT := Vector2(753,309)
const PICTURE := Vector2(640,281)

var phonics := false
var start_index := 0
var collected := 0
var _linear_replay := false
var reduced_motion := false
var sound := true
var look := 0
var rows: Array
var row: Dictionary
var choices: Array
var index := 0
var phase := "play"
var idle := 0.0
var helpful := 0.0
var elapsed := 0.0
var celebrate := 0.0
var attempts := 0
var missed := -1
var recoil := 0.0
var held := NONE
var finger := NONE
var down := Vector2.ZERO
var cursor := Vector2.ZERO
var flight := Vector2.ZERO
var wait_voice := 0.0
var actor := Actor.new()
var guide: Node3D
var stage: Node3D
var target: Node3D
var caption: Node3D
var pair: Node3D
var speaker: Node3D
var tokens: Array[Node3D] = []
var sparks: Array[Node3D] = []
var hint_rings: Array[Node3D] = []
@onready var camera: Camera3D = $Bay/Camera
@onready var voice: AudioStreamPlayer = $Voice


static func valid(data: Variant) -> bool:
	if not data is Dictionary or data.get("version") != 1:
		return false
	if not data.get("rounds") is Array or data.rounds.size()!=Art.WORDS.size():
		return false
	var ids := {}
	for item in data.rounds:
		if not item is Dictionary or item.get("id") not in Art.WORDS or ids.has(item.id):
			return false
		ids[item.id] = true
		var focus: String = {"box":"final","queen":"qu"}.get(item.id,"initial")
		if item.get("focus","initial") != focus:
			return false
		if item.get("display",item.id) != ("yo-yo" if item.id=="yoyo" else item.id):
			return false
		var target_letter: String = item.id[-1] if focus=="final" else item.id[0]
		if item.get("letter") != target_letter.to_upper():
			return false
		for key in ["grove","safari"]:
			var options: Variant = item.get(key)
			if not options is Array or options.size() not in [2,3] or target_letter not in options:
				return false
			for option in options:
				if not option is String or option.length()!=1 or option not in Type.LOWER or options.count(option)!=1:
					return false
	return true


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PACK))
	if not valid(data):
		push_error("Invalid literacy activity pack")
		set_process(false)
		set_process_input(false)
		return
	rows = data.rounds
	var full_set := (1<<rows.size())-1
	collected &= full_set
	_linear_replay = collected==full_set
	index = clampi(start_index,0,rows.size()-1)
	$Bay/Habitat.reduced_motion = reduced_motion
	guide = FRIEND.instantiate()
	add_child(guide)
	Wardrobe.dress(guide,look)
	actor.setup(guide)
	_open()


func _open() -> void:
	if is_instance_valid(stage):
		stage.free()
	stage = Node3D.new()
	add_child(stage)
	tokens.clear()
	hint_rings.clear()
	sparks.clear()
	row = rows[index]
	choices = row.safari if phonics else row.grove
	phase = "play"
	attempts = 0
	idle = 0
	helpful = 0
	celebrate = 0
	recoil = 0
	missed = -1
	_cancel()
	voice.stop()
	voice.stream = null
	wait_voice = 0
	if phonics:
		var board := Toys.panel(stage,camera,PICTURE,15.5)
		target = Art.safari(board,row.id)
		var focus: String = row.get("focus","initial")
		caption = Art.caption(board,row.get("display",row.id),focus)
		pair = null
		if focus!="initial":
			var cue := Toys.panel(stage,camera,Vector2(362,257),14.5)
			pair = Art.sound_pair(cue,focus)
		var clip := "res://audio/%s.wav" % row.id
		if sound and ResourceLoader.exists(clip):
			voice.stream = load(clip)
			wait_voice = 0.35
		speaker = Toys.panel(stage,camera,REPLAY,14.6)
		Art.speaker(speaker)
		speaker.visible = voice.stream != null
	else:
		var branch := Toys.panel(stage,camera,Vector2(640,309),15.5)
		target = Art.grove(branch,row.letter)
	for i in choices.size():
		var token := Toys.panel(stage,camera,choice_position(i),13.7)
		var glow := Toys.piece(token,"circle",Vector3(0,-1,-30),94,"#fff495")
		hint_rings.append(glow)
		Art.disc(token,82,Art.CREAM,Art.MINT if phonics else Art.GOLD)
		Type.medallion(token,choices[i],21,62,Art.INK)
		tokens.append(token)
	for i in 9:
		var spark := Toys.panel(stage,camera,_destination(),12.0)
		Toys.piece(spark,"star",Vector3.ZERO,12 if i%2 else 8,Art.GOLD if i%2 else Art.CREAM)
		sparks.append(spark)
	_pose()


func choice_position(i: int) -> Vector2:
	return Vector2(640+(i-(choices.size()-1)*0.5)*215,571)


func answer() -> int:
	return choices.find(row.letter.to_lower())


func _destination() -> Vector2:
	return Vector2(873,315) if phonics else SLOT


func _replay() -> void:
	if phase=="play" and phonics and sound and voice.stream != null:
		wait_voice = 0
		voice.stop()
		voice.play()


func request_hint() -> void:
	if phase=="play":
		helpful = 3.2
		idle = 0
		_replay()


func undo() -> void:
	# During the short flight the move is still reversible. Protect earned stars.
	if phase=="end" or (phase=="cheer" and celebrate>=_arrival()):
		return
	phase = "play"
	celebrate = 0
	helpful = 0
	idle = 0
	recoil = 0
	attempts = 0
	_cancel()
	_replay()
	_pose()


func _cancel() -> void:
	finger = NONE
	held = NONE


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_DISABLED:
		_cancel()
		if is_node_ready():
			voice.stop()


func _at(p: Vector2) -> int:
	for i in tokens.size():
		if p.distance_to(choice_position(i)) <= 96:
			return i
	if p.distance_to(GUIDE) <= 93:
		return HELP
	if phonics and (p.distance_to(PICTURE) <= 135 or (speaker.visible and p.distance_to(REPLAY) <= 76)):
		return SPEAK
	if not phonics and p.distance_to(SLOT)<=104:
		return HELP
	return NONE


func _input(event: InputEvent) -> void:
	if phase != "play":
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if finger==event.index:
				_cancel()
		else:
			_pointer(event.index,event.position,event.pressed)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(-1,event.position,event.pressed)
	elif (event is InputEventMouseMotion and finger==-1) or (event is InputEventScreenDrag and finger==event.index):
		cursor = event.position
	elif event is InputEventKey and event.pressed and not event.echo:
		if event.keycode >= KEY_1 and event.keycode < KEY_1+choices.size():
			_choose(event.keycode-KEY_1)
		elif event.keycode == KEY_SPACE:
			if phonics and voice.stream:
				_replay()
			else:
				request_hint()


func _pointer(id: int, p: Vector2, pressed: bool) -> void:
	if pressed:
		if finger==NONE:
			held = _at(p)
			if held!=NONE:
				finger = id
				cursor = p
				down = p
	elif id==finger:
		var action := held
		_cancel()
		var same := _at(p)==action
		if action==HELP and same:
			request_hint()
		elif action==SPEAK and same:
			if voice.stream:
				_replay()
			else:
				request_hint()
		elif action>=0:
			var destination := PICTURE if phonics else SLOT
			var dropped := p.distance_to(destination)<138
			if same or dropped:
				_choose(action,p if dropped else choice_position(action))


func _choose(i: int, source := Vector2.ZERO) -> void:
	_cancel()
	idle = 0
	if i!=answer():
		attempts += 1
		missed = i
		recoil = 0.44
		if attempts>=2:
			request_hint()
		elif phonics and not voice.playing:
			_replay()
		return
	phase = "cheer"
	flight = source if source!=Vector2.ZERO else choice_position(i)
	voice.stop()
	wait_voice = 0
	placed.emit()
	_pose()


func _arrival() -> float:
	return 0.10 if reduced_motion else 0.43


func _next_index() -> int:
	# The picker may start on any letter, even one already earned. Only wrap
	# unfinished sets. A complete set permits a linear replay up to Z.
	if _linear_replay:
		return index+1 if index+1<rows.size() else -1
	for step in range(1,rows.size()):
		var next := (index+step) % rows.size()
		if (collected & (1<<next))==0:
			return next
	return -1


func _process(dt: float) -> void:
	if phase=="end":
		return
	elapsed += dt
	idle += dt
	helpful = maxf(0.0,helpful-dt)
	recoil = maxf(0.0,recoil-dt)
	if wait_voice>0:
		wait_voice = maxf(0.0,wait_voice-dt)
		if wait_voice==0:
			_replay()
	if phase=="cheer":
		var previous := celebrate
		celebrate += dt
		if previous < _arrival() and celebrate >= _arrival():
			collected |= 1<<index
			round_completed.emit(index)
		if celebrate>=(0.9 if reduced_motion else 1.85):
			var next := _next_index()
			if next<0:
				phase = "end"
				finished.emit()
			else:
				index = next
				_open()
			return
	_pose()


func _pose() -> void:
	var success := phase=="cheer"
	var hint := helpful>0 or idle>8.0
	var pulse := 0.0 if reduced_motion else sin(elapsed*4.6)
	var travel := clampf(celebrate/_arrival(),0,1)
	var cheer := 0.0 if reduced_motion else sin(PI*clampf((celebrate-_arrival())/1.24,0,1))
	if phonics:
		speaker.visible = not success and voice.stream!=null
		caption.visible = success or attempts>0 or hint or voice.stream==null
		if pair:
			pair.get_node("Reveal").visible = caption.visible
			pair.get_node("Prompt").visible = not caption.visible
		target.scale = Vector3.ONE*(1.0+0.012*pulse+0.05*cheer)
		if not reduced_motion:
			Art.Props.pose(target,row.id,elapsed,cheer)
			caption.get_node("Focus").position.y = 12.0+3.0*cheer
		if speaker.visible:
			for i in 3:
				var wave: Node3D = speaker.get_node("Wave"+str(i))
				var height := 1.0 if reduced_motion or not voice.playing else 1.15+0.35*sin(elapsed*13-i)
				wave.scale.y = height*(9+5*i)
	else:
		target.visible = not success or travel<0.7
	for i in tokens.size():
		var home := choice_position(i)
		var point := home
		var size := 1.0
		var rise := 0.0
		var accent := hint and i==answer() and not success
		hint_rings[i].visible = accent
		tokens[i].visible = not success or i==answer()
		if success and i==answer():
			point = _destination() if reduced_motion else flight.lerp(_destination(),smoothstep(0,1,travel))
			rise = 0.0 if reduced_motion else sin(PI*travel)
			point.y -= 33*rise
			size += 0.18*rise + 0.09*cheer + 0.17*travel
		elif held==i:
			if cursor.distance_to(down)>12:
				point = cursor - Vector2(0,38)
			size = 1.05
		elif accent:
			size = 1.05
			point.y -= 11+4*pulse
		elif recoil>0 and missed==i:
			size = 0.89
			if not reduced_motion:
				point.x += 12*sin(36*recoil)
		var depth := 13.7-1.1*rise
		tokens[i].position = camera.project_position(point,depth)
		tokens[i].rotation.y = 0.32*rise
		tokens[i].rotation.z = 0.13*rise*signf(point.x-home.x)
		tokens[i].scale = Vector3.ONE * (2*depth*tan(deg_to_rad(camera.fov/2))/720) * size
	for i in sparks.size():
		var spark := sparks[i]
		spark.visible = cheer>0
		if spark.visible:
			var heading := TAU*i/sparks.size() + 0.8*celebrate
			var at := _destination()+Vector2.from_angle(heading)*(103+37*cheer)
			spark.position = camera.project_position(at,12)
			spark.scale = Vector3.ONE*(2*12*tan(deg_to_rad(camera.fov/2))/720)*cheer
	guide.position = camera.project_position(GUIDE+Vector2(0,5*pulse-15*cheer),13.0)
	guide.rotation.y = 0.42
	guide.scale = Vector3.ONE*1.04
	actor.aim = Vector2(0.9,-0.35 if hint else 0.1)
	actor.pose(elapsed,1.0 if success else 0.15,reduced_motion)
