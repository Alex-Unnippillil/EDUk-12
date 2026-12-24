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
	_check(app.activity==-1 and app.current.islands.size()==4,"map opens")
	_tap(Main.SOUND)
	_tap(Main.MOTION)
	_tap(Main.ECO)
	_check(app.journal.eco and app.journal.reduced_motion and not app.journal.sound,"preferences")
	_check(Engine.max_fps==30 and app.current.get_node("Bay/Habitat").reduced_motion,"low power")
	_tap(Main.MOTION)
	_tap(Main.ECO)
	_check(Engine.max_fps==60,"full power")
	for activity in 4:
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
			_check(app.journal.marks[activity]==i+1,"checkpoint %d / %d"%[activity,i])
			if i==0:
				_tap(Main.HOME)
				_settle()
				_check(app.activity==-1,"early return")
				_enter(activity)
				_check(app.current_round==1,"resume")
		_settle()
		_check(app.activity==-1 and app.current.reward==activity,"completion returns to map")
		await process_frame
	_check(app.journal.total()==23,"all 23 completed")
	_tap(Main.CONTINUE)
	_settle()
	_check(app.activity==0 and app.current_round==0,"replay at round zero")
	_tap(Main.HOME)
	_settle()
	_check(app.activity==-1 and app.journal.total()==23,"replay retains all stars")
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
