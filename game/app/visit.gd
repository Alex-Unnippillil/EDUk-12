extends Node3D
## Village portraits, the quest stage and the A–Z tray use real lit toys in the bay.
const Friend = preload("res://village/friend.gd")
const Toy = preload("res://world/toys.gd")
const Tile = preload("res://literacy/letter_tiles.gd")
const NAMES := Friend.NAMES
const GAMES := ["Carrot Patch","Honey Shelf","Duckling Rescue"]
const REQUESTS := [
	["Pick 4 carrots.", "Then tap the basket."],
	["Tap the honey jars", "from smallest to biggest."],
	["Tap the lily pads.", "Bring 3 ducklings home."]
]
const THANKS := [
	["Four carrots for Poppy!", "A berry heart for you."],
	["Maple’s shelf is ready!", "A honey star for you."],
	["All the ducklings are home!", "A pond flower for you."]
]
const TINT := ["#ff7896","#ffbf43","#64e1d3"]
const ICON := ["heart","star","flower"]
const START := Vector2(881,543)
const VOICE := Vector2(1114,543)
const PORTRAIT := Vector2(337,350)
const ABC := "ABCDEFGHIJKLMNOPQRSTUVWXYZ"
const BOOK := 0
const VISIT := 1
const TRAY := 2
var mode := BOOK
var kind := 0
var reward := false
var reduced_motion := false
var sound := true
var marks := [0,0,0]
var earned := 0
var order := ""
var cast := []
var charms := []
var time := 0.0
var wait_voice := 0.4
@onready var cam: Camera3D = $Bay/Camera


static func slot(i: int) -> Vector2:
	return Vector2(640+(i-1)*386,351)


static func key(i: int) -> Vector2:
	return Vector2(640+((i%9)-(3.5 if i>=18 else 4.0))*128,214+169*floori(i/9.0))


func _ready() -> void:
	$Bay/Habitat.reduced_motion=reduced_motion
	if mode==TRAY:
		for i in ABC.length():
			var row := order.find(ABC[i])
			var collected: bool = earned & (1<<row) != 0
			var p := Toy.panel(self,cam,key(i),14)
			var face: String = "#98edbf" if collected else ["#ffedc4","#ffe0e8","#ccefff"][i%3]
			Toy.raft(p,Vector3.ZERO,113,111,face)
			Tile.make(p,ABC[i],Vector3(0,5,10),0.79,"#153b59")
			if collected:
				Toy.piece(p,"star",Vector3(41,-34,26),23,"#a05317")
				Toy.piece(p,"star",Vector3(41,-33,32),19,Toy.GOLD)
		set_process(false)
		return
	if mode==BOOK:
		for i in 3:
			_friend(i,slot(i),113,marks[i]==2)
	else:
		_friend(kind,PORTRAIT,155,reward)
		if reward:
			cast[0].cheer()
		else:
			cast[0].greet()


func _friend(id: int,p: Vector2,size: float,won: bool) -> void:
	var bed := Toy.panel(self,cam,p,15)
	bed.scale*=size
	var y := -1.04
	# Moss cushions, soft contact shadows, little pairs of wildflowers.
	Toy.ball(bed,Vector3(0,y-0.24,0),Vector3(1.39,0.35,0.59),"#af562c")
	Toy.ball(bed,Vector3(0,y-0.12,0),Vector3(1.43,0.3,0.65),"#93d965")
	Toy.ball(bed,Vector3(0,y+0.127,0.35),Vector3(0.72,0.079,0.35),"#45995f")
	for side in [-1,1]:
		for j in 2:
			var pos := Vector3(side*(1.19-0.23*j),y+0.15-0.12*j,0.51)
			Toy.piece(bed,"leaf",pos+Vector3(-0.05*side,0.15,-0.13),0.25,"#279b76").rotation.z=0.6*side
			Toy.piece(bed,"flower",pos,0.19 if j==0 else 0.12,TINT[id] if j==0 else Toy.PALE)
			Toy.ball(bed,pos+Vector3(0,0,0.05),Vector3.ONE*0.065,Toy.GOLD)
	var actor := Friend.new()
	actor.kind=id
	actor.reduced_motion=reduced_motion
	actor.position=Vector3(0,y+0.14,0)
	actor.rotation.x=0.10
	actor.rotation.y=0.15 if mode==VISIT else (1-id)*0.10
	bed.add_child(actor)
	cast.append(actor)
	if won:
		var badge := Node3D.new()
		bed.add_child(badge)
		badge.position=Vector3(0.91,0.85,0.75)
		Toy.piece(badge,"circle",Vector3.ZERO,0.41,Toy.GOLD)
		Toy.piece(badge,"circle",Vector3(0,0,0.06),0.347,"#fff2c9")
		Toy.piece(badge,ICON[id],Vector3(0,0.02,0.14),0.27,TINT[id])
		charms.append(badge)


func speak() -> void:
	wait_voice=-1
	if mode!=VISIT:
		return
	if reward:
		cast[0].cheer()
	else:
		cast[0].greet()
	if sound:
		$Voice.stream=load("res://audio/%s%d.wav"%["thanks" if reward else "request",kind])
		$Voice.play()


func _process(dt: float) -> void:
	time+=dt
	if mode==VISIT and wait_voice>0:
		wait_voice-=dt
		if wait_voice<=0:
			speak()
	if reduced_motion:
		return
	for actor in cast:
		actor.gaze_at(Vector2(0.4*sin(time*1.6+actor.kind),0.22*cos(time*1.3)))
	for badge in charms:
		badge.rotation.y=sin(time*2.8)*0.32
		badge.position.y=0.88+0.075*sin(time*3.5)
