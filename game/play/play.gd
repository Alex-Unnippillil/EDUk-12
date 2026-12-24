extends Node3D
## Three small acts of kindness. The app owns the intro, story reward and menu.
signal placed
signal finished
const Props = preload("res://play/props.gd")
const Toy = preload("res://world/toys.gd")
const Pond = preload("res://play/pond.gd")
const Guide = preload("res://world/firefly_actor.gd")
const Dress = preload("res://app/wardrobe.gd")
const Pip = preload("res://models/firefly.glb")
const Friend = preload("res://village/friend.gd")
const GARDEN := 0
const HONEY := 1
const POND := 2
const BASKET := 6
const HOST := Vector2(151,496)
const NONE := -99

var kind := GARDEN
var replay := false
var reduced_motion := false
var look := 0
var target := 4
var solved := false
var taken: Array[int] = []
var jars := [2,0,1]
var pond: Pond
var friend: Friend
var guide := Guide.new()
var pilot: Node3D
var items: Array[Node3D] = []
var basket: Node3D
var marker: Node3D
var petals: Array[Node3D] = []
var clock := 0.0
var idle := 0.0
var signal_time := 0.0
var clue := -1
var feedback := ""
var feedback_time := 0.0
var bounce := -1
var bounce_time := 0.0
var selected := -1
var finger := NONE
var down := Vector2.ZERO
var pointer := Vector2.ZERO
var flying := -1
var origin := Vector2.ZERO
var previous_flock := 0
var returning := false
var tween := 0.0
var finish_time := 0.0
var emitted := false
var burst_at := Vector2.ZERO
var burst := 0.0
@onready var camera: Camera3D = $Bay/Camera


func _ready() -> void:
	$Bay/Habitat.reduced_motion = reduced_motion
	kind = clampi(kind,0,2)
	if replay:
		jars = [1,2,0]
	pond = Pond.new(replay)
	var stand := _anchor(HOST,13.6)
	Props.platform(stand)
	friend = Friend.new()
	friend.kind = kind
	friend.reduced_motion = reduced_motion
	stand.add_child(friend)
	friend.position = Vector3(0,7,12)
	friend.rotation.y = 0.22
	friend.scale = Vector3.ONE*88
	pilot = _anchor(Vector2(151,203),12.2)
	var actor := Pip.instantiate()
	pilot.add_child(actor)
	actor.scale = Vector3.ONE*(76 if kind==POND else 82)
	actor.rotation.x = 0.36
	Dress.dress(actor,look)
	guide.setup(actor)
	match kind:
		GARDEN: _carrots()
		HONEY: _shelf()
		POND: _water()
	marker = _anchor(Vector2.ZERO,10.8)
	Toy.piece(marker,"star",Vector3.ZERO,22,"#ffdc55")
	Toy.ball(marker,Vector3(-4,5,11),Vector3.ONE*4,"#fffbe0")
	for i in 12:
		var star := _anchor(Vector2.ZERO,10.6)
		Toy.piece(star,"star" if i%2 else "heart",Vector3.ZERO,9+i%4,
			["#ffdd62","#ff819d","#84ffdc"][i%3])
		star.visible = false
		petals.append(star)
	_pose()


func _anchor(p: Vector2, depth: float) -> Node3D:
	return Toy.panel(self,camera,p,depth)


func _carrots() -> void:
	for i in 6:
		var p := choice_position(i)
		Props.soil(_anchor(p+Vector2(0,49),14.4))
		# A foreground lip hides the point until the child pulls the carrot out.
		var rim := _anchor(p+Vector2(0,58),12.45)
		Toy.ball(rim,Vector3.ZERO,Vector3(49,13,11),"#a25d38")
		Toy.ball(rim,Vector3(-23,7,5),Vector3(14,6,9),"#bc7545")
		Toy.ball(rim,Vector3(27,5,4),Vector3(10,7,9),"#cf7e4b")
		var holder := _anchor(p,12.9)
		Props.carrot(holder,i+int(replay))
		items.append(holder)
	basket = _anchor(submit_position(),12.3)
	Props.basket(basket)


