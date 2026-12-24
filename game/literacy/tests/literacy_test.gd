extends SceneTree
## Exercise both activities in the live scene tree without playing through timers.
const Stage = preload("res://literacy/literacy.gd")
const SCENE = preload("res://literacy/literacy.tscn")
const WORDS := ["sun","moon","fish","leaf","apple","nest","ball","cat","duck","egg",
	"goat","hat","igloo","jam","kite","octopus","pear","queen","rainbow","turtle",
	"umbrella","volcano","wagon","box","yoyo","zipper"]
const LETTERS := "smflanbcdeghijkopqrtuvwxyz"
const ALL := (1<<26)-1
var activity: Stage
var completed: Array[int] = []
var finished := 0
var placed := 0
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_validate()
	for sounds in [false,true]:
		_start(sounds,0,false)
		for i in WORDS.size():
			_round(i)
		_check(completed == range(26) and activity.collected == ALL, "26 ordered, distinct completions")
		_check(finished==1 and activity.phase=="end", "return after the last item")
		activity.undo()
		activity._process(3)
		_check(finished==1 and activity.phase=="end", "no double finish")
		activity.free()
		_start(sounds,4,true)
		_check(not activity.get_node("Bay/Habitat").is_processing(), "quiet scenery")
		_round(4)
		_check(activity.index==5 and completed==[4], "resume from checkpoint")
		activity.free()
		_start(sounds,25,true,ALL ^ (1<<25) ^ (1<<3) ^ (1<<17))
		_round(25)
		_check(activity.index==3, "wrap from Z to first unfinished")
		_round(3)
		_check(activity.index==17,"resume at Q after skipping earned rows")
		_round(17)
		_check(completed==[25,3,17] and finished==1 and activity.collected==ALL,"finish an out-of-order set")
		activity.free()
		_start(sounds,24,true,ALL)
		_round(24)
		_round(25)
		_check(completed==[24,25] and finished==1,"a full set replays linearly without wrapping")
		activity.free()
		_start(sounds,0,true,ALL ^ (1<<23))
		_round(0)
		_check(activity.index==23,"revisiting an earned letter goes to a gap")
		_round(23)
		_check(finished==1,"final X gap completes the set")
		activity.free()
	_start(true,0,false)
	activity._process(0.4)
	activity.process_mode=Node.PROCESS_MODE_DISABLED
	_check(not activity.voice.playing,"leaving the activity silences its prompt")
	activity.free()
	# Allow the audio mixer to release stopped WAV buffers before shutdown.
	await create_timer(1.5).timeout
	print("Literacy tests: %d checks, %d failures" % [checks,failures])
	quit(0 if failures==0 else 1)


func _validate() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(Stage.PACK))
	_check(Stage.valid(data), "authored content is valid")
	_check(not Stage.valid({}), "reject a missing pack")
	_check(not Stage.valid({"version":1,"rounds":[]}), "reject empty rounds")
	var broken := data.duplicate(true)
	broken.rounds.append(data.rounds[0])
	_check(not Stage.valid(broken),"duplicate ID")
	for pair in [["letter","M"],["id","hat"],["safari",["m","f"]],["grove",["s","s"]],["safari",["s","?"]],["grove",["s",7]]]:
		broken = data.duplicate(true)
		broken.rounds[0][pair[0]] = pair[1]
		_check(not Stage.valid(broken), "reject invalid "+pair[0])
	for i in WORDS.size():
		var record: Dictionary = data.rounds[i]
		_check(record.id==WORDS[i] and record.letter.to_lower()==LETTERS[i],"stable letter order")
		_check(ResourceLoader.exists("res://audio/%s.wav"%record.id),"spoken word present")
	for item in [[17,"focus","initial"],[23,"focus","initial"],[23,"letter","B"],[24,"display","yoyo"]]:
		broken = data.duplicate(true)
		broken.rounds[item[0]][item[1]] = item[2]
		_check(not Stage.valid(broken),"reject missing or misleading exception")
	for c in Stage.Type.LETTERS:
		var shape := Stage.Type.new()._draw(c)
		_check(shape.get_aabb().size.z>0 and shape.get_aabb().size.y>60,"solid glyph "+c)


func _start(sounds: bool, index: int, quiet: bool, collected := 0) -> void:
	activity = SCENE.instantiate()
	activity.phonics = sounds
	activity.start_index = index
	activity.collected = collected
	activity.reduced_motion = quiet
	activity.sound = not quiet
	activity.look = 2
	completed.clear()
	placed = 0
	finished = 0
	activity.placed.connect(func(): placed+=1)
	activity.round_completed.connect(func(i: int): completed.append(i))
	activity.finished.connect(func(): finished+=1)
	root.add_child(activity)
	activity.set_process(false)


