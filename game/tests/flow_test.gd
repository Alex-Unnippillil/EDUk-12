extends SceneTree
## Test the packaged entry point and real viewport input. Never use the player's journal.
const Main = preload("res://app/main.gd")
const Islands = preload("res://app/islands.gd")
const Journal = preload("res://app/journal.gd")
const Plan = preload("res://trail/plan.gd")
var app: Main
var checks := 0
var failures := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var tmp := "user://flow-%s.json" % Time.get_ticks_usec()
	var v1 := FileAccess.open(tmp,FileAccess.WRITE)
	v1.store_string(JSON.stringify({"version":1,"counts":{"ferry":5,"pattern":4,"shapes":3,"trail":1},"sound":false,"reduced_motion":true,"eco":true}))
	v1.close()
	var legacy := Journal.new(tmp)
	legacy.restore()
	_check(legacy.marks==[5,4,3,1,0,0] and legacy.eco and not legacy.sound,"migrate v1 journal")
	legacy.colour=3
	legacy.look=5
	legacy.intro_seen=true
	_check(legacy.save(),"write upgraded save")
	var upgraded := Journal.new(tmp)
	upgraded.restore()
	_check(upgraded.total()==13 and upgraded.look==5 and upgraded.colour==3 and upgraded.intro_seen,"restore outfit and movie state")
	var v2 := FileAccess.open(tmp,FileAccess.WRITE)
	v2.store_string(JSON.stringify({"version":2,"counts":{"ferry":5,"pattern":6,"shapes":6,"trail":6,"letters":6,"sounds":3},"sound":false,"reduced_motion":true,"eco":false,"intro":true,"look":3,"colour":2}))
	v2.close()
	var partial := Journal.new(tmp)
	partial.restore()
	_check(partial.total()==32 and partial.first_open(4)==6 and partial.first_open(5)==3,"migrate the two v2 literacy prefixes")
	_check(partial.complete(5,25) and not partial.complete(5,25),"credit a chosen letter only once")
	partial.quests=[1,2,0]
	_check(partial.save(),"save journal with friendship badges")
	var newer := Journal.new(tmp)
	newer.restore()
	_check(newer.quests==[1,2,0] and newer.earned(5,25) and not newer.earned(5,24) and newer.look==3,"restore scattered stars and friendship")
	var wrong = JSON.parse_string(FileAccess.get_file_as_string(tmp))
	wrong.letters[0]=1
	_check(newer._decode(JSON.stringify(wrong)).is_empty(),"reject inconsistent star totals")
	wrong.letters[0]=63
	wrong.quests[0]=3
	_check(newer._decode(JSON.stringify(wrong)).is_empty(),"reject impossible quest marks")
	var j := Journal.new(tmp)
	_check(j.total()==0 and not j.complete(0,2),"reject skipped levels")
	_check(j.complete(0,0) and j.save(),"first checkpoint")
	_check(not j.complete(0,0) and j.total()==1,"replay is idempotent")
	j.sound = false
	_check(j.complete(0,1) and j.save(),"second checkpoint")
	var recovered := Journal.new(tmp)
	recovered.restore()
	_check(recovered.total()==2 and not recovered.sound,"settings and progress")
	var f := FileAccess.open(tmp,FileAccess.WRITE)
	f.store_string("corrupt")
	f.close()
	recovered=Journal.new(tmp)
	recovered.restore()
	_check(recovered.total()==1,"last-good backup")
	for suffix in ["",".new",".bak"]:
		if FileAccess.file_exists(tmp+suffix):
			DirAccess.remove_absolute(tmp+suffix)
	_check(ProjectSettings.get_setting("application/run/main_scene")=="res://app/main.tscn","project entry")
	app=preload("res://app/main.tscn").instantiate()
	app.journal=Journal.new("")
	root.add_child(app)
	await process_frame
	_check(app.activity==-1 and app.current.islands.size()==6,"map opens")
	_tap(Main.SOUND)
	_tap(Main.MOTION)
	_tap(Main.ECO)
	_check(app.journal.eco and app.journal.reduced_motion and not app.journal.sound,"preferences")
	_check(Engine.max_fps==30 and app.current.get_node("Bay/Habitat").reduced_motion,"low power")
	_tap(Main.MOTION)
	_tap(Main.ECO)
	_check(Engine.max_fps==60,"full power")
	_tap(Main.OUTFIT)
	_settle()
	_check(app.activity==Main.STYLE,"studio opens")
	var studio=app.current
	for i in 6:
		_tap(Main.Studio.spot(i))
		_check(studio.look==i,"outfit "+str(i))
	for i in 5:
		_tap(Main.Studio.chip(i))
		_check(studio.colour==i,"ribbon "+str(i))
	_tap(Main.Studio.SAVE)
	_settle()
	_check(app.activity==Main.MENU and app.journal.look==5 and app.journal.colour==4,"outfit saved")
	_tap(Main.CONTINUE)
	_settle()
	_check(app.activity==Main.CINEMA and app.current.earned==-1,"intro starts")
	app.current._process(2.9)
	_tap(Vector2(1112,633))
	_settle()
	_check(app.activity==Main.VILLAGE and app.journal.intro_seen,"intro skip enters village")
	app.current.visit(4)
	app.current.restore_friends([true,false,true,false,false])
	_tap(Main.HINT)
	_settle()
	_check(app.activity==Main.STYLE,"open studio from village")
	_tap(Main.Studio.spot(3))
	_tap(Vector2(94,73))
	_settle()
	_check(app.activity==Main.VILLAGE and app.journal.look==5 and app.current.near_index==4 and app.current.friends==2,"cancel keeps outfit, position and butterflies")
	for i in 6:
		app.current.visit(i)
		_tap(app.current.BUTTON)
		_settle()
		_check(app.activity==Main.ROOM and app.current.room==i,"door "+str(i))
		_tap(app.current.LESSON)
		_settle()
		_check(app.activity==i,"original lesson "+str(i))
		_tap(Main.HOME)
		_settle()
		_check(app.activity==Main.ROOM and app.current.room==i,"leave lesson inside building")
		_tap(Main.Guide.DOOR)
		_settle()
		_check(app.activity==Main.VILLAGE and app.current.near_index==i and app.current.friends==2,"exit at same gate")
	_friends()
	_tap(Main.UNDO)
	_settle()
	_check(app.activity==Main.MENU,"return to island map")
	_alphabet()
	for activity in 6:
		_enter(activity)
		if app.activity!=activity:
			break
		for i in Journal.LENGTHS[activity]:
			var scene: Node = app.current
			_check(app.current_round==i,"expected round")
			_tap(Main.HINT)
			match activity:
				0:
					for n in scene.game.total:
						var side: int = scene.game.hint_side()
						if side>=0:
							_tap(scene._dock(side))
						scene._process(0.35)
					scene._process(2.15)
				1,2:
					for n in scene.holes.size():
						_tap(scene.choice_position(scene.answer()))
						scene._process(0.48)
					scene._process(2)
				3:
					for n in 40:
						if scene.celebrate>0:
							break
						if scene.fly<=0:
							var dir: int = scene.plan.suggest()
							if dir<0:
								break
							_tap(scene.CENTER + 130*Vector2(Plan.DIRS[dir]))
						scene._process(0.5)
					scene._process(1.3)
				4,5:
					_tap(scene.choice_position(scene.answer()))
					scene._process(2.1)
			_check(app.journal.marks[activity]==i+1,"checkpoint %d / %d"%[activity,i])
			if i==0:
				_tap(Main.HOME)
				_settle()
				_check(app.activity==-1,"early return")
				_enter(activity)
				_check(app.current_round==1,"resume")
		_settle()
		_check(app.activity==Main.CINEMA and app.current.earned==activity,"completion starts celebration")
		app.current._process(1.2)
		app.current._process(2.6)
		_settle()
		_check(app.activity==-1 and app.current.reward==activity,"completion returns to map")
		await process_frame
	_check(app.journal.total()==75,"all 75 completed")
	_enter(0)
	_check(app.activity==0 and app.current_round==0,"replay at round zero")
	_tap(Main.HOME)
	_settle()
	_check(app.activity==-1 and app.journal.total()==75,"replay retains all stars")
	_tap(Main.MOTION)
	app.journal.intro_seen=false
	_tap(Main.CONTINUE)
	_settle()
	_check(app.activity==Main.VILLAGE,"reduced motion skips story")
	print("Flow tests: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)


func _friends() -> void:
	_tap(Main.FRIENDS)
	_settle()
	_check(app.activity==Main.BOOK,"friends book")
	_tap(Main.Visit.slot(0)+Vector2(0,286))
	_settle()
	_check(app.activity==Main.QUEST,"visit via portrait")
	_tap(Main.Visit.START)
	_settle()
	_check(app.activity==Main.PLAY and app.journal.quests[0]==1,"accept quest")
	_tap(Main.HOME)
	_settle()
	_check(app.activity==Main.VILLAGE and app.current.near_friend==0,"book returns to Poppy")
	for k in 3:
		app.current.visit_friend(k)
		_tap(app.current.BUTTON)
		_settle()
		_check(app.activity==Main.QUEST and not app._reward,"talk to friend %d"%k)
		_tap(Main.Visit.PORTRAIT)
		_tap(Main.Visit.START)
		_settle()
		_check(app.activity==Main.PLAY and app.current.kind==k,"begin task")
		var scene=app.current
		_tap(Main.HINT)
		if k==0:
			for i in 4:
				_tap(scene.choice_position(i))
				scene._process(0.55)
			_tap(scene.submit_position())
		else:
			for i in 20:
				if scene.solved:
					break
				_tap(scene.choice_position(scene.answer()))
				scene._process(0.55)
		_check(scene.solved,"quest completed")
		scene._process(2.0)
		_settle()
		_check(app.activity==Main.QUEST and app._reward and app.journal.quests[k]==2,"badge awarded")
		if k==1:
			_tap(Vector2(907,651))
			_settle()
			_check(app.activity==Main.PLAY and app.current.replay and app.journal.quests[k]==2,"replay keeps badge")
			_tap(Main.HOME)
		else:
			_tap(Main.Visit.START)
		_settle()
		_check(app.activity==Main.VILLAGE and app.current.near_friend==k and app.current.friends==2,"return with butterflies")
	_check(app.journal.quests==[2,2,2] and app.journal.total()==0,"friendship independent of stars")


func _alphabet() -> void:
	var old = app.journal
	app.journal=Journal.new("")
	app.journal.sound=false
	for i in [4,5]:
		_enter(i)
		_tap(Main.AZ)
		_settle()
		_check(app.activity==Main.ALPHABET and app.current.order.length()==26,"open alphabet")
		_tap(Main.Visit.key(23))
		_settle()
		_check(app.activity==i and app.current.row.id=="box","choose X")
		var scene=app.current
		_tap(scene.choice_position(scene.answer()))
		scene._process(2.1)
		_check(app.current_round==scene.index and app.journal.earned(i,23),"out of order checkpoint")
		_tap(Main.AZ)
		_settle()
		_tap(Main.UNDO)
		_settle()
		_check(app.current.row.id=="yoyo","cancel alphabet")
		_tap(Main.HOME)
		_settle()
		_enter(i)
		_check(app.current.index==0,"resume earliest missing letter")
		_tap(Main.HOME)
		_settle()
	app.journal=old


func _enter(i: int) -> void:
	_tap(Islands.CENTRES[i])
	_settle()
	_check(app.activity==i and app.current is Node3D,"enter 3D activity %d"%i)


func _settle() -> void:
	app._process(0.3)
	app._process(0.3)


func _tap(point: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = point
		e.pressed = down
		root.push_input(e,true)


func _check(ok: bool,label: String) -> void:
	checks+=1
	if not ok:
		failures+=1
		push_error(label)