func _shelf() -> void:
	var top := _anchor(Vector2(730,458),14.5)
	Toy.raft(top,Vector3.ZERO,854,52,"#ecad64")
	var low := _anchor(Vector2(730,644),14.5)
	Toy.raft(low,Vector3.ZERO,849,62,"#765249")
	for side in [-1,1]:
		for j in 2:
			Props.flower(low,Vector3((385-j*28)*side,11*j,12),18-3*j,
				"#ff91a9" if j==0 else "#ffe083")
	for i in 3:
		var holder := _anchor(choice_position(i),12.8)
		Props.jar(holder,jars[i])
		items.append(holder)
		Toy.ball(top,Vector3((i-1)*263,18,12),Vector3(86,13,25),"#824626")
		Toy.ball(low,Vector3((i-1)*242,24,12),Vector3(80,12,23),"#502d2c")


func _water() -> void:
	for i in 12:
		Props.pad(_anchor(choice_position(i),14.3),i==Pond.HOME,i==pond.rock,i)
	for i in 3:
		var holder := _anchor(choice_position(pond.babies[i]),13.2)
		Props.duckling(holder,i)
		items.append(holder)


func choice_position(i: int) -> Vector2:
	match kind:
		GARDEN:
			if i==BASKET:
				return submit_position()
			var y := 330+208*floori(i/3.0)
			var shift := (18 if i<3 else -18) if replay else 0
			return Vector2(379+(i%3)*198+shift,y)
		HONEY:
			var height: float = [0.61,0.86,1.14][jars[i]]*72
			return Vector2(730+(i-1)*263,435-height)
	return Vector2(388+(i%4)*208,308+146*floori(i/4.0))


func direction_position(tile: int) -> Vector2:
	var start := choice_position(pond.cell)
	var end := choice_position(tile)
	# Leave Pip's face and the following ducklings clear of direction buttons.
	return start.lerp(end,0.5)+Vector2(68 if start.x==end.x else 0,0)


func submit_position() -> Vector2:
	return Vector2(1049,459)


func shelf_position(i: int) -> Vector2:
	return Vector2(730+(i-1)*242,614-[34,47,61][i])


func answer() -> int:
	if solved:
		return -1
	if kind==POND:
		return pond.suggest()
	if kind==HONEY:
		return jars.find(taken.size())
	if taken.size()==target:
		return BASKET
	if taken.size()>target:
		return taken.back()
	for i in 6:
		if i not in taken:
			return i
	return -1


func busy() -> bool:
	return tween>0 or solved


func request_hint() -> void:
	if busy():
		return
	clue = answer()
	signal_time = 3.4
	idle = 0


func _nudge(id: int, message: String) -> void:
	bounce = id
	bounce_time = 0.40
	feedback = message
	feedback_time = 2.4
	request_hint()


func _celebrate(p: Vector2) -> void:
	burst_at = p
	burst = 0.78
	friend.cheer()


func _solve() -> void:
	if solved:
		return
	solved = true
	finish_time = 1.35
	_celebrate(submit_position() if kind==GARDEN else (shelf_position(1) if kind==HONEY else choice_position(Pond.HOME)))


func _drop(i: int) -> Vector2:
	var slot := taken.find(i)
	if slot<0:
		return choice_position(i)
	if kind==HONEY:
		return shelf_position(slot)
	var spread := 43 if taken.size()<5 else 31
	return submit_position()+Vector2((slot-(taken.size()-1)*0.5)*spread,-43+10*(slot%2))


func _move(i: int, source: Vector2, reverse: bool) -> void:
	_cancel()
	origin = source
	flying = i
	tween = 1.0
	returning = reverse
	feedback_time = 0
	idle = 0
	signal_time = 0
	bounce_time = 0
	if not reverse:
		placed.emit()


func _choose(i: int, from := Vector2.ZERO) -> void:
	if i<0 or busy():
		return
	match kind:
		GARDEN:
			if i==BASKET:
				if taken.size()==target:
					placed.emit()
					_solve()
				elif taken.size()<target:
					_nudge(i,"Pick %d more!" % (target-taken.size()))
				else:
					_nudge(i,"Put one back in the garden")
				return
			if i>=6:
				return
			if i in taken:
				var previous := _drop(i)
				taken.erase(i)
				_move(i,previous,true)
				return
		HONEY:
			if i>=3 or i in taken:
				return
			if jars[i]!=taken.size():
				_nudge(i,"A smaller jar goes first")
				return
		POND:
			var p := choice_position(pond.cell)
			previous_flock = pond.flock
			if not pond.move(i):
				_nudge(i,"Try a pad beside Pip")
				return
			_move(i,p,false)
			return
	taken.append(i)
	_move(i,choice_position(i) if from==Vector2.ZERO else from,false)


