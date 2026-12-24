extends Node3D
## Three-dimensional, walkable landing area. The convex meadow follows the
## shoreline and keeps all six doorsteps reachable by a straight flight.
signal enter_activity(id: int)
signal meet_friend(id: int)
signal customize_requested

const Toys = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const Wardrobe = preload("res://app/wardrobe.gd")
const Friend = preload("res://village/friend.gd")
const SHADOW = preload("res://village/soft_shadow.gdshader")
const WINGS = preload("res://village/wings.gdshader")
const MOTES = preload("res://village/motes.gdshader")
const RESIDENTS := [Vector2(-5.60,3.32), Vector2(5.64,3.32), Vector2(3.58,.26)]
const MEETING_SPOTS := [Vector2(-3.84,3.08),Vector2(3.91,3.08),Vector2(1.84,.1)]
const Festival = preload("res://festival/festival.gd")
const TITLES := Festival.ROOMS
const GATES := [
	Vector2(0,6.28), Vector2(-9.75,0), Vector2(0,-6.1),
	Vector2(9.75,0), Vector2(-6.66,-4.35), Vector2(6.66,-4.35)
]
const BUILDINGS := [
	Vector3(0,.14,8.6),Vector3(-12.06,1.91,-1.41),Vector3(0,2.12,-8.89),
	Vector3(12.06,1.91,-1.41),Vector3(-7.73,1.91,-7.07),Vector3(7.73,1.91,-7.07)
]
const BOUNDS := Vector2(10.18,6.57)
const FOLLOW := Vector3(0,0.61566148,0.78801075)
const BUTTON := Vector2(640,636)
const MOUSE := -1
const NONE := -99
const SPEED := 5.45
const BLOOMS := [Vector2(-2.82,2.49),Vector2(2.43,3.61),Vector2(-2.4,-3.66),
	Vector2(2.68,-3.32),Vector2(0.7,4.05)]
const TINT := ["#ff7085","#4bdaf4","#c09aff","#ff9e49","#f8e25e"]

var reduced_motion := false
var look := 0
var progress: Array = []
var spawn_index := -1
var near_index := -1
var near_friend := -1
var chapters := [0,0,0,0,0,0]
var quest_marks: Array = [0,0,0]
var residents: Array[Friend] = []
var _shade := ShaderMaterial.new()
var _wing_mat := ShaderMaterial.new()
var _petals: ShaderMaterial
static var _butterfly_meshes: Array[ArrayMesh] = []
var _lift := 0.0
var target_index := -1
var flying := false
var clock := 0.0
var friends := 0
var discoveries: Array[bool] = []
var butterflies: Array[Node3D] = []
var pads: Array[Node3D] = []
var _keys := {}
var _finger := NONE
var _down := Vector2.ZERO
var _cursor := Vector2.ZERO
var _pressed := -1
var _dragging := false
var _actor := Actor.new()
var _position := Vector2.ZERO
var _goal := Vector2.ZERO
var _speed := Vector2.ZERO
var _tracker := Vector2.ZERO
var _shadow: Node3D
var _circle: Node3D
var _water: ShaderMaterial
var _idle := 0.0
var _wheel: Node3D
var _visited := false
@onready var pilot: Node3D = $Pilot
@onready var cam: Camera3D = $Camera
@onready var guides: Node2D = $Signs/Guides


func _ready() -> void:
	_actor.setup(pilot)
	Wardrobe.dress(pilot,look)
	pilot.scale = Vector3.ONE * 1.48
	_wheel = $Landscape.find_child("Wheel",true,false)
	_water = $Water.get_active_material(0)
	$Ferry.scale = Vector3.ONE*0.71
	_shade.shader = SHADOW
	_shadow = _soft_shadow(Vector2.ZERO,Vector2(1.98,1.33))
	_create_residents()
	_garden_shade()
	_circle = _make_ring(.38,.49,"#fff7ba")
	for i in GATES.size():
		var ring := _make_ring(.86,.96,"#fff292" if _has_progress(i) else "#fff7ca")
		ring.position = _ground(GATES[i],.152)
		pads.append(ring)
		if chapters[i]==4:
			var prize:=Festival.lantern(self,i,true)
			prize.position=ring.position+Vector3(.88,1.22,0)
			prize.scale=Vector3.ONE*.71
	_make_garden()
	visit(spawn_index)
	_pose(0.0)


