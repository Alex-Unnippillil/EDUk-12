extends SceneTree
## Exercise the shipping router and actual touch hit boxes. No player save is used.
const Main = preload("res://app/main.gd")
const Journal = preload("res://app/journal.gd")
const Rule = preload("res://festival/challenge.gd")
const Guide = preload("res://festival/festival.gd")
const Room = preload("res://festival/room.gd")
var app: Main
var checks:=0
var failures:=0


func _initialize() -> void:
	_run.call_deferred()


func _check(ok:bool,label:String) -> void:
	checks+=1
	if not ok:
		push_error(label)
		failures+=1


func _tap(point:Vector2) -> void:
	for down in [true,false]:
		var e:=InputEventScreenTouch.new()
		e.index=0
		e.pressed=down
		e.position=point
		root.push_input(e,true)


func _settle() -> void:
	app._process(.3)
	app._process(.3)


func _load_save() -> void:
	var record:={"version":3,"look":4,"colour":2,"intro":true,"sound":false,"eco":true,
		"reduced_motion":true,"quests":[0,2,1],"letters":[33,1024],
		"counts":{"ferry":1,"pattern":3,"shapes":5,"trail":2,"letters":2,"sounds":1}}
	var path:="user://parade-%s.json"%Time.get_ticks_usec()
	var f:=FileAccess.open(path,FileAccess.WRITE)
	f.store_string(JSON.stringify(record))
	f.close()
	var j:=Journal.new(path)
	j.restore()
	_check(j.total()==14 and j.look==4 and j.quests==[0,2,1] and j.lamps()==0,"v3 migration")
	_check(not j.advance(3,2) and not j.advance(6,1) and not j.advance(-1,1),"skip and bounds")
	for k in 4:
		_check(j.advance(1,k+1) and not j.advance(1,k+1),"idempotent stage")
	_check(j.advance(2,1) and j.advance(2,2) and j.save(),"checkpoint")
	var copy:=Journal.new(path)
	copy.restore()
	_check(copy.chapters==[0,4,2,0,0,0] and copy.lamps()==1,"load lit and partial chapters")
	_check(copy.letters==[33,1024] and copy.eco and copy.reduced_motion and not copy.sound,"keep letters and settings")
	record.version=4
	for invalid in [null,[],[1,0,0,0,0,0,0],[0,0,0,1.5,0,0],[5,0,0,0,0,0],[true,0,0,0,0,0]]:
		record.chapters=invalid
		_check(copy._decode(JSON.stringify(record)).is_empty(),"reject damaged chapters")
	for suffix in ["",".bak",".new"]:
		if FileAccess.file_exists(path+suffix):
			DirAccess.remove_absolute(path+suffix)


func _rules() -> void:
	for replay in [false,true]:
		for i in 6:
			for step in 3:
				var r:=Rule.new(i,step,replay)
				_check(r.attempt(-1)==Rule.IGNORED and r.attempt(r.choices.size())==Rule.IGNORED,"invalid choice")
				if i==Rule.PAIRS:
					_check(r.attempt(0)==Rule.TURN and r.attempt(0)==Rule.IGNORED,"do not match one button twice")
					for k in r.choices.size():
						if r.choices[k]!=r.choices[0]:
							_check(r.attempt(k)==Rule.TRY_AGAIN,"unmatched pair")
							break
				else:
					_check(r.attempt((r.answer()+1)%3)==Rule.TRY_AGAIN,"let the child try again")
				r.reset_guess()
				_check(r.moves.is_empty() and r.answer()>=0,"help still available")
				for k in 10:
					if r.solved: break
					var answer:=r.answer()
					if i==Rule.WORDS:
						_check(r.choices[answer]==["c","x","a"][step],"phoneme position")
					if i==Rule.MUFFINS:
						_check(r.choices[answer]+Rule.BAKED[step]==5,"complete the five-frame")
					r.attempt(answer)
				_check(r.solved and r.answer()==-1 and r.attempt(0)==Rule.IGNORED,"all challenges solvable")
	var pairs:=Rule.new(1,0,false)
	pairs.attempt(0)
	pairs.attempt(3)
	pairs.undo()
	_check(pairs.moves.is_empty() and pairs.first<0,"undo a whole pair")


func _explore(room:Room) -> void:
	var down:=InputEventScreenTouch.new()
	down.index=2
	down.pressed=true
	down.position=Vector2(670,427)
	root.push_input(down,true)
	var drag:=InputEventScreenDrag.new()
	drag.index=2
	drag.position=Vector2(536,420)
	root.push_input(drag,true)
	room._process(.1)
	_check(room._drag and room._go,"drag steers Pip")
	room._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	_check(not room._go and room._finger==Room.NONE,"drop drag on interruption")
	var start:=room.point
	_tap(Vector2(885,425))
	for k in 35:
		room._process(.04)
	_check(room.point.distance_to(start)>.35,"move across the rug")
	room._key(KEY_LEFT,true)
	for k in 45:
		room._process(.051)
	room._key(KEY_LEFT,false)
	_check(is_equal_approx(room.point.x,-4.68),"bounded at wall")
	for x in [-4.68,4.68]:
		for z in [-2.57,3.88]:
			room.point=Vector2(x,z)
			room._centre=room.point
			room._roam(0)
			for i in 3:
				var p:=room.trinket(i)
				_check(Rect2(48,120,1184,420).has_point(p) and room.hit(p)==20+i,"reachable prop from every corner")
	# Return to the centre for the discovery animation.
	room.point=Vector2.ZERO
	room._centre=room.point
	room._velocity=Vector2.ZERO
	room._process(.05)
	for i in 3:
		var p:=room.trinket(i)
		_check(Rect2(0,0,1280,720).has_point(p),"prop visible")
		_tap(p)
		_check((room.seen & (1<<i))!=0,"find prop %d in room %d at %s"%[i,room.room,p])
		room._process(.04)
	_check(room.seen==7 and room._bunting[0].is_visible_in_tree(),"decorate after three objects")


