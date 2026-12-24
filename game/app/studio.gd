extends Node3D
## The selected look is staged on a magnified actor. Six actors on small plinths
## preview the same accessory meshes that travel with Pip in the village.
const Dress = preload("res://app/wardrobe.gd")
const Toy = preload("res://world/toys.gd")
const Actor = preload("res://world/firefly_actor.gd")
const Pip = preload("res://models/firefly.glb")
const PREVIEW := Vector2(348,343)
const SAVE := Vector2(925,630)
var look := 0
var colour := 0
var reduced_motion := false
var timer := 0.0
var flip := 0.0
var cast := []
var figures: Array[Node3D] = []
var rims := []
@onready var cam: Camera3D = $Bay/Camera


static func spot(i: int) -> Vector2:
	return Vector2(690+(i%3)*200,221+floori(i/3.0)*180)


static func chip(i: int) -> Vector2:
	return Vector2(690+i*100,534)


func _ready() -> void:
	$Bay/Habitat.reduced_motion = reduced_motion
	for i in 7:
		var centre := PREVIEW if i==6 else spot(i)
		var base := Toy.panel(self,cam,centre,14)
		var r := 189.0 if i==6 else 79.0
		if i<6:
			rims.append(Toy.piece(base,"circle",Vector3(0,0,-95),r+9.0,Toy.GOLD))
			Toy.piece(base,"circle",Vector3(0,0,-83),r,"#105668")
		else:
			Toy.ball(base,Vector3(0,-157,-8),Vector3(186,31,66),"#b75e26")
			Toy.ball(base,Vector3(0,-143,-10),Vector3(181,28,78),"#82cb56")
		var figure := Pip.instantiate()
		base.add_child(figure)
		figure.scale=Vector3.ONE*(224.0 if i==6 else 76.0)
		var actor := Actor.new()
		actor.setup(figure)
		cast.append(actor)
		figures.append(figure)
	refresh()
	_process(0)


func refresh() -> void:
	Dress.colour=colour
	for i in figures.size():
		Dress.dress(figures[i],look if i==6 else i)
		if i<6:
			rims[i].visible = i==look
	flip = 0.52 if not reduced_motion else 0.0


func _process(dt: float) -> void:
	timer+=dt
	flip=maxf(0,flip-dt)
	for i in figures.size():
		var spin := TAU*smoothstep(0,0.52,flip) if i==6 else 0.0
		var yaw := 0.18*sin(timer*1.5) if i==6 and not reduced_motion else 0.0
		figures[i].rotation = Vector3(0.31,yaw+spin,0)
		cast[i].pose(timer+i*0.83,0.94 if i==look or flip>0 and i==6 else 0.13,reduced_motion)