func _has_progress(i: int) -> bool:
	return i<progress.size() and progress[i]>0


func _ground(v: Vector2, height: float) -> Vector3:
	return Vector3(v.x,height,v.y)


func _make_ring(inside: float, outside: float, tint: String) -> Node3D:
	var ring := TorusMesh.new()
	ring.inner_radius = inside
	ring.outer_radius = outside
	ring.ring_segments = 5
	ring.rings = 32
	return Toys.add(self,ring,Vector3.ZERO,tint)


static func _butterfly(index: int) -> ArrayMesh:
	# Bake seven little ellipsoids into one indexed mesh per colour. A shared
	# shader folds the wings, avoiding 30 draw calls and 10 transform writes.
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ball := SphereMesh.new()
	ball.radial_segments = 9
	ball.rings = 4
	ball.radius = 1.0
	ball.height = 2.0
	var source := ball.get_mesh_arrays()
	var wings := []
	for side in [-1,1]:
		wings.append([Vector3(side*.21,.13,0),Vector3(.192,.211,.052),TINT[index]])
		wings.append([Vector3(side*.131,-.128,0),Vector3(.137,.125,.04),TINT[index]])
		wings.append([Vector3(side*.244,.148,.05),Vector3(.066,.067,.031),"#fff7bc"])
	wings.append([Vector3.ZERO,Vector3(.052,.218,.07),"#402e5a"])
	var base := 0
	var points: PackedVector3Array = source[Mesh.ARRAY_VERTEX]
	for i in wings.size():
		var radii: Vector3 = wings[i][1]
		surface.set_uv(Vector2(1.0 if i<6 else 0.0,index))
		surface.set_color(Color(wings[i][2]))
		for v in points:
			surface.set_normal((v / radii).normalized())
			surface.add_vertex(wings[i][0]+v*radii)
		for element in source[Mesh.ARRAY_INDEX]:
			surface.add_index(base+element)
		base += points.size()
	return surface.commit()


func _make_garden() -> void:
	# Five little friends hide along the paths. They follow for this visit only.
	_wing_mat.shader = WINGS
	for i in BLOOMS.size():
		if _butterfly_meshes.size()<=i:
			_butterfly_meshes.append(_butterfly(i))
		var bug := MeshInstance3D.new()
		bug.mesh = _butterfly_meshes[i]
		bug.material_override = _wing_mat
		bug.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bug.extra_cull_margin = .5
		add_child(bug)
		bug.position = _ground(BLOOMS[i],.83)
		bug.rotation.x = -.46
		butterflies.append(bug)
		discoveries.append(false)
	if not reduced_motion:
		_make_petals()


func _soft_shadow(at: Vector2, extent: Vector2) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := PlaneMesh.new()
	mesh.size = extent
	mesh.material = _shade
	node.mesh = mesh
	node.position = _ground(at,.133)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


func _garden_shade() -> void:
	for v in BUILDINGS:
		if v.z<2:
			_soft_shadow(Vector2(v.x+.32,v.z+.4),Vector2(6.1,5.76))
	for sign_x in [-1,1]:
		_soft_shadow(Vector2(7.4*sign_x,3.36),Vector2(3.27,1.97))
		_soft_shadow(Vector2(4.17*sign_x,3.86),Vector2(3.5,2.35))
		_soft_shadow(Vector2(3.9*sign_x,-6.16),Vector2(7.5,3.31))
		_soft_shadow(Vector2(10.51*sign_x,3.36),Vector2(4.93,3.37))


