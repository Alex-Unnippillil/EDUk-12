extends Node3D
## 3D set. Instantiate the cast once and move it in world space throughout the game.

const Actor = preload("res://world/firefly_actor.gd")
const MODELS = [preload("res://models/jade.glb"), preload("res://models/coral.glb")]
const FRIEND = preload("res://models/firefly.glb")
const DOCK = [Vector3(-3.36, 0, 3.7), Vector3(3.36, 0, 3.7)]
const CAMERA_HOME = Vector3(0, 10.7, 17.320508)
const CHARCOAL = Color("#062836")
const CREAM = Color("#fff2c0")
const LIT = Color("#ffbb28")
const WAKE = Color("#82f5ed")

@onready var camera: Camera3D = $Camera
var boats: Array[Node3D] = []
var insects: Array[Node3D] = []
var wings: Array[Array] = []
var actors: Array[Actor] = []
var _shadows: Array[MeshInstance3D] = []
var _queue: Array[int] = []
var _seated: Array[Array] = [[], []]
var _impact: Array[float] = [-10.0, -10.0]
var _motion_until: Array[float] = []
var _start: Array[Vector3] = []
var _round := ""
var _stage := -1
var _total := 0
var _last_finished := false
var _last_grab := -1
var _reduced := false
var ripples: Array[MeshInstance3D] = []
var ports: Array[Array] = [[], []]
var dark: StandardMaterial3D
var light: StandardMaterial3D


func _ready() -> void:
	dark = _flat(CHARCOAL)
	light = _flat(LIT)
	var rim := _flat(CREAM)
	var foam := _flat(WAKE)
	var shadow := _flat(Color("#063141"))
	for side in 2:
		var boat := MODELS[side].instantiate() as Node3D
		add_child(boat)
		boat.position = DOCK[side]
		boats.append(boat)
		# Flattened contact shadow and wake instead of realtime shadow maps.
		_disk(boat, Vector3(0,0.04,0), 2.85, 0.95, shadow)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.974
		ring.outer_radius = 1
		ring.rings = 48
		ring.ring_segments = 5
		var wake := _mesh(boat, ring, foam)
		wake.position.y = 0.055
		ripples.append(wake)
		for i in 9:
			var port := _coin(boat, 0.207, rim)
			var fill := _coin(port, 0.166, dark)
			fill.position.y = 0.03
			ports[side].append(port)
	for i in 10:
		var insect := FRIEND.instantiate() as Node3D
		add_child(insect)
		insects.append(insect)
		var actor := Actor.new()
		actor.setup(insect)
		actors.append(actor)
		wings.append(actor.wings)
		_motion_until.append(-10.0)
		_start.append(Vector3.ZERO)
		insect.hide()


