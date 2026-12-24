extends Node3D
## One toy bench, two activities. A round is a repeating sequence or a layered model.
signal round_completed(index: int)
signal finished
signal placed

const Toys = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const PIP = preload("res://models/firefly.glb")
const PACKS = ["res://content/patterns.json","res://content/shapes.json"]
const TRAY := Vector2(640,568)
const BOARD := Vector2(640,320)
const NEUTRAL := "#265369"
var shapes := false
var start_index := 0
var reduced_motion := false
var index := 0
var step := 0
var rows: Array
var row: Dictionary
var actor := Actor.new()
var companion: Node3D
var bench: Node3D
var tiles: Array[Node3D] = []
var sockets: Array[Node3D] = []
var tokens: Array[Node3D] = []
var tiles_data: Array = []
var holes: Array = []
var elapsed := 0.0
var idle := 0.0
var helpful := 0.0
var salute := 0.0
var miss := 0.0
var missed_id := -1
var holding := -1
var finger := -99
var down := Vector2.ZERO
var cursor := Vector2.ZERO
var flying := 0.0
var flight_from := Vector3.ZERO
var flight_to := Vector3.ZERO
var phase := "play"
var board: Node3D
var active_ring: Node3D
@onready var camera: Camera3D = $Bay/Camera


func _ready() -> void:
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(PACKS[int(shapes)]))
	if not data is Dictionary or not valid(data,shapes):
		push_error("Invalid workshop pack")
		set_process(false)
		set_process_input(false)
		return
	rows = data.rounds
	index = clampi(start_index,0,rows.size()-1)
	$Bay/Habitat.reduced_motion = reduced_motion
	companion = PIP.instantiate()
	add_child(companion)
	actor.setup(companion)
	_open()


static func valid(pack: Dictionary, build: bool) -> bool:
	if pack.get("version") != 1 or not pack.get("rounds") is Array or pack.rounds.is_empty():
		return false
	var ids := {}
	for item in pack.rounds:
		if not item is Dictionary or not item.get("id") is String or ids.has(item.id):
			return false
		ids[item.id] = true
		if not item.get("choices") is Array or item.choices.size() not in [2,3,4]:
			return false
		for k in item.choices:
			if not k is String or not Toys.PALETTE.has(k) or item.choices.count(k) > 1:
				return false
		if build:
			if not item.get("picture") is String or item.picture.is_empty():
				return false
			if not item.get("tiles") is Array or item.tiles.is_empty():
				return false
			for tile in item.tiles:
				if not tile is Array or tile.size()!=5 or tile[0] not in item.choices:
					return false
				for n in range(1,5):
					if typeof(tile[n]) not in [TYPE_FLOAT,TYPE_INT]:
						return false
				if tile[3] <= 0 or tile[3] > 110 or absf(tile[1]) > 150 or absf(tile[2]) > 145:
					return false
		else:
			if not item.get("unit") is Array or item.unit.size() not in [2,3]:
				return false
			if not item.get("holes") is Array or item.holes.is_empty() or item.holes.size()>3:
				return false
			for k in item.unit:
				if not k is String or not Toys.PALETTE.has(k):
					return false
			for i in item.holes:
				if typeof(i) not in [TYPE_INT,TYPE_FLOAT] or int(i)!=i or i<0 or i>=6 or item.holes.count(i)>1:
					return false
				if item.unit[int(i)%item.unit.size()] not in item.choices:
					return false
	return true