func _make_petals() -> void:
	var petals := SurfaceTool.new()
	petals.begin(Mesh.PRIMITIVE_TRIANGLES)
	var random := RandomNumberGenerator.new()
	random.seed = 7183
	for i in 52:
		var theta := i * 2.39996
		var inner := i<18
		var centre := Vector3(cos(theta)*(8.9 if inner else 10.5),
			random.randf_range(.6,2.7),sin(theta)*(5.65 if inner else 7.6))
		var tint := Color("#fff7a0") if inner else (Color("#ffd0d3") if i%2 else Color("#ffaea7"))
		var size := random.randf_range(.028,.073) if inner else random.randf_range(.052,.097)
		var side := Vector3(cos(theta),sin(theta),0)*size
		var top := Vector3(-sin(theta),cos(theta),.35)*size*1.42
		petals.set_uv(Vector2(random.randf(),0))
		petals.set_color(tint)
		for point in [-side,top,side,side,-top,-side]:
			petals.add_vertex(centre+point)
	var node := MeshInstance3D.new()
	node.mesh = petals.commit()
	node.extra_cull_margin = 1
	_petals = ShaderMaterial.new()
	_petals.shader = MOTES
	node.material_override = _petals
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _create_residents() -> void:
	for i in RESIDENTS.size():
		var buddy := Friend.new()
		buddy.name = Friend.NAMES[i]
		buddy.kind = i
		buddy.head_pitch = -.47
		buddy.reduced_motion = reduced_motion
		buddy.position = _ground(RESIDENTS[i],.152)
		buddy.rotation.y = .20 if i==0 else -.19
		buddy.scale = Vector3.ONE*(.98 if i==0 else 1.02)
		add_child(buddy)
		residents.append(buddy)
		_soft_shadow(RESIDENTS[i],Vector2(2.10,1.31))


func visit_friend(i: int) -> void:
	if i>=0 and i<RESIDENTS.size():
		restore_position(_ground(MEETING_SPOTS[i],1.36))


func friend_marker(i: int) -> Vector2:
	return cam.unproject_position(_ground(RESIDENTS[i],1.44))


func quest_state(i: int) -> int:
	return clampi(int(quest_marks[i]),0,2) if i>=0 and i<quest_marks.size() else 0


func _approach_friend(i: int) -> void:
	if near_friend==i:
		activate()
	else:
		target_index = 7+i
		_goal = MEETING_SPOTS[i]
		flying = true
		residents[i].greet()


func visit(index: int) -> void:
	near_index = index if index>=0 and index<GATES.size() else -1
	var point: Vector2 = GATES[near_index] if near_index>=0 else Vector2.ZERO
	restore_position(_ground(point,1.36))


func restore_position(p: Vector3) -> void:
	_position = _bounded(Vector2(p.x,p.z))
	_update_nearby()
	_speed = Vector2.ZERO
	_tracker = _position
	_goal = _position
	target_index = -1
	flying = false
	_cancel()
	_camera()
	pilot.position = _ground(_position,1.36+_lift)
	_shadow.position = _ground(_position,.166)
	_circle.visible = false


func restore_friends(flags: Array) -> void:
	friends = 0
	for i in discoveries.size():
		discoveries[i] = i<flags.size() and flags[i]==true
		friends += int(discoveries[i])
	_troupe(0,1.0,false)
	guides.queue_redraw()


func get_player_position() -> Vector3:
	return pilot.global_position


func activate() -> void:
	if near_index>=0:
		enter_activity.emit(near_index)
	elif near_friend>=0:
		meet_friend.emit(near_friend)


func _focus(i: int) -> void:
	if i == near_index:
		activate()
	else:
		target_index = i
		_goal = GATES[i]
		flying = true


func _bounded(goal: Vector2) -> Vector2:
	return (goal / BOUNDS).limit_length() * BOUNDS


func _destination(p: Vector2) -> Vector2:
	var origin := cam.project_ray_origin(p)
	var direction := cam.project_ray_normal(p)
	var hit := origin + direction*((.12-origin.y)/direction.y)
	return _bounded(Vector2(hit.x,hit.z))


func _camera() -> void:
	var centre := _ground(_tracker*.83+Vector2(0,-1.1),1.40)
	var follow := smoothstep(.0,1.0,(_tracker / BOUNDS).length())
	var distance := 20.6 if reduced_motion else lerpf(20.6,15.45,follow)
	cam.position = centre + FOLLOW*distance
	cam.look_at(centre,Vector3.UP)