func undo() -> void:
	if busy():
		return
	_cancel()
	if kind==POND:
		var p := choice_position(pond.cell)
		previous_flock = pond.flock
		if pond.undo():
			_move(pond.cell,p,true)
	elif not taken.is_empty():
		var i: int = taken.back()
		var p := _drop(i)
		taken.pop_back()
		_move(i,p,true)


func _arrive() -> void:
	if not returning:
		if kind==HONEY and taken.size()==3 or kind==POND and pond.home():
			_solve()
		elif kind==POND and pond.flock!=previous_flock:
			_celebrate(choice_position(pond.cell))
		elif kind!=POND:
			_celebrate(_drop(flying))
	flying = -1


func _at(p: Vector2) -> int:
	if p.y<150:
		return -1
	if p.distance_to(HOST-Vector2(0,91))<113:
		return 20
	if kind==GARDEN and absf(p.x-submit_position().x)<139 and p.y>=284 and p.y<=654:
		return BASKET
	if kind==POND:
		for tile in 12:
			if pond.adjacent(pond.cell,tile) and p.distance_to(direction_position(tile))<38:
				return tile
	for i in [6,3,12][kind]:
		var v := p-choice_position(i)
		if kind==GARDEN and absf(v.x)<97 and v.y>=-94 and v.y<=96:
			return i
		if kind==HONEY and i not in taken and absf(v.x)<110 and absf(v.y)<100:
			return i
		if kind==POND and absf(v.x)<100 and v.y>=-84 and v.y<=68:
			return i
	return -1


func _cancel() -> void:
	finger = NONE
	selected = -1


func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()


func _point(p: Vector2, id: int, pressed: bool) -> void:
	if pressed:
		if finger!=NONE:
			return
		selected = _at(p)
		if selected>=0:
			finger = id
			pointer = p
			down = p
		return
	if id!=finger or selected<0:
		return
	var i := selected
	_cancel()
	if i==20:
		request_hint()
		return
	if kind==POND and i==pond.cell and p.distance_to(down)>52:
		_choose(_at(p))
	elif kind==GARDEN and i!=BASKET and p.distance_to(down)>50 and i not in taken:
		if _at(p)==BASKET or (p.y<down.y-58 and p.y>149):
			_choose(i,p)
	elif kind==HONEY and p.y>495 and absf(p.x-shelf_position(taken.size()).x)<125:
		_choose(i,p)
	elif i==_at(p):
		_choose(i)


func _key(code: int) -> void:
	if code==KEY_SPACE:
		request_hint()
	elif code in [KEY_ENTER,KEY_KP_ENTER] and kind==GARDEN:
		_choose(BASKET)
	elif kind!=POND and code>=KEY_1 and code<=KEY_6:
		_choose(code-KEY_1)
	elif kind==POND:
		var direction := [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN,KEY_A,KEY_D,KEY_W,KEY_S].find(code)
		if direction>=0:
			_choose(pond.cell+[-1,1,-4,4][direction%4])


func _input(event: InputEvent) -> void:
	if busy():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)
	elif event is InputEventScreenTouch:
		if event.canceled:
			if finger==event.index:
				_cancel()
		else:
			_point(event.position,event.index,event.pressed)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_point(event.position,-1,event.pressed)
	elif event is InputEventMouseMotion and finger==-1 or event is InputEventScreenDrag and finger==event.index:
		pointer = event.position


func _process(dt: float) -> void:
	if emitted:
		return
	clock += dt
	idle += dt
	bounce_time = maxf(0,bounce_time-dt)
	feedback_time = maxf(0,feedback_time-dt)
	signal_time = maxf(0,signal_time-dt)
	burst = maxf(0,burst-dt)
	if solved:
		finish_time = maxf(0,finish_time-dt)
		if finish_time<=0:
			emitted = true
			finished.emit()
			return
	elif tween>0:
		tween = maxf(0,tween-dt/(0.08 if reduced_motion else 0.42))
		if tween<=0:
			_arrive()
	elif idle>6.0 and finger==NONE:
		request_hint()
	_pose()
	$Overlay/Signs.queue_redraw()