func _run() -> void:
	_load_save()
	_rules()
	app=preload("res://app/main.tscn").instantiate()
	app.journal=Journal.new("")
	app.journal.sound=false
	root.add_child(app)
	await process_frame
	_tap(Guide.MENU_LAMPS)
	_settle()
	_check(app.activity==Main.ALBUM and app.current.cast.size()==6,"six illustrated destinations")
	_tap(Guide.DOOR)
	_settle()
	_check(app.activity==Main.MENU,"close rooms to map")
	app.journal.intro_seen=true
	_tap(Main.CONTINUE)
	_settle()
	app.current.visit(3)
	_tap(Guide.LANTERN)
	_settle()
	_check(app.activity==Main.ALBUM,"open rooms outdoors")
	_tap(Guide.DOOR)
	_settle()
	_check(app.activity==Main.VILLAGE and app.current.near_index==3,"keep outdoor position")
	_tap(Guide.LANTERN)
	_settle()
	_tap(Guide.LIST_PLAY)
	_settle()
	_check(app.activity==Main.ALBUM,"parade awaits all six friends")
	for i in 6:
		app.journal.reduced_motion=bool(i%2)
		_tap(Guide.portrait(i))
		_settle()
		_check(app.activity==Main.ROOM and app.current.room==i,"enter "+Guide.ROOMS[i])
		var room:Room=app.current
		_check(room.resident.kind==i+3,"correct resident")
		_explore(room)
		_tap(room.actor_point())
		_check(room.mode==Room.ASK,"tap the resident")
		room._process(2.92)
		_check(not room.voice.playing and room._token.visible,"silent story with clue")
		_tap(Guide.NEXT)
		_check(room.mode==Room.GAME and app.journal.chapters[i]==1,"accept story")
		for step in 3:
			_check(room.mode==Room.GAME and room.stage==step,"start step")
			if i==Rule.DANCE:
				_tap(room.choice_position(0))
				_check(room.rule.moves.is_empty(),"ignore touches during dance demo")
				room._process(4.9)
			if i==Rule.PAIRS:
				_tap(room.choice_position(0))
				_tap(room.choice_position(1))
			else:
				_tap(room.choice_position((room.rule.answer()+1)%3))
			_check(room.miss>0 and room.chapter==step+1,"retry without penalty")
			room._process(1.6)
			_tap(Room.HINT)
			_check(room.hint>0 and not room.voice.playing,"silent hint")
			if i==Rule.DANCE:
				room._process(4.9)
			if i==Rule.GROW:
				_tap(room.choice_position(room.rule.answer()))
				_tap(Room.RESET)
				_check(room.rule.moves.is_empty(),"undo last plant")
			for k in 10:
				if room.rule.solved: break
				_tap(room.choice_position(room.rule.answer()))
				room._process(.04)
			_check(room.rule.solved and app.journal.chapters[i]==step+2,"save immediately on success")
			if step==0:
				_tap(Room.LEAVE)
				var previous:=room.point
				_tap(Guide.LIST)
				_settle()
				_tap(Guide.portrait(i))
				_settle()
				room=app.current
				_check(room.seen==7 and room.point==previous,"retain session discoveries and position")
				_tap(Room.TALK)
				_tap(Guide.NEXT)
			else:
				room._process(1.6)
		_check(room.mode==Room.WIN and room.lamps==i+1,"animated story ending")
		for frame in 31:
			room._process(.1)
			var pip:=room.cam.unproject_position(room.pip.position)
			var lamp:=room.cam.unproject_position(room._lamp.global_position)
			_check(pip.y>=116 and pip.y<489 and pip.distance_to(lamp)>146,"celebration clear of lantern and subtitles")
		_check(room._lamp.visible and app.journal.total()==0,"lit lantern independent of core stars")
		_tap(Guide.NEXT)
		_settle()
		if i==5:
			_check(app.activity==Main.PARADE,"unlock parade")
			app.current._process(6.3)
			_tap(Guide.LIST_PLAY)
			_settle()
			room=app.current
		_check(room.mode==Room.ROAM,"back to the rug")
		_tap(Room.TALK)
		_tap(Guide.NEXT)
		_check(room.rule.replay and room.stage==0 and room.chapter==4,"play again")
		_tap(Room.LEAVE)
		_tap(Guide.LIST)
		_settle()
		await process_frame
	app.journal.reduced_motion=false
	_tap(Guide.LIST_PLAY)
	_settle()
	_check(app.activity==Main.PARADE and app.current.lights.size()==6,"replay from rooms")
	for i in 60:
		app.current._process(.1)
	app._back()
	_settle()
	_check(app.activity==Main.ALBUM and app.journal.lamps()==6,"all lamps stay lit")
	app.free()
	await process_frame
	print("Festival tests: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