func _walk(dt: float) -> void:
	var direction := Vector2(float(_held(KEY_D,KEY_RIGHT))-float(_held(KEY_A,KEY_LEFT)),
			float(_held(KEY_S,KEY_DOWN))-float(_held(KEY_W,KEY_UP))).normalized()
	if direction.length_squared()>0:
		flying = false
		target_index = -1
	elif _dragging:
		_goal = _destination(_cursor)
		target_index = -1
		flying = true
	if flying:
		var d := _goal-_position
		direction = d.normalized() * minf(1.0,d.length()*2.26)
	_speed = _speed.move_toward(direction*SPEED,dt*32.0)
	var delta := _speed*dt
	if flying and (_position.distance_to(_goal)<.072 or delta.length()>=_position.distance_to(_goal)):
		_position = _goal
		_speed = Vector2.ZERO
		flying = false
		target_index = -1
	else:
		_position = _bounded(_position+delta)
	if direction.length_squared()>.001:
		_idle = 0
		_visited = true
	_update_nearby()
	_tracker = _position if reduced_motion else _tracker.lerp(_position,1.0-exp(-dt*6.5))
	_camera()


func _update_nearby() -> void:
	near_index = -1
	for i in GATES.size():
		if _position.distance_to(GATES[i]) < 1.8:
			near_index = i
			break
	var previous := near_friend
	near_friend = -1
	var closest := 2.10
	for i in RESIDENTS.size():
		var offset: Vector2 = _position-RESIDENTS[i]
		var d := offset.length()
		residents[i].gaze_at(Vector2(offset.x*.53,-offset.y*.32)*(1.0-smoothstep(1.8,4.9,d)))
		if d<closest and near_index<0:
			near_friend = i
			closest = d
	if previous!=near_friend and near_friend>=0:
		if quest_state(near_friend)==2:
			residents[near_friend].cheer()
		else:
			residents[near_friend].greet()
	# Pip can glide over a resident without intersecting their head.
	_lift = 2.17*(1.0-smoothstep(.37,1.58,closest))


func _pose(dt: float) -> void:
	var time := 0.0 if reduced_motion else clock
	var momentum := _speed/SPEED
	var energy := minf(1,momentum.length())
	pilot.position = _ground(_position,1.36 + _lift + .085*sin(time*2.55))
	pilot.rotation.y = lerp_angle(pilot.rotation.y,momentum.x*.96,1.0-exp(-dt*9.0))
	_actor.aim = Vector2(momentum.x,-momentum.y)
	_actor.bank = momentum.x
	_actor.pose(time,energy,reduced_motion)
	_shadow.position = _ground(_position,.166)
	_circle.visible = flying and _goal.distance_to(_position)>.4
	_circle.position = _ground(_goal,.19)
	_circle.scale = Vector3.ONE*(1.0+.09*sin(time*7))
	for i in pads.size():
		var bob := .034*sin(3.2*time+i) if not reduced_motion else 0.0
		pads[i].scale = Vector3.ONE*((1.1 if i==near_index else 1.0)+bob)
	_wheel.rotation.z = time*.48
	_water.set_shader_parameter("elapsed",time)
	$Ferry.position = Vector3(0,-.54+.052*sin(1.8*time),11.35)
	$Ferry.rotation = Vector3(.02*sin(time),.11*sin(1.4*time),.027*sin(1.2*time))
	_troupe(time,dt)
	if _petals:
		_petals.set_shader_parameter("elapsed",time)
	guides.queue_redraw()


func _troupe(time: float, dt: float, discover := true) -> void:
	var follower := 0
	for i in butterflies.size():
		var bug := butterflies[i]
		if discover and not discoveries[i] and _position.distance_to(BLOOMS[i])<1.18:
			discoveries[i] = true
			friends += 1
		var anchor: Vector3
		if discoveries[i]:
			var a := TAU*follower/friends + .89*time
			var orbit := Vector2(cos(a)*1.6,sin(a)*1.39)
			anchor = _ground(_position+orbit,1.12+.21*sin(time*2+i))
			follower += 1
		else:
			anchor = _ground(BLOOMS[i],.83+.11*sin(time*3.3+i))
		bug.position = anchor if reduced_motion else bug.position.lerp(anchor,1.0-exp(-dt*6.3))
	_wing_mat.set_shader_parameter("elapsed",time)


