extends Node3D
## Touchable toy dioramas in the 3D bay.
const Toys = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const PIP = preload("res://models/firefly.glb")
const JADE = preload("res://models/jade.glb")
const CENTRES = [Vector2(145,338),Vector2(343,306),Vector2(541,286),Vector2(739,286),Vector2(937,306),Vector2(1135,338)]
const Dress = preload("res://app/wardrobe.gd")
var look := 0
var islands: Array[Node3D] = []
var reduced_motion := false
var actor := Actor.new()
var timer := 0.0
var selected := -1
var buds: Array[Node3D] = []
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
		Toys.ball(group,Vector3(0,-35,0),Vector3(123,34,57),"#d68052")
		Toys.ball(group,Vector3(0,-25,0),Vector3(126,29,64),"#a1dc63")
		for j in range(5):
			var x := -83+j*42
			Toys.ball(group,Vector3(x,-34+absf(x)*0.06,46),Vector3(22,11,14),"#66b674")
		for side in [-1,1]:
			var stem := Toys.piece(group,"leaf",Vector3(side*92,-3,-14),23,"#1b8265")
			stem.rotation.z = -side*0.42
			var sprig := Node3D.new()
			group.add_child(sprig)
			sprig.position=Vector3(side*97,-15,33)
			var petal: String = ["#ffd87c","#ffc0ca","#efbaff"][i%3] if side==1 else "#fff4d1"
			Toys.piece(sprig,"flower",Vector3(0,14,0),17,petal)
			Toys.ball(sprig,Vector3(0,14,4),Vector3.ONE*6,Toys.GOLD)
			buds.append(sprig)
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
				Dress.dress(pilot,look)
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
			4:
				for j in 2:
					var step := Vector3(j*83-40,23+j*20,j*31)
					Toys.piece(group,"square",step,64,"#ff6b5d" if j==0 else "#35bead",0.42)
					preload("res://literacy/letter_tiles.gd").make(group,"A" if j==0 else "a",step+Vector3(0,7,22),0.79,Toys.PALE)
			5:
				for j in 10:
					var angle := TAU*j/10
					var petal := Toys.piece(group,"triangle",Vector3(sin(angle),cos(angle),0)*71+Vector3(0,59,0),18,"#ffb125")
					petal.rotation.z=-angle
				Toys.piece(group,"circle",Vector3(0,59,16),56,"#ffcd25")
				for side in [-1,1]:
					Toys.ball(group,Vector3(18*side,62,32),Vector3(6,9,5),Toys.DARK)
					Toys.ball(group,Vector3(30*side,47,32),Vector3(10,6,3),"#ff8068")
				for j in 7:
					Toys.ball(group,Vector3((j-3)*3,42+0.55*(j-3)*(j-3),32),Vector3.ONE*3,Toys.DARK)
	_process(0.0)


func _process(dt: float) -> void:
	timer += dt
	for i in CENTRES.size():
		var wave := 0.0 if reduced_motion else sin(timer*1.93+i)
		islands[i].position=cam.project_position(CENTRES[i]+Vector2(0,5*wave),14.9)
		islands[i].rotation.y = 0.032*wave
		buds[2*i].rotation.z=0.25+0.24*wave
		buds[2*i+1].rotation.z=-0.25+0.18*wave
		var s := 14.9 * 2.0*tan(deg_to_rad(cam.fov*0.5))/720
		islands[i].scale = Vector3.ONE*s*(0.62 if selected==i else 0.71)
	var lift := 0.0 if reduced_motion else sin(timer*2.6)
	pilot.position = Vector3(0,64+6*lift,10)
	pilot.rotation.x=0.3
	actor.pose(timer,0.94 if selected==0 else 0.18,reduced_motion)
	for j in trail.size():
		trail[j].position.y = j*36 if reduced_motion else j*36+5*maxf(0,sin(timer*3.1-j*1.3))
