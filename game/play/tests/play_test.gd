extends SceneTree
## Exercise each friend twice. All pointer events enter through the viewport.
const PLAY = preload("res://play/play.tscn")
const Pond = preload("res://play/pond.gd")
var checks := 0
var errors := 0
var wins := 0
var moves := 0
var scene: Node


func _initialize() -> void:
	_run.call_deferred()


func _check(good: bool, what: String) -> void:
	checks += 1
	if not good:
		errors += 1
		push_error(what)


func _run() -> void:
	for replay in [false,true]:
		_all_routes(replay)
		for k in 3:
			wins = 0
			moves = 0
			scene = PLAY.instantiate()
			scene.kind = k
			scene.replay = replay
			scene.look = k+2
			scene.reduced_motion = replay
			scene.finished.connect(func(): wins+=1)
			scene.placed.connect(func(): moves+=1)
			root.add_child(scene)
			await process_frame
			_check(scene.friend.kind==k,"correct friend")
			_check(scene.items.size()==(6 if k==0 else 3),"toys created")
			scene.undo()
			_key(KEY_SPACE)
			_check(scene.signal_time>0 and scene.clue==scene.answer(),"hint has a next action")
			var start: Vector2 = scene.choice_position(scene.answer())
			_touch(start,0,true)
			_touch(start,1,true)
			_touch(start,1,false)
			_touch(start,0,false,true)
			_check(not scene.busy() and moves==0,"second finger and cancellation")
			_touch(start,0,true)
			scene._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
			_touch(start,0,false)
			_check(not scene.busy() and moves==0,"cancel interrupted move")
			match k:
				0: _carrots()
				1: _honey()
				2: _ducks()
			_check(scene.solved and moves>0,"solved quest %d"%k)
			scene._process(2.0)
			scene._process(4.0)
			_key(KEY_ENTER)
			_check(wins==1,"emit exactly one finish signal")
			scene.free()
	print("Friend quests: %d checks, %d failures"%[checks,errors])
	quit(1 if errors else 0)


func _carrots() -> void:
	_tap(scene.submit_position())
	_check(not scene.solved and moves==0,"empty basket stays available")
	_touch(scene.choice_position(0),0,true)
	_touch(scene.submit_position(),0,false)
	_check(scene.taken==[0] and scene.busy(),"drag a carrot")
	_tap(scene.choice_position(1))
	_check(scene.taken==[0],"no duplicate pickup during flight")
	scene._process(0.5)
	scene.undo()
	scene._process(0.5)
	_check(scene.taken.is_empty(),"undo harvest")
	_key(KEY_1)
	scene._process(0.5)
	for i in range(1,5):
		_pick(i)
	_tap(scene.submit_position())
	_check(not scene.solved and scene.taken.size()==5,"extra carrots can return")
	_pick(scene.answer())
	_check(scene.taken.size()==4,"tap an empty patch to put one back")
	_tap(scene.submit_position())


func _honey() -> void:
	_pick(scene.jars.find(2))
	_check(scene.taken.is_empty() and scene.feedback_time>0,"a larger jar waits")
	_key(KEY_1+scene.answer())
	scene._process(0.5)
	_check(scene.taken.size()==1,"smallest jar by keyboard")
	scene.undo()
	scene._process(0.5)
	_check(scene.taken.is_empty(),"undo shelf")
	for step in 3:
		var i: int = scene.answer()
		_check(scene.jars[i]==step,"place jars by size")
		_pick(i)


func _ducks() -> void:
	_pick(scene.pond.rock)
	_check(scene.pond.cell==Pond.HOME and moves==0,"rock never accepts a move")
	_pick(3)
	_check(scene.pond.cell==Pond.HOME,"no skipping over the pond")
	_key(KEY_RIGHT)
	scene._process(0.5)
	_check(scene.pond.cell==9,"arrows move across adjacent pads")
	_tap(scene.direction_position(10))
	scene._process(0.5)
	_check(scene.pond.cell==10,"visible direction buttons are interactive")
	scene.undo()
	scene._process(0.5)
	_pick(Pond.HOME)
	_check(not scene.solved,"early homecoming waits for remaining ducklings")
	for j in 6:
		_pick(scene.answer())
		if scene.pond.count()>0:
			break
	_check(scene.pond.count()==1,"first rescue")
	scene.undo()
	scene._process(0.5)
	_check(scene.pond.count()==0,"undo restores lost duckling")
	for step in 15:
		if scene.solved:
			break
		_pick(scene.answer())
	_check(scene.pond.count()==3 and scene.pond.cell==Pond.HOME,"lead the whole flock to the nest")


func _all_routes(replay: bool) -> void:
	# Even after a long detour the in-game hint must point to a legal solution.
	var board := Pond.new(replay)
	for first in 12:
		if first==board.rock:
			continue
		for mask in 8:
			board.cell=first
			board.flock=mask
			for n in 16:
				if board.home():
					break
				var hop := board.suggest()
				if not board.move(hop):
					break
			_check(board.home(),"unreachable rescue state %d / %d"%[first,mask])


func _pick(i: int) -> void:
	var p: Vector2 = scene.choice_position(i)
	_check(p.y>143 and p.x>50 and p.x<1230 and p.y<676,"choice inside safe area")
	_tap(p)
	scene._process(0.5)


func _tap(p: Vector2) -> void:
	_touch(p,0,true)
	_touch(p,0,false)


func _touch(p: Vector2, id: int, down: bool, canceled := false) -> void:
	var event := InputEventScreenTouch.new()
	event.position=p
	event.index=id
	event.pressed=down
	event.canceled=canceled
	root.push_input(event,true)


func _key(code: int) -> void:
	var event := InputEventKey.new()
	event.keycode=code
	event.pressed=true
	root.push_input(event,true)