func _process(dt: float) -> void:
	dt = minf(dt,.09)
	clock += dt
	_idle += dt
	_walk(dt)
	_pose(dt)


func marker(i: int) -> Vector2:
	return cam.unproject_position(_ground(GATES[i],.345))


func _hit(p: Vector2) -> int:
	if (near_index>=0 or near_friend>=0) and absf(p.x-BUTTON.x)<185 and absf(p.y-BUTTON.y)<48:
		return 6
	if p.y<132:
		return -1
	for i in GATES.size():
		if guides.show_sign(i):
			var d: Vector2 = p-guides.label_position(i)
			if absf(d.x)<103 and absf(d.y)<36:
				return i
		if p.distance_to(marker(i))<58:
			return i
	for i in RESIDENTS.size():
		if p.distance_to(friend_marker(i))<57:
			return 7+i
		if guides.show_alert(i) and p.distance_to(guides.alert_position(i))<36:
			return 7+i
	# A child can point straight at a house or jetty as well as the nameplate.
	for i in BUILDINGS.size():
		var centre: Vector2 = cam.unproject_position(BUILDINGS[i])
		var radius := 1.61*absf(cam.unproject_position(BUILDINGS[i]+Vector3.RIGHT).x-centre.x)
		if centre.distance_to(p)<radius:
			return i
	return -1


func _cancel() -> void:
	_finger = NONE
	_dragging = false
	_pressed = -1
	_keys.clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()
		flying = false
		target_index = -1
		_speed = Vector2.ZERO


func _held(letter: int, arrow: int) -> bool:
	return _keys.has(letter) or _keys.has(arrow)


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.echo:
			return
		var k: int = event.keycode
		if k in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_A,KEY_D,KEY_W,KEY_S]:
			if event.pressed:
				_keys[k] = true
			else:
				_keys.erase(k)
		elif event.pressed and k in [KEY_ENTER,KEY_SPACE,KEY_E]:
			activate()
		elif event.pressed and k == KEY_C:
			customize_requested.emit()
		elif event.pressed and k>=KEY_1 and k<=KEY_6:
			_focus(k-KEY_1)
		elif event.pressed and k>=KEY_7 and k<=KEY_9:
			_approach_friend(k-KEY_7)
		return
	if event is InputEventScreenTouch:
		_pointer(event.index,event.position,event.pressed,event.canceled)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		_pointer(MOUSE,event.position,event.pressed,false)
	elif event is InputEventScreenDrag and event.index==_finger:
		_motion(event.position)
	elif event is InputEventMouseMotion and _finger==MOUSE:
		_motion(event.position)


func _motion(p: Vector2) -> void:
	_cursor = p
	if p.distance_to(_down)>16:
		_dragging = true


func _pointer(finger: int, p: Vector2, down: bool, cancelled: bool) -> void:
	if down and not cancelled:
		if _finger!=NONE or p.y<132:
			return
		_finger = finger
		_pressed = _hit(p)
		_cursor = p
		_down = p
	elif finger==_finger:
		if cancelled or _dragging:
			flying = false
			_speed = Vector2.ZERO
			target_index = -1
		elif _pressed==6 and _hit(p)==6:
			activate()
		elif _pressed>=0 and _pressed<6 and _hit(p)==_pressed:
			_focus(_pressed)
		elif _pressed>=7 and _pressed<=9 and _hit(p)==_pressed:
			_approach_friend(_pressed-7)
		elif _pressed<0 and p.y>=132:
			_goal = _destination(p)
			target_index = -1
			flying = true
		_dragging = false
		_finger = NONE
		_pressed = -1
	else:
		return
	get_viewport().set_input_as_handled()
