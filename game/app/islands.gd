extends Node3D
## Touchable toy dioramas in the 3D bay.
const Toys = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const PIP = preload("res://models/firefly.glb")
const JADE = preload("res://models/jade.glb")
const CENTRES = [Vector2(211,383),Vector2(497,349),Vector2(783,349),Vector2(1069,383)]
var islands: Array[Node3D] = []
var reduced_motion := false
var actor := Actor.new()
var timer := 0.0
var selected := -1
var pilot: Node3D
var boat: Node3D
var reward := -1
var trail: Array[Node3D] = []
@onready var cam: Camera3D = $Bay/Camera


func _ready() -> void:
	$Bay/Habitat.reduced_motion = reduced_motion
	for i in CENTRES.size():
		var group := Toys.panel(self,cam,CENTRES[i],14.9)
		islands.append(group)
		# Little mossy floating islands have solid rounded silhouettes from any angle.
		Toys.ball(group,Vector3(0,-43,-5),Vector3(125,38,48),"#14525a")
		Toys.ball(group,Vector3(0,-35,0),Vector3(123,34,57),"#b65d34")
		Toys.ball(group,Vector3(0,-25,0),Vector3(126,29,64),"#86c84a")
		for j in range(5):
			var x := -83+j*42
			Toys.ball(group,Vector3(x,-34+absf(x)*0.06,46),Vector3(22,11,14),"#51993f")
		for side in [-1,1]:
			var stem := Toys.piece(group,"leaf",Vector3(side*92,-3,-14),23,"#1b8265")
			stem.rotation.z = -side*0.42
			Toys.piece(group,"flower",Vector3(side*98,-13,30),12, "#ffca4f" if side==1 else "#fff4d1")
		match i:
			0:
				boat = JADE.instantiate()
				group.add_child(boat)
				boat.scale=Vector3.ONE*36
				boat.position=Vector3(0,-14,12)
				boat.rotation.x=0.36
				pilot=PIP.instantiate()
				group.add_child(pilot)
				pilot.scale=Vector3.ONE*86
				actor.setup(pilot)
			1:
				for j in 3:
					var shape := "star" if j!=1 else "flower"
					var token := Toys.piece(group,shape,Vector3(-65+j*65,44 if j==1 else 20,23),53 if j==1 else 42)
					token.rotation.z=0.14*(j-1)
					if j==1:
						Toys.ball(group,Vector3(0,44,36),Vector3(14,14,9),Toys.GOLD)
			2:
				Toys.piece(group,"square",Vector3(0,31,6),59,"#ffcb64",0.72)
				Toys.piece(group,"triangle",Vector3(0,96,20),76,"#ff664b",0.48)
				Toys.piece(group,"brick",Vector3(-18,9,36),29,"#7f3929").rotation.z=PI/2
				Toys.piece(group,"circle",Vector3(23,41,35),19,Toys.DARK)
				Toys.piece(group,"circle",Vector3(23,41,40),14,"#86efe8")
			3:
				for j in 3:
					var group_pad := Node3D.new()
					group.add_child(group_pad)
					group_pad.position = Vector3(-65+j*60, j*36,0)
					trail.append(group_pad)
					Toys.ball(group_pad,Vector3.ZERO,Vector3(46,16,40),"#16b78e")
					if j < 2:
						var arrow := Toys.piece(group_pad,"triangle",Vector3(0,6,25),17,Toys.PALE)
						arrow.rotation.z=-0.98
					else:
						Toys.piece(group_pad,"flower",Vector3(0,28,26),42)
						Toys.ball(group_pad,Vector3(0,28,37),Vector3(13,13,10),Toys.GOLD)
	_process(0.0)


func _process(dt: float) -> void:
	timer += dt
	for i in 4:
		var wave := 0.0 if reduced_motion else sin(timer*1.93+i)
		islands[i].position=cam.project_position(CENTRES[i]+Vector2(0,5*wave),14.9)
		islands[i].rotation.y = 0.032*wave
		var s := 14.9 * 2.0*tan(deg_to_rad(cam.fov*0.5))/720
		islands[i].scale = Vector3.ONE*s*(0.93 if selected==i else 1.0)
	var lift := 0.0 if reduced_motion else sin(timer*2.6)
	pilot.position = Vector3(0,64+6*lift,10)
	pilot.rotation.x=0.3
	actor.pose(timer,0.55 if selected==0 else 0.18,reduced_motion)
	for j in trail.size():
		trail[j].position.y = j*36 if reduced_motion else j*36+5*maxf(0,sin(timer*3.1-j*1.3))
