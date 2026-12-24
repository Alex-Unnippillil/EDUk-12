extends SceneTree
## Exercise the world through viewport touch, keyboard and app return paths.
const Village = preload("res://village/village.tscn")
var checks := 0
var failures := 0
var entered := -1
var tailor := false


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		push_error(what)
		failures += 1


func _tap(p: Vector2) -> void:
	for down in [true,false]:
		var e := InputEventScreenTouch.new()
		e.index = 0
		e.position = p
		e.pressed = down
		root.push_input(e,true)


func _key(code: Key, down := true) -> void:
	var e := InputEventKey.new()
	e.keycode = code
	e.pressed = down
	root.push_input(e,true)


func _settle(world) -> void:
	for j in 60:
		world._process(.05)


func _run() -> void:
	for i in 6:
		var world = Village.instantiate()
		world.look = i
		world.enter_activity.connect(func(id: int): entered=id)
		world.progress = [0,1,0,1,0,1]
		root.add_child(world)
		_check(world.near_index==-1,"Starts in plaza")
		_check(world.pilot.find_child("Outfit",true,false)!=null,"Outfit follows the pilot")
		_check(world.guides.show_sign(i),"Gate %s accessible from plaza"%i)
		var p: Vector2 = world.guides.label_position(i)
		_check(world._hit(p)==i,"Tap hitbox %s"%i)
		_tap(p)
		_settle(world)
		_check(world.near_index==i and not world.flying,"Reached gate %s"%i)
		_check(entered==-1,"Arrival does not force entry")
		if i%2:
			_tap(world.BUTTON)
		else:
			_key(KEY_ENTER)
		_check(entered==i,"Enter gate %s"%i)
		entered = -1
		world.free()
	var world = Village.instantiate()
	world.reduced_motion = true
	world.spawn_index = 3
	world.customize_requested.connect(func(): tailor=true)
	root.add_child(world)
	_check(world.near_index==3,"Resume at a doorway")
	world.visit(-1)
	_key(KEY_C)
	_check(tailor,"Open wardrobe")
	_key(KEY_RIGHT)
	_settle(world)
	_key(KEY_RIGHT,false)
	_settle(world)
	_check(world.get_player_position().x<=world.BOUNDS.x+.01 and world.near_index==3,"Stop at shore")
	_key(KEY_3)
	_settle(world)
	_check(world.near_index==2,"Fly by number")
	_key(KEY_S)
	world._process(.06)
	world._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var saved: Vector3 = world.get_player_position()
	_settle(world)
	_check(world.get_player_position().is_equal_approx(saved),"Stop when focus is lost")
	world.visit(-1)
	_tap(Vector2(640,65))
	_check(not world.flying,"Leave app controls untouched")
	for v in world.BLOOMS:
		world.restore_position(Vector3(v.x,0,v.y))
		world._process(.05)
	_check(world.friends==world.BLOOMS.size(),"Each butterfly follows")
	world.restore_friends([true,false,false,true,false])
	_check(world.friends==2,"Restore butterfly discoveries across scene changes")
	world.restore_position(saved)
	_check(world.get_player_position().is_equal_approx(saved),"Preserve location after outfit change")
	world.visit(-1)
	var point := Vector2(459,457)
	_tap(point)
	_check(world.flying,"Tap a free spot")
	_settle(world)
	_check(world.get_player_position().x<0 and not world.flying,"Reach a free spot")
	var first := InputEventScreenTouch.new()
	first.index = 0
	first.position = Vector2(652,371)
	first.pressed = true
	world.visit(-1)
	root.push_input(first,true)
	var motion := InputEventScreenDrag.new()
	motion.index = 0
	motion.position = Vector2(1029,439)
	root.push_input(motion,true)
	for frame in 6:
		world._process(.05)
	_check(world.get_player_position().x>0.4,"Drag to steer")
	first.pressed = false
	first.canceled = true
	root.push_input(first,true)
	saved = world.get_player_position()
	_settle(world)
	_check(world.get_player_position().is_equal_approx(saved),"Cancelled drag stops steering")
	world.visit(-1)
	for i in [1,2,3,4,5]:
		var centre: Vector2 = world.cam.unproject_position(world.BUILDINGS[i])
		_check(world._hit(centre)==i,"Fly directly to building %s"%i)
	world.free()
	print("Village: %d checks, %d failures" % [checks,failures])
	quit(1 if failures else 0)