func _round(i: int) -> void:
	_check(activity.index==i and activity.phase=="play","expected round "+str(i))
	var word: String = WORDS[i]
	_check(activity.row.id==word and activity.row.letter==LETTERS[i].to_upper(),"picture and target letter")
	var answer := activity.choices.find(LETTERS[i])
	_check(answer>=0 and answer==activity.answer(),"correct key for "+word)
	for j in activity.tokens.size():
		var pos := activity.choice_position(j)
		var visual := activity.camera.unproject_position(activity.tokens[j].global_position)
		_check(pos.distance_to(visual)<2 and activity._at(pos)==j,"mesh aligned with target")
	var correct := activity.choice_position(answer)
	var wrong := activity.choice_position((answer+1)%activity.tokens.size())
	var before := placed
	activity._process(0.5)
	if activity.phonics:
		_check(activity.target.find_children("*","MeshInstance3D",true,false).size()>=5,"real 3D picture "+word)
		var glyph: MeshInstance3D = activity.caption.get_node("Focus")
		_check(glyph.mesh==Stage.Type.meshes[LETTERS[i]],"caption highlights the correct glyph")
		if word=="box":
			_check(glyph.position.x>0, "final x is highlighted")
		if word=="queen":
			_check(activity.caption.get_node("Underline").scale.x>26,"qu is underlined together")
		if word in ["queen","box"]:
			_check(activity.pair.get_node("Reveal").visible==(not activity.sound),"special phonics cue starts empty when listening")
	if activity.phonics and activity.sound:
		_check(activity.voice.stream and activity.voice.stream.resource_path=="res://audio/%s.wav"%word, "matching clip "+word)
		_check(activity.voice.playing and activity.speaker.visible, "auto voice")
		_check(not activity.caption.visible,"no answer revealed during first listen")
		activity.voice.stop()
		_tap(Stage.REPLAY)
		_check(activity.voice.playing,"speaker replay")
		activity.voice.stop()
		_tap(Stage.PICTURE)
		_check(activity.voice.playing, "picture replay")
	if activity.phonics and not activity.sound:
		_check(activity.caption.visible and not activity.speaker.visible,"visible muted alternative")
		_check(not activity.voice.playing and activity.voice.stream==null,"no voice when muted")
	_touch(correct,true)
	_touch(correct,false,2)
	_check(activity.finger==1,"ignore spare finger")
	_touch(correct,false,1,true)
	_check(activity.held==Stage.NONE,"cancelled gesture")
	_touch(correct,true)
	_touch(Vector2(1200,250),false)
	_check(activity.phase=="play" and activity.attempts==0,"release off board")
	_touch(correct,true)
	activity._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_touch(correct,false)
	_check(activity.held==Stage.NONE and not activity.voice.playing,"focus loss")
	_tap(wrong)
	activity._process(0.1)
	_check(activity.attempts==1 and activity.phase=="play" and placed==before,"retry after first miss")
	if activity.phonics:
		_check(activity.caption.visible,"word visible after miss")
		if word in ["queen","box"]:
			_check(activity.pair.get_node("Reveal").visible,"reveal the letter pair on a retry")
	_tap(wrong)
	activity._process(0.1)
	_check(activity.hint_rings[answer].visible and activity.helpful>0,"scaffold on second miss")
	activity.undo()
	_check(activity.attempts==0 and activity.helpful==0,"clear help")
	_tap(Stage.GUIDE)
	activity._process(0.1)
	_check(activity.hint_rings[answer].visible,"firefly hint")
	activity._process(3.5)
	_check(not activity.hint_rings[answer].visible,"hint expires")
	_tap(correct)
	activity.undo()
	_check(activity.phase=="play" and i not in completed,"undo before arrival")
	if i%3==0:
		_touch(correct,true)
		var point := Stage.PICTURE if activity.phonics else Stage.SLOT
		var drag := InputEventScreenDrag.new()
		drag.position = point
		drag.index = 1
		activity._input(drag)
		activity._process(0.1)
		_check(activity.cursor==point,"drag moves tile")
		_touch(point,false)
	elif i%3==1:
		_tap(correct)
	else:
		var event := InputEventKey.new()
		event.keycode = KEY_1+answer
		event.pressed = true
		activity._input(event)
	_check(placed==before+2 and activity.phase=="cheer","accept gesture")
	_tap(correct)
	_check(placed==before+2 and not activity.voice.playing,"lock answer and silence prompt")
	activity._process(0.48)
	_check(completed.count(i)==1,"credit once on arrival")
	activity.undo()
	_check(activity.phase=="cheer","protect completion")
	activity._process(1.6)


func _touch(point: Vector2, pressed: bool, id := 1, cancelled := false) -> void:
	var e := InputEventScreenTouch.new()
	e.position=point
	e.index=id
	e.pressed=pressed
	e.canceled=cancelled
	activity._input(e)


func _tap(point: Vector2) -> void:
	for pressed in [true,false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = point
		e.pressed = pressed
		activity._input(e)


func _check(ok: bool, detail: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(detail)