func _open() -> void:
	if is_instance_valid(bench):
		bench.free()
	bench = Node3D.new()
	add_child(bench)
	tiles.clear()
	tokens.clear()
	sockets.clear()
	tiles_data.clear()
	holes.clear()
	row = rows[index]
	step = 0
	phase = "play"
	_cancel()
	helpful = 0
	idle = 0
	miss = 0
	salute = 0
	board = Toys.panel(bench,camera,BOARD,15.8)
	if shapes:
		tiles_data = row.tiles.duplicate(true)
		for i in tiles_data.size():
			holes.append(i)
		Toys.raft(board,Vector3(0,0,-32),540,344,"#6a321d")
		Toys.raft(board,Vector3(0,0,-22),519,323,"#134e59")
		for side in [-1,1]:
			for i in 3:
				Toys.piece(board,"star",Vector3(200*side,55*(i-1),-4),11,"#ffbf54")
	else:
		Toys.raft(board,Vector3(0,0,-14),963,184,"#b65d30")
		for i in 6:
			var x := (i-2.5)*151
			Toys.piece(board,"circle",Vector3(x,4,0),70,"#ffe3a0",0.17)
			tiles_data.append([row.unit[i%row.unit.size()],x,4,49,0])
		for hole in row.holes:
			holes.append(int(hole))
	for i in tiles_data.size():
		var info: Array = tiles_data[i]
		var at := _slot(i)
		var token := Toys.piece(board,info[0],at,info[3],_colour(i),0.17)
		token.rotation.z = deg_to_rad(info[4])
		if shapes and row.picture == "owl" and i in [3,4]:
			Toys.ball(token,Vector3(0,0,0.85),Vector3(0.46,0.46,1.3),Toys.DARK)
			Toys.ball(token,Vector3(-0.1,0.1,2.0),Vector3(0.13,0.13,0.22),"#fffeeb")
		tiles.append(token)
		var socket := Node3D.new()
		board.add_child(socket)
		socket.position = at
		socket.rotation.z = deg_to_rad(info[4])
		var shape: String = info[0] if shapes else "circle"
		var r: float = info[3] * 1.09
		Toys.piece(socket,shape,Vector3.ZERO,r,"#fff8ae",0.1)
		Toys.piece(socket,shape,Vector3(0,0,5),r*0.86,NEUTRAL,0.1)
		if not shapes:
			# Neutral marks keep empty sockets distinct from all possible answers.
			for dot in [-1,0,1]:
				Toys.ball(socket,Vector3(dot*15,0,11),Vector3(4.4,4.4,2.6),Toys.PALE)
		sockets.append(socket)
	for i in row.choices.size():
		var handle := Toys.panel(bench,camera,choice_position(i),13.8)
		Toys.piece(handle,"circle",Vector3(0,-9,-18),79,"#873f24",0.22)
		Toys.piece(handle,"circle",Vector3(0,0,-10),78,"#fec345",0.16)
		Toys.piece(handle,"circle",Vector3(0,0,0),69,"#fff2c4",0.15)
		Toys.piece(handle,row.choices[i],Vector3(0,0,14),48)
		tokens.append(handle)
	active_ring = Node3D.new()
	board.add_child(active_ring)
	_refresh()


func _colour(i: int) -> String:
	if shapes:
		if row.picture == "owl" and i in [3,4]:
			return "#fff3ce"
		if row.picture == "owl" and i==5:
			return "#ffc041"
		if row.picture == "rocket" and i==5:
			return "#ff7526"
		if row.picture == "train" and i>=2:
			return "#29657d"
	return ""


func _slot(i: int) -> Vector3:
	var tile: Array = tiles_data[i]
	return Vector3(tile[1],tile[2],12+16*i if shapes else 16)


func _refresh() -> void:
	for i in tiles.size():
		var p := holes.find(i)
		tiles[i].visible = p < 0 or p < step
		tiles[i].position = _slot(i)
		sockets[i].visible = p == step
		if not shapes and p>step:
			sockets[i].visible = true
			sockets[i].scale = Vector3.ONE * 0.77
	for child in active_ring.get_children():
		child.free()
	if step < holes.size():
		var i: int = holes[step]
		for k in 4:
			var angle := PI*0.5*k + PI*0.25
			var point: Vector3 = Vector3(cos(angle),sin(angle),0) * (tiles_data[i][3]+16.0)
			Toys.piece(active_ring,"star",point,8,"#fff6a9")
		active_ring.position = _slot(i) + Vector3(0,0,14)


func choice_position(i: int) -> Vector2:
	return TRAY + Vector2((i-(row.choices.size()-1)*0.5)*190,0)


func answer() -> int:
	return row.choices.find(tiles_data[holes[step]][0])


func undo() -> void:
	if phase != "play":
		return
	_cancel()
	if step>0:
		step -= 1
		idle = 0
		_refresh()