func _pose() -> void:
	var time := 0.0 if reduced_motion else clock
	var s := smoothstep(0.0,1.0,1.0-tween)
	var jump := 0.0 if reduced_motion else 4.0*s*(1-s)
	var shake := 0.0 if reduced_motion else 8.0*sin(40*bounce_time)*bounce_time/0.4
	var pip_at := Vector2(237,208+7*sin(time*2.8))
	var gaze := Vector2(660,405)
	if kind==POND:
		var destination := choice_position(pond.cell)
		var current := origin.lerp(destination,s)
		var lift := 81 if pond.flock else 60
		pip_at = current-Vector2(0,lift+jump*62)
		pip_at.y = maxf(230,pip_at.y)
		guide.bank = clampf((destination.x-origin.x)/190,-1,1)*jump
		gaze = current
		for i in items.size():
			var found := (pond.flock & (1<<i))!=0
			var held_before := (previous_flock & (1<<i))!=0
			var offset := Vector2((i-1)*48,-16+abs(i-1)*7)
			var waiting := choice_position(pond.babies[i])-Vector2(0,45)
			var a := (origin+offset) if held_before else waiting
			var b := (destination+offset) if found else waiting
			var at := a.lerp(b,s)
			at.y += 3.1*sin(time*3.0+i)
			if found or held_before:
				at.y -= jump*(20+10*i)
			var size := lerpf(.52 if held_before else 1.0,.52 if found else 1.0,s)
			var body := items[i].get_child(0).get_child(0) as Node3D
			body.scale = Vector3.ONE*size
			body.rotation.z = 0.047*sin(time*3.0+i)
			var flap := sin(time*10+i)*0.26 if not reduced_motion else 0.0
			body.get_node("LeftWing").rotation.z = -0.55-flap-jump
			body.get_node("RightWing").rotation.z = 0.55+flap+jump
			items[i].position = camera.project_position(at,13.2)
	else:
		var depth := 12.9 if kind==GARDEN else 12.8
		if kind==GARDEN:
			basket.position = camera.project_position(submit_position()+Vector2(shake if bounce==BASKET else 0,0),12.3)
		for i in items.size():
			var item := items[i]
			var body := item.get_child(0) as Node3D
			var at := _drop(i)
			var slot := taken.find(i)
			var tilt := 0.0
			var size := 1.0
			if kind==GARDEN:
				tilt = (i%3-1)*0.08 + 0.032*sin(time*2.4+i)
				if slot>=0:
					tilt = -(slot-(taken.size()-1)*0.5)*0.20
					size = 0.88
			elif slot>=0:
				size = 0.74
			if selected==i and slot<0:
				size *= 1.07
				at = pointer-Vector2(0,42)
				gaze = at
			elif flying==i:
				at = origin.lerp(at,s)-Vector2(0,jump*83)
				tilt += 0.33*jump*sin(TAU*s)
				size *= 1.0+0.19*jump
				gaze = at
			elif i==bounce:
				at.x += shake
			var d := depth-(jump*1.6 if i==flying else 0.0)
			if i==selected and slot<0:
				d = 10.7
			item.position = camera.project_position(at,d)
			body.rotation.z = tilt
			body.scale = Vector3.ONE*size*d/depth
	pilot.position = camera.project_position(pip_at,12.2)
	# Screen coordinates increase downward, while the characters look up for +Y.
	guide.aim = ((gaze-pip_at)*Vector2(1,-1)).limit_length(240)/240
	guide.pose(clock,1.0 if burst>0 else jump,reduced_motion)
	var eye_line := HOST-Vector2(0,142)
	friend.gaze_at(((gaze-eye_line)*Vector2(1,-1)).limit_length(460)/460)
	marker.visible = signal_time>0 and clue>=0 and not busy()
	if marker.visible:
		var hint_at := choice_position(clue)
		if kind==GARDEN and clue==BASKET:
			hint_at.y += 108
		else:
			hint_at.y -= 84
		hint_at.y += 6*sin(time*4.6)
		marker.position = camera.project_position(hint_at,10.8)
	for i in petals.size():
		var star := petals[i]
		star.visible = burst>0 and not reduced_motion
		if star.visible:
			var progress := 1.0-burst/.78
			var orbit := Vector2.from_angle(TAU*i/petals.size()+progress*0.48)
			var p := burst_at+orbit*(37+78*progress)
			p.y -= 62*sin(PI*progress)
			star.position = camera.project_position(p,10.6)
			star.get_child(0).rotation.z = progress*4.6
			star.get_child(0).visible = progress<.67+0.09*(i%4)