func _flat(colour: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = colour
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


func _mesh(parent: Node3D, shape: Mesh, mat: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = shape
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node


func _coin(parent: Node3D, radius: float, mat: Material) -> MeshInstance3D:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = 20
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius
	cylinder.height = 0.05
	return _mesh(parent, cylinder, mat)


func _disk(parent: Node3D, point: Vector3, w: float, d: float, mat: Material) -> void:
	var disk := _coin(parent, 1, mat)
	disk.position = point
	disk.scale = Vector3(w, 0.1, d)
	_shadows.append(disk)


func waiting(i: int, n: int, time: float) -> Vector3:
	var x := (i - (n - 1) * 0.5) * minf(2.2, 14.2 / n)
	var lift := 0.0 if _reduced else 0.059 * sin(time * 2.8 + i)
	var point := Vector3(x, 1.55 + lift, 0.45)
	# The touch target follows each visible firefly as the line recentres.
	if n == _queue.size() and i >= 0 and i < n:
		return _compensate(_queue[i], point, time)
	return point


# Keep the same passenger on the same boat even if the waiting line changes.
# The authored flight also keeps working when several taps land in one frame.
func _sync_slots(view) -> void:
	var game = view.game
	if _stage != game.index or _round != game.round_id or _last_finished != view.finished or _total != game.total:
		_stage = game.index
		_total = game.total
		_round = game.round_id
		_last_finished = view.finished
		_queue.clear()
		for side in 2:
			_seated[side].clear()
			_impact[side] = -10.0
		for slot in game.total:
			_queue.append(slot)
			_motion_until[slot] = -10.0
		_last_grab = -1
	var changed := false
	for side in 2:
		while _seated[side].size() > game.counts[side]:
			_queue.push_front(_seated[side].pop_back())
			_impact[side] = view.clock
			changed = true
	for side in 2:
		while _seated[side].size() < game.counts[side]:
			var from := clampi(_last_grab, 0, _queue.size() - 1)
			_seated[side].append(_queue.pop_at(from))
			_last_grab = -1
			_impact[side] = view.clock + view.flight
			changed = true
	if changed or (_last_grab >= 0 and view.grab < 0):
		for slot in game.total:
			if insects[slot].visible:
				_start[slot] = insects[slot].position
				_motion_until[slot] = view.clock + 0.22
	_last_grab = view.grab


func _compensate(slot: int, target: Vector3, time: float) -> Vector3:
	if _reduced or time >= _motion_until[slot]:
		return target
	var progress := smoothstep(0.0, 0.22, 0.22 + time - _motion_until[slot])
	return _start[slot].lerp(target, progress)


func place_cast(view) -> void:
	var game = view.game
	var time: float = view.clock
	_reduced = view.reduced_motion
	_sync_slots(view)
	var cross := 0.0 if _reduced else smoothstep(0.15, view.CROSSING - 0.14, view.travel)
	var glide := sin(PI * cross)
	camera.position = CAMERA_HOME + Vector3(0, -0.46, -1.35) * glide
	for insect in insects:
		insect.visible = false
	if view.finished:
		for boat in boats:
			boat.visible = false
		_fly(0, Vector3(0, 1.55, 0.5), 2.25, time, 0, 1.0)
		return
	for i in game.remaining:
		var slot := _queue[i]
		var p := waiting(i, game.remaining, time)
		var bank := 0.0
		var energy := 0.13
		if view.grab == i:
			p = camera.project_position(view.cursor - Vector2(0, 40), 14.4)
			bank = clampf(p.x * 0.18, -0.72, 0.72)
			energy = 0.68
			_motion_until[slot] = -10.0
		elif view.grab >= 0:
			bank = clampf((view.cursor.x - 640) / 640.0, -1.0, 1.0) * 0.38
		_fly(slot, p, minf(1.25, 9.2 / game.remaining), time, 0, energy, bank)
	for side in 2:
		var boat := boats[side]
		var direction := 1.0 if side == 0 else -1.0
		var n: int = game.counts[side]
		var target: int = game.targets[side]
		var age := maxf(0.0, time - _impact[side])
		# Damped contact impulse starts when feet touch the seat, not at launch.
		var recoil := 0.0 if _reduced else sin(age * 17.0) * exp(-5.3 * age)
		var bob := 0.0 if _reduced else 0.022 * sin(time * 2.2 + side * 2)
		var roll := 0.0 if _reduced else 0.009 * sin(time * 1.7 + side)
		var yaw := direction * 0.65 * glide
		boat.visible = true
		boat.position = DOCK[side] + Vector3(direction * 0.21 * glide, bob - recoil * 0.104, -9.8 * cross)
		boat.rotation = Vector3(0.028 * recoil, yaw, roll - 0.021 * recoil + direction * glide * 0.023)
		# Waterline geometry stays flat while the hull rocks.
		var wake := ripples[side]
		wake.position.y = 0.055 - boat.position.y
		wake.global_rotation = Vector3(0, yaw, 0)
		_shadows[side].position.y = 0.04 - boat.position.y
		_shadows[side].global_rotation = Vector3(0, yaw, 0)
		for i in 9:
			var port: MeshInstance3D = ports[side][i]
			port.visible = i < target
			if not port.visible:
				continue
			var x := (i - (target - 1) * 0.5) * minf(0.59, 3.72 / target)
			port.position = Vector3(x, 0.38, 0.84 * sqrt(1.0 - pow(absf(x) / 2.64, 4)) + 0.024)
			port.rotation.x = 1.34
			var pop := recoil * 0.16 if i == n - 1 else 0.0
			port.scale = Vector3.ONE * minf(1, 8.0/target) * (1.0 + pop)
			port.get_child(0).material_override = light if i < n else dark
		var cue: bool = view.hint > 0 or view.idle > 5 or game.remaining == 0
		var open_choice: bool = game.open_split and game.remaining > 0 and view.hint <= 0
		var show_hint: bool = view._overloaded(side) or open_choice or game.hint_side() == side
		var pulse: bool = view.grab >= 0 or (cue and show_hint)
		var spread := 0.5 if _reduced else 0.5 + 0.5 * sin(time * 4)
		wake.visible = cross > 0 or (not game.solved() and pulse)
		wake.scale = Vector3(3.06 + 0.14*spread, 0.75, 1.09 + 0.20*spread)
		var step := minf(1.16, 4.1 / maxf(1, n-1))
		for i in n:
			var slot: int = _seated[side][i]
			var seat := boat.to_global(Vector3((i - (n-1)*0.5)*step, 1.36, 0))
			var size := minf(0.89, step*0.85)
			var bank := -direction * glide * 0.44
			var energy := 0.14 + 0.86 * smoothstep(0.0, 0.32, view.travel)
			var flying: bool = view.flight > 0 and side == view.landing and i == n - 1
			if flying and not _reduced:
				var t: float = 1.0 - view.flight / view.FLIGHT
				var path := smoothstep(0.0, 1.0, t)
				var arc := sin(PI * t)
				bank = signf(seat.x - view.origin.x) * sin(TAU * t) * 0.9
				seat = view.origin.lerp(seat, path) + Vector3.UP * 0.71 * arc * arc
				size = lerpf(minf(1.25, 9.2 / (game.remaining + 1)), size, path)
				energy = 0.24 + 0.72 * arc
			else:
				seat = _compensate(slot, seat, time)
				energy = maxf(energy, 0.55 * absf(recoil))
			_fly(slot, seat, size, time, yaw, energy, bank, not flying)


func _fly(slot: int, point: Vector3, size: float, time: float, yaw: float = 0,
		energy: float = 0.0, bank: float = 0.0, grounded: bool = false) -> void:
	var insect := insects[slot]
	var actor := actors[slot]
	insect.visible = true
	insect.position = point
	insect.scale = Vector3.ONE * size
	insect.rotation.y = yaw
	actor.grounded = grounded
	actor.bank = bank
	actor.aim = Vector2(clampf(bank - point.x * 0.07, -1.0, 1.0), 0.2 if grounded else -0.2)
	actor.pose(time + slot * 0.847, energy, _reduced)
