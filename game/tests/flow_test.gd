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
		_check(app.activity==i,"door "+str(i))
		_tap(Main.HOME)
		_settle()
		_check(app.activity==Main.VILLAGE and app.current.near_index==i and app.current.friends==2,"exit at same gate")
	_tap(Main.UNDO)
	_settle()
	_check(app.activity==Main.MENU,"return to island map")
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
	_check(app.journal.total()==35,"all 35 completed")
	_enter(0)
	_check(app.activity==0 and app.current_round==0,"replay at round zero")
	_tap(Main.HOME)
	_settle()
	_check(app.activity==-1 and app.journal.total()==35,"replay retains all stars")
	_tap(Main.MOTION)
	app.journal.intro_seen=false
	_tap(Main.CONTINUE)
	_settle()
	_check(app.activity==Main.VILLAGE,"reduced motion skips story")
	print("Flow tests: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)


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