func request_hint() -> void:
	if phase == "play":
		helpful = 2.8


func _cancel() -> void:
	holding = -1
	finger = -99


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_cancel()


func _input(event: InputEvent) -> void:
	if phase!="play":
		return
	if event is InputEventScreenTouch:
		if event.canceled:
			if finger == event.index:
				_cancel()
		elif event.pressed:
			_press(event.position,event.index)
		else:
			_release(event.position,event.index)
	elif event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
		if event.pressed:
			_press(event.position,-1)
		else:
			_release(event.position,-1)
	elif (event is InputEventMouseMotion and finger==-1) or (event is InputEventScreenDrag and finger==event.index):
		cursor = event.position


func _press(p: Vector2,id: int) -> void:
	if finger!=-99:
		return
	for i in tokens.size():
		if p.distance_to(choice_position(i)) <= 86:
			holding = i
			finger = id
			cursor = p
			down = p
			return
	if p.distance_to(Vector2(145,536))<82:
		request_hint()


func _release(p: Vector2,id: int) -> void:
	if id!=finger or holding<0:
		return
	var i := holding
	_cancel()
	idle = 0
	var dest := camera.unproject_position(sockets[holes[step]].global_position)
	if down.distance_to(p)>68 and p.distance_to(dest)>135:
		return
	if i != answer():
		miss = 0.36
		missed_id = i
		request_hint()
		return
	helpful = 0
	placed.emit()
	phase = "place"
	flying = 0
	flight_from = board.to_local(camera.project_position(p,13.6))
	flight_to = _slot(holes[step])
	var piece: Node3D = tiles[holes[step]]
	piece.visible = true
	piece.position = flight_from
	active_ring.visible = false


func _process(dt: float) -> void:
	elapsed += dt
	idle += dt
	miss = maxf(0,miss-dt)
	helpful = maxf(0,helpful-dt)
	var wave := 0.0 if reduced_motion else sin(4*elapsed)
	if phase == "place":
		flying = minf(1, flying + dt / (0.08 if reduced_motion else 0.38))
		var p: Node3D = tiles[holes[step]]
		p.position = flight_from.lerp(flight_to, smoothstep(0,1,flying))
		if not reduced_motion:
			p.position.z += 54*sin(PI*flying)
			p.rotation.z = deg_to_rad(tiles_data[holes[step]][4])*flying
		if flying>=1:
			step+=1
			phase = "play"
			_refresh()
			idle=0
			active_ring.visible=true
			if step == holes.size():
				phase="cheer"
				round_completed.emit(index)
	elif phase=="cheer":
		salute+=dt
		if not reduced_motion:
			board.rotation.z = 0.03*sin(salute*7)
			for i in tiles.size():
				tiles[i].position.z = _slot(i).z + maxf(0,sin(salute*5.0 - 0.29*i))*16
		if salute >= (0.75 if reduced_motion else 1.7):
			if index+1>=rows.size():
				phase="end"
				finished.emit()
				return
			index+=1
			_open()
	var help := phase=="play" and (helpful>0 or idle>6.0)
	for i in tokens.size():
		var pos := choice_position(i)
		var on := help and i==answer()
		if i == holding:
			pos = cursor-Vector2(0,48)
		elif i==missed_id and miss>0 and not reduced_motion:
			pos.x += 11*sin(31*miss)
		elif on:
			pos.y -= 22+7*wave
		tokens[i].visible = phase=="play" or phase=="place"
		var d := 12.6 if holding==i else 13.8
		tokens[i].position = camera.project_position(pos,d)
		tokens[i].scale = Vector3.ONE * (2*d*tan(deg_to_rad(camera.fov/2))/720) * (1.13 if on else 1.0)
	if step<holes.size():
		sockets[holes[step]].scale = Vector3.ONE*(1+0.045*wave)
		if not reduced_motion:
			active_ring.rotation.z = elapsed*0.82
	companion.position = camera.project_position(Vector2(145,536+6*wave),13.25)
	companion.scale = Vector3.ONE*0.94
	companion.rotation.y = 0.3
	actor.aim = Vector2(0.5,0.3)
	actor.pose(elapsed,1.0 if phase=="cheer" else 0.12,reduced_motion)
