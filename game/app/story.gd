extends Node3D
## Two short real-time scenes. The first crossing leads to the village.
## Each completed activity sends its own lantern up over the water.
const Actor = preload("res://world/firefly_actor.gd")
const Dress = preload("res://app/wardrobe.gd")
const Toy = preload("res://world/toys.gd")
const Pip = preload("res://models/firefly.glb")
const Ferry = preload("res://models/jade.glb")
const TINT = ["#52f3dc","#ff93af","#a6a5ff","#8bed72","#ffba4d","#56cdff"]
signal finished
var earned := -1
var look := 0
var t := 0.0
var hero: Node3D
var boat: Node3D
var lanterns: Array[Node3D]=[]
var sparks: Array[Node3D]=[]
var actor := Actor.new()
var done := false
@onready var camera: Camera3D = $Bay/Camera


func _ready() -> void:
	hero=Pip.instantiate()
	add_child(hero)
	Dress.dress(hero,look)
	actor.setup(hero)
	boat=Ferry.instantiate()
	add_child(boat)
	for i in (1 if earned<0 else 6):
		var lamp := Node3D.new()
		add_child(lamp)
		lanterns.append(lamp)
		var tint: String = TINT[i] if earned<0 or i!=earned else "#fff094"
		Toy.ball(lamp,Vector3.ZERO,Vector3(0.44,0.54,0.44),tint)
		for side in [-1,1]:
			Toy.ball(lamp,Vector3(0,side*0.46,0),Vector3(0.31,0.1,0.31),"#ae4e20")
		Toy.piece(lamp,"star",Vector3(0,0,0.437),0.22,"#fff2bc")
		Toy.ball(lamp,Vector3(0,-0.68,0),Vector3(0.06,0.17,0.06),"#ff8d28")
	for i in 20:
		sparks.append(Toy.piece(self,"star",Vector3.ZERO,0.084,"#ffdd6d" if i%2 else "#fff7d5"))
	_process(0)


func _process(dt: float) -> void:
	if done:
		return
	t+=dt
	var first := earned<0
	var u := clampf(t/(5.25 if first else 3.6),0,1)
	var glide := smoothstep(0,1,u)
	var jump := smoothstep(0.28,0.85,u)
	var look_at_point := Vector3(0,1.5,0)
	if first:
		boat.position = Vector3(lerpf(-6.3,1.2,glide),0.07*sin(t*3),2.8-1.8*glide)
		boat.rotation = Vector3(0.04*sin(t*2),-0.21,-0.035*cos(t*2))
		hero.position=boat.position+Vector3(0,1.49,0)
		hero.position=hero.position.lerp(Vector3(1.7,2.3,4.6),jump)+Vector3(0,1.65*sin(PI*jump),0)
		hero.scale=Vector3.ONE*(1.3+0.5*jump)
		lanterns[0].position=Vector3(2.15-3.21*glide,1.9+0.42*sin(t*2)+jump,1.3+1.7*glide)
		camera.position=Vector3(-4+5.8*glide,4.23+1.27*glide,11.2+0.46*sin(u*PI))
		look_at_point = hero.position.lerp(lerp(boat.position,lanterns[0].position,0.57),0.25)
		actor.bank=sin(t*1.39)*0.71
		actor.aim=Vector2(1.0-2*glide,0.15)
	else:
		boat.position=Vector3(0,0.06*sin(t*3.5),1.4)
		hero.position=Vector3(0,1.3+1.4*sin(PI*glide)+glide,1.6)
		hero.scale=Vector3.ONE*1.75
		hero.rotation.y=TAU*smoothstep(0.07,0.48,u)
		camera.position=Vector3(2.1-4.2*glide,4.9+1.1*glide,10+4.5*glide)
		look_at_point.y=hero.position.y
		for i in lanterns.size():
			var k := (i+6-earned)%6
			var x := [1,-1,2,-2,3,-3][k] as int
			var lift := smoothstep(k*0.065,0.78+k*0.04,u)
			lanterns[i].position=Vector3(x*1.72,lerpf(-1.4,4.2-absf(x)*0.42,lift)+0.19*sin(i+t*3),0.2+0.34*cos(i+t))
			lanterns[i].rotation.z=0.14*sin(i+t)
			lanterns[i].scale=Vector3.ONE*lift*(1.35 if k==0 else 0.85)
		actor.bank=0.42*sin(t*3)
		actor.aim=Vector2(sin(t*3),0.6)
	camera.look_at(look_at_point)
	actor.pose(t,0.25+0.75*smoothstep(0.3,0.65,u),false)
	for i in sparks.size():
		var f := fposmod(t*0.65+i*0.115,1.0)
		var a := i*2.39+t*0.6
		var spark := sparks[i]
		spark.position=hero.position+Vector3(cos(a)*(0.91+1.52*f),1.65*f-0.79,sin(a)*1.19)
		spark.rotation.z=a
		spark.scale=Vector3.ONE*0.085*sin(PI*f)
	if u>=1:
		done=true
		finished.emit()
