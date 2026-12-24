extends Node3D
## A playable directory, then the same cast reunited on the water.
const Guide = preload("res://festival/festival.gd")
const Toy = preload("res://world/toys.gd")
const Friend = preload("res://village/friend.gd")
const Dress = preload("res://app/wardrobe.gd")
const Actor = preload("res://world/firefly_actor.gd")
var chapters: Array
var look:=0
var sound:=true
var reduced_motion:=false
var celebrating:=false
var clock:=0.0
var cast:Array[Friend]=[]
var floats:Array[Node3D]=[]
var lights:Array[Node3D]=[]
var sparks:Array[Node3D]=[]
var pilot:=Actor.new()
@onready var cam:Camera3D=$Bay/Camera


func _ready() -> void:
	$Bay/Habitat.reduced_motion=reduced_motion
	$Pip.visible=celebrating
	if celebrating:
		Dress.dress($Pip,look)
		pilot.setup($Pip)
		$Pip.scale=Vector3.ONE*1.22
		for i in 36:
			sparks.append(Toy.piece(self,"star",Vector3.ZERO,.08,Guide.TINT[i%6] if i%3 else Toy.GOLD))
	for i in 6:
		var island:Node3D
		if celebrating:
			island=Node3D.new()
			add_child(island)
			floats.append(island)
		else:
			island=Toy.panel(self,cam,Guide.portrait(i),14)
			island.scale*=65.0
			island.translate_object_local(Vector3(0,-.94,0))
		Toy.ball(island,Vector3(0,-.16,0),Vector3(1.32,.32,.81),"#a64327")
		Toy.ball(island,Vector3(0,-.043,0),Vector3(1.33,.24,.84),Guide.TINT[i])
		Toy.ball(island,Vector3(0,.13,.11),Vector3(.76,.089,.54),"#59435d")
		for side in [-1,1]:
			var pos:=Vector3(side*.994,.146,.56)
			Toy.piece(island,"flower",pos,.165,"#fff6ce")
			Toy.ball(island,pos+Vector3(0,0,.045),Vector3.ONE*.072,Toy.GOLD)
		var actor:=Friend.new()
		actor.kind=i+3
		actor.reduced_motion=reduced_motion
		actor.position.y=.194
		actor.rotation.y=.14*(1-i%3)
		island.add_child(actor)
		cast.append(actor)
		if celebrating:
			lights.append(Guide.lantern(self,i,true))
		elif chapters[i]==4:
			var prize:=Guide.lantern(island,i,true)
			prize.position=Vector3(1.21,1.43,.21)
		if i==0 or chapters[i] in [1,2,3]:
			actor.greet()
	_process(0)


func _process(dt:float) -> void:
	var last:=clock
	clock+=dt
	if not celebrating:
		if not reduced_motion and int(last/1.85)!=int(clock/1.85):
			cast[int(clock/1.85)%6].greet()
		return
	if sound and last<.4 and clock>=.4:
		$Voice.stream=preload("res://audio/parade.wav")
		$Voice.play()
	var t:=0.0 if reduced_motion else clock
	var sail:=1.0 if reduced_motion else smoothstep(0,4.63,t)
	cam.position=Vector3(1.05*sin(.49*t),6.43-1.68*sail,18.19+1.46*sail)
	cam.look_at(Vector3(0,2.22+.3*sail,0))
	var pass_by:=1.0 if reduced_motion else smoothstep(0,5.96,t)
	$Pip.position=Vector3(-6.58+6.58*pass_by,3.19+.91*sin(PI*pass_by)+.16*sin(2.79*t),2.18)
	$Pip.rotation.y=.27+.42*sin(1.6*t)
	pilot.pose(t,.9,reduced_motion)
	for i in 6:
		var x:float=(i-2.5)*2.61
		var start:=.38*i
		var u:=1.0 if reduced_motion else smoothstep(start,start+2.92,t)
		floats[i].position=Vector3(x+(1-u)*1.36,.32+.073*sin(2.57*t+i),1.29-.29*absf(x)-5.6*(1-u))
		var actor:=cast[i]
		actor.rotation.y=-x*.05+.21*sin(t*2+i)
		actor.dancing=sail
		actor.gaze_at(Vector2(.6*sin(t+i),sail))
		if last<start+2.5 and clock>=start+2.5:
			actor.cheer()
		var launch:=1.0 if reduced_motion else smoothstep(1.34+start,4.1+start,t)
		var home:=floats[i].position+Vector3(-.91,1.16,.57)
		var sky:=Vector3(x*1.103,4.33+.21*sin(t*2+i),-.73+.217*cos(t+i))
		lights[i].position=home.lerp(sky,launch)
		lights[i].rotation.y=.37*sin(t*3+i)
	for i in sparks.size():
		var u:=fposmod(.327*t+i*.199,1.0)
		sparks[i].position=Vector3(7.9*sin(i*2.32+t*.16),.98+u*5.1,1.63*cos(i*1.2))
		sparks[i].scale=Vector3.ONE*maxf(.002,.1*sin(u*PI))
		sparks[i].rotation.z=t+i
