extends RefCounted
## Picture-book props built in the local XY plane with depth towards the child.
## Visible detail fits within the medallion, leaving the caption unobstructed.
const Toys = preload("res://world/toys.gd")
const Type = preload("res://literacy/letter_tiles.gd")
const INK := "#10304b"
const FOAM := "#fff8dc"
const WHITE := "#fffdf5"
const GOLD := "#ffbf30"
const TANGERINE := "#ff7133"
const BERRY := "#f64362"
const PETAL := "#ff93a3"
const CYAN := "#39d6e5"
const SKY := "#82e1ff"
const LIME := "#93df4e"
const JADE := "#18b997"
const GRAPE := "#8760e0"
const GRASS := "#36ac4f"
const TAFFY := "#a2542d"
const CHOCOLATE := "#502739"
const CORAL := "#ff6371"
const SIDES := [-1,1]


static func build(parent: Node3D, word: String) -> void:
	match word:
		"ball": _ball(parent)
		"cat": _cat(parent)
		"duck": _duck(parent)
		"egg": _egg(parent)
		"goat": _goat(parent)
		"hat": _hat(parent)
		"igloo": _igloo(parent)
		"jam": _jam(parent)
		"kite": _kite(parent)
		"octopus": _octopus(parent)
		"pear": _pear(parent)
		"queen": _queen(parent)
		"rainbow": _rainbow(parent)
		"turtle": _turtle(parent)
		"umbrella": _umbrella(parent)
		"volcano": _volcano(parent)
		"wagon": _wagon(parent)
		"box": _box(parent)
		"yoyo": _yoyo(parent)
		"zipper": _zipper(parent)


static func _part(root: Node3D, at: Vector3, title: String) -> Node3D:
	var n := Node3D.new()
	n.name = title
	root.add_child(n)
	n.position = at
	return n


static func _orb(p: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, colour: String, tilt := 0.0) -> MeshInstance3D:
	var ball := Toys.ball(p,Vector3(x,y,z),Vector3(w,h,d),colour)
	ball.rotation.z = tilt
	return ball


static func _tile(p: Node3D, x: float, y: float, z: float, w: float, h: float, d: float, colour: String, shape := "square", tilt := 0.0) -> MeshInstance3D:
	var m := Toys.piece(p,shape,Vector3(x,y,z),1.0,colour)
	m.scale = Vector3(w,h,d)
	m.rotation.z = tilt
	return m


static func _line(p: Node3D, x1: float, y1: float, x2: float, y2: float, z: float, r: float, colour: String) -> Node3D:
	return Type.cord(p,[Vector2(x1,y1),Vector2(x2,y2)],z,r,colour)


static func _curve(p: Node3D, start: Vector2, c1: Vector2, c2: Vector2, end: Vector2, z: float, r: float, colour: String) -> Node3D:
	var pts := []
	for i in 13:
		pts.append(start.bezier_interpolate(c1,c2,end,i/12.0))
	return Type.cord(p,pts,z,r,colour)


static func _eye(p: Node3D, x: float, y: float, z: float, r: float) -> Node3D:
	var eye := _orb(p,x,y,z,r,r*1.19,r*0.73,INK)
	_orb(eye,-0.29,0.36,0.88,0.33,0.28,0.21,WHITE)
	_orb(eye,0.28,-0.38,0.89,0.13,0.12,0.14,SKY)
	return eye


static func _happy(p: Node3D, y: float, z: float, w: float, radius: float) -> void:
	for side in SIDES:
		_eye(p,side*w,y,z,radius)
		_orb(p,side*w*1.39,y-radius*1.48,z-2,radius*1.04,radius*0.49,2.2,PETAL)
	var a := radius*1.09
	_curve(p,Vector2(-a,y-a),Vector2(-0.64*a,y-2.17*a),Vector2(0.64*a,y-2.17*a),Vector2(a,y-a),z+3,2.2,CHOCOLATE)


static func _ball(p: Node3D) -> void:
	# Sewn beach ball. Six curved panels share one axis through the white caps.
	var spinner := _part(p,Vector3(0,0,42),"Spinner")
	spinner.rotation.x = 0.61
	var panels := [CORAL,FOAM,CYAN,GOLD,FOAM,TANGERINE]
	var slices := 6
	for panel in 6:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for y in 14:
			for x in slices:
				for corner in [Vector2(0,0),Vector2(1,1),Vector2(0,1),Vector2(0,0),Vector2(1,0),Vector2(1,1)]:
					var angle: float = TAU * (panel+(x+corner.x)/slices) / 6
					var arc: float = PI*(y+corner.y)/14
					var normal := Vector3(sin(angle)*sin(arc),cos(arc),cos(angle)*sin(arc))
					var seam := 0.983 if x+corner.x in [0,slices] else 1.0
					st.set_normal(normal)
					st.add_vertex(normal*79*seam)
		st.index()
		Toys.add(spinner,st.commit(),Vector3.ZERO,panels[panel])
	_orb(spinner,0,76,0,21,5,21,WHITE)
	_orb(spinner,0,79,0,12,3,12,CYAN)


static func _cat(p: Node3D) -> void:
	var fur := "#fc9945"
	for side in SIDES:
		_tile(p,42*side,46,4,33,41,22,fur,"triangle",-side*0.38)
		_tile(p,45*side,48,16,21,25,10,"#ff9288","triangle",-side*0.38)
	_orb(p,0,-5,15,75,64,41,fur)
	for x in [-1,0,1]:
		_orb(p,x*17,39,45-abs(x)*2,5,14-abs(x)*3,4,"#c36622",x*0.14)
	for side in SIDES:
		_orb(p,side*14,-26,51,20,15,9,FOAM)
		_eye(p,side*27,0,53,10)
		_orb(p,side*46,-14,46,10,5,3,PETAL)
		for i in 2:
			_line(p,side*46,-22-i*7,side*80,-18-i*16,49,2.2,FOAM)
		_curve(p,Vector2(0,-22),Vector2(side*3,-31),Vector2(side*11,-34),Vector2(side*15,-28),61,1.7,CHOCOLATE)
	_tile(p,0,-18,61,9,6,6,CHOCOLATE,"triangle",PI)


static func _duck(p: Node3D) -> void:
	for y in [0,1]:
		_orb(p,-3,-59-y*7,5,68+y*8,8,14,[CYAN,SKY][y])
	_orb(p,-5,-23,17,69,41,34,"#ffd02d")
	_orb(p,-56,-10,8,37,16,19,GOLD,-0.63)
	_orb(p,21,27,24,44,42,32,"#ffdf3a")
	_orb(p,8,64,15,8,17,8,GOLD,0.48)
	_orb(p,24,65,13,6,13,6,GOLD,-0.27)
	_orb(p,60,18,42,27,10,16,TANGERINE)
	_orb(p,62,11,39,20,7,11,"#ea5124")
	_eye(p,30,32,54,8)
	_orb(p,15,15,56,10,5,2,PETAL)
	var wing := _part(p,Vector3(-2,-25,48),"Wing")
	_orb(wing,-20,3,0,33,16,12,"#fff080",-0.19)
	_orb(wing,-38,0,-2,14,7,8,"#ffe869",0.17)


static func _egg(p: Node3D) -> void:
	_orb(p,0,4,30,58,78,45,FOAM)
	_orb(p,0,-16,30,62,60,48,FOAM)
	_orb(p,-24,49,57,7,15,4,WHITE,-0.46)
	_happy(p,4,77,22,7)
	for dot in [Vector2(30,28),Vector2(19,43),Vector2(-25,-33),Vector2(-17,-44)]:
		_orb(p,dot.x,dot.y,69,3,4,3,"#ecbd74")


static func _goat(p: Node3D) -> void:
	for side in SIDES:
		_curve(p,Vector2(side*22,39),Vector2(side*23,61),Vector2(side*36,76),Vector2(side*50,76),6,9,"#d49249")
		_orb(p,side*58,8,10,31,15,14,"#f7d3a3",-side*0.53)
		_orb(p,side*63,5,21,19,8,6,"#de8968",-side*0.53)
	_tile(p,0,-64,17,17,22,17,FOAM,"triangle",PI)
	_orb(p,0,1,20,54,63,35,FOAM)
	for i in 3:
		_orb(p,(i-1)*14,50-abs(i-1)*4,38,14,12,11,WHITE)
	for side in SIDES:
		_orb(p,side*27,13,46,16,23,10,"#c68656",-side*0.18)
		_eye(p,side*24,10,56,8)
	_orb(p,0,-24,49,36,22,15,"#efb285")
	for side in SIDES:
		_orb(p,side*12,-19,63,4,3,3,CHOCOLATE)
	_curve(p,Vector2(-9,-31),Vector2(-5,-37),Vector2(5,-37),Vector2(9,-31),65,2,CHOCOLATE)


static func _hat(p: Node3D) -> void:
	_orb(p,0,8,10,57,55,36,BERRY)
	_orb(p,-1,-18,12,63,17,40,"#9a3169")
	_orb(p,0,-10,15,61,14,41,"#f4ad34")
	_orb(p,0,-31,16,94,21,47,"#be2d50")
	_orb(p,0,-25,24,94,18,49,CORAL)
	_tile(p,-37,-13,69,19,19,6,FOAM,"flower")
	_orb(p,-37,-13,74,8,8,4,GOLD)
	p.rotation.z = 0.21


static func _igloo(p: Node3D) -> void:
	_orb(p,0,-52,0,89,13,21,FOAM)
	_orb(p,-5,-5,10,73,59,39,"#60bbdc")
	# Offset courses of ice blocks, narrowing towards the crown.
	for row in 5:
		var count := 5 if row<3 else 4 if row==3 else 2
		var span: float = [69,69,64,55,34][row]
		for j in count:
			var h := span/count
			var x: float = (j*2-count+1)*h-5
			var z := 46-0.004*x*x
			_tile(p,x,-42+row*22,z,h*1.065,11.5,10,WHITE if (j+row)%3==0 else "#c4f1fc")
	_orb(p,14,-37,58,31,36,10,WHITE)
	_orb(p,14,-39,67,20,25,5,"#28628a")
	_orb(p,14,-60,76,46,7,8,SKY)
	for pt in [Vector2(-61,42),Vector2(58,48),Vector2(34,64)]:
		_tile(p,pt.x,pt.y,37,7,9,5,FOAM,"star")


static func _jam(p: Node3D) -> void:
	_orb(p,0,-9,16,54,68,33,"#f8809e")
	_tile(p,0,-15,21,58,60,38,"#da3058")
	_orb(p,0,-63,22,51,10,25,"#a6204d")
	_tile(p,0,-12,42,57,34,6,FOAM)
	_tile(p,0,-14,49,22,22,7,BERRY,"heart")
	_orb(p,6,6,54,11,5,4,GRASS,0.47)
	_orb(p,-5,6,54,10,5,4,JADE,-0.47)
	for x in [-9,0,9]:
		_orb(p,x,-12-abs(x)*0.42,53,1.8,3,2,"#ffb338")
	_orb(p,-43,12,44,4,24,3,WHITE)
	_tile(p,0,47,34,66,15,22,GOLD)
	for i in range(-4,5):
		_line(p,i*12,39,i*12,54,46,2,"#ffd764")
	_orb(p,0,60,32,60,10,23,"#ffe18b")


static func _kite(p: Node3D) -> void:
	_curve(p,Vector2(0,-34),Vector2(-2,-70),Vector2(34,-41),Vector2(35,-80),27,2.6,FOAM)
	for dot in [Vector2(5,-53),Vector2(30,-63)]:
		for side in SIDES:
			_tile(p,dot.x+side*8,dot.y,30,8,8,6,GOLD if side==1 else BERRY,"triangle",side*PI/2)
	_tile(p,0,22,8,74,63,9,GOLD,"diamond")
	_tile(p,0,54,16,53,32,7,CORAL,"triangle")
	_tile(p,0,-9,16,53,32,7,CYAN,"triangle",PI)
	_line(p,-56,22,56,22,22,2,FOAM)
	_line(p,0,-39,0,84,23,2,FOAM)
	_orb(p,0,22,28,6,6,3,GOLD)
	p.rotation.z = 0.37


static func _octopus(p: Node3D) -> void:
	for i in 8:
		var x := (i-3.5)*17.0
		var sign_x := signf(x)
		var leg := _part(p,Vector3(x*0.55,-19,15+(i%2)*6),"Arm"+str(i))
		var reach := absf(x)*0.65
		var end := Vector2(sign_x*reach,-46+reach)
		_curve(leg,Vector2.ZERO,Vector2(0,-47),end+Vector2(sign_x*8,-25),end,3,10,[GRAPE,"#ad75f3"][i%2])
		_orb(leg,end.x,end.y,11,5,5,4,PETAL)
	_orb(p,0,20,22,61,58,37,"#c18fee")
	for i in 3:
		_orb(p,21+i*9,60-i*6,47,5-i,5-i,3,"#efd4fc")
	_happy(p,15,57,24,8)


static func _pear(p: Node3D) -> void:
	_curve(p,Vector2(0,46),Vector2(0,62),Vector2(5,75),Vector2(15,87),22,5,TAFFY)
	_orb(p,-17,71,29,25,11,8,GRASS,-0.36)
	_orb(p,0,20,20,39,46,29,"#c2e44a")
	_orb(p,0,-23,25,60,53,39,"#c2e44a")
	_orb(p,-27,23,42,5,11,3,"#fcffae",-0.3)
	_happy(p,-21,62,21,7)


static func _queen(p: Node3D) -> void:
	_orb(p,0,-7,5,66,67,31,CHOCOLATE)
	_orb(p,0,-73,12,53,18,20,"#b853ce")
	_orb(p,0,-23,25,48,43,26,"#c97c50")
	for side in SIDES:
		for i in 3:
			_orb(p,side*(52+i*2),-4-i*18,28,16,18,14,CHOCOLATE)
		_orb(p,side*44,-37,47,6,7,5,GOLD)
		_orb(p,side*20,12,42,31,16,12,"#632e3b",-side*0.32)
	_happy(p,-24,51,18,6.5)
	_tile(p,0,30,50,47,13,9,GOLD)
	for i in range(-1,2):
		var y := 52-absi(i)*7
		_tile(p,i*31,y,51,22,26,11,GOLD,"triangle",-i*0.34)
		_orb(p,i*39,y+23,52,6,6,6,"#ffed91")
	_tile(p,0,40,61,12,16,7,CYAN,"diamond")
	_tile(p,0,-73,40,10,10,9,GOLD,"heart")


static func _rainbow(p: Node3D) -> void:
	var colours := [BERRY,TANGERINE,GOLD,LIME,CYAN,"#5878f3","#bf7ffd"]
	for i in colours.size():
		var path := []
		for sample in 21:
			var angle := PI*sample/20.0
			path.append(Vector2.from_angle(angle)*(83-i*8)+Vector2(0,-30))
		Type.cord(p,path,i*3,5.4,colours[i])
	for side in SIDES:
		_orb(p,side*57,-38,25,36,17,11,SKY)
		_orb(p,side*57,-31,30,35,17,13,WHITE)
		_orb(p,side*64,-21,30,16,16,11,WHITE)
		_orb(p,side*44,-23,35,19,16,11,WHITE)
		_tile(p,side*41,62,28,8,11,4,GOLD,"star")


static func _turtle(p: Node3D) -> void:
	for i in 2:
		var x := -43+66*i
		_orb(p,x,-36,16,11,23,11,JADE,-0.36 if i else 0.34)
		_orb(p,x,-53,21,17,7,11,LIME)
	_orb(p,-14,2,15,59,52,39,GRASS)
	for i in 3:
		var shift := (i-1)*36
		_orb(p,-14+shift,9-abs(shift)*0.33,46-abs(shift)*0.16,15,32-abs(shift)*0.22,10,"#8cd948",-(i-1)*0.26)
	_orb(p,-14,-21,44,66,13,14,"#c8ec72")
	_orb(p,56,4,24,34,34,23,LIME)
	_eye(p,60,12,46,7)
	_orb(p,45,-1,45,7,4,3,PETAL)
	_curve(p,Vector2(65,-4),Vector2(69,-11),Vector2(79,-8),Vector2(82,-3),43,2,INK)


static func _umbrella(p: Node3D) -> void:
	_line(p,0,77,0,-51,25,5,FOAM)
	_curve(p,Vector2(0,-50),Vector2(1,-85),Vector2(37,-84),Vector2(37,-51),27,7,GOLD)
	_orb(p,0,74,27,7,8,6,GOLD)
	for i in 5:
		var x := (i-2)*33
		var h := 34-absi(i-2)*7
		_orb(p,x*0.81,h+1,23,28,h+1,20,[BERRY,GOLD,CYAN,GOLD,BERRY][i],x*0.007)
		_orb(p,x,10,34,18,12,10,[BERRY,GOLD,CYAN,GOLD,BERRY][i])
		_orb(p,x-7,37-abs(i-2)*9,42,3,9,3,FOAM,-x*0.007)
	p.rotation.z = -0.20


static func _volcano(p: Node3D) -> void:
	_orb(p,0,-61,7,78,16,12,GRASS)
	_tile(p,0,-12,12,75,59,32,"#9d6050","triangle")
	_tile(p,0,8,31,46,26,8,"#f25234","triangle")
	_orb(p,0,29,29,35,11,11,TANGERINE)
	_orb(p,0,32,35,29,7,10,"#ffdd31")
	for i in 4:
		var x := (i-1.5)*15.0
		_line(p,x,20,x+x*0.28,-10+(i%2)*15,36,5,TANGERINE)
		var puff := _part(p,Vector3(x,52+i%2*13,21),"Steam"+str(i))
		_orb(puff,0,0,0,13+i,12+i,8,FOAM if i%2 else "#d1e3ee")
	for side in SIDES:
		_orb(p,side*44,35,12,5,9,6,GOLD,-0.71*side)
		_orb(p,side*65,18,12,4,7,5,TANGERINE,-0.5*side)


static func _wagon(p: Node3D) -> void:
	_line(p,38,-15,85,49,9,4,FOAM)
	_line(p,78,43,88,54,13,7,BERRY)
	_tile(p,-14,-2,26,72,32,24,BERRY)
	_line(p,-80,24,53,24,38,7,CORAL)
	_line(p,-75,-22,45,-22,40,4,"#b62846")
	_tile(p,-14,0,45,15,15,7,"#ffd453","star")
	for side in SIDES:
		var wheel := _part(p,Vector3(-14+side*38,-38,44),"Wheel"+str(side))
		_tile(wheel,0,0,0,22,22,11,INK,"circle")
		_tile(wheel,0,0,7,14,14,5,FOAM,"circle")
		_tile(wheel,0,0,11,7,7,6,CYAN,"circle")
		_orb(wheel,0,10,10,3,3,2,GOLD)


static func _box(p: Node3D) -> void:
	_tile(p,0,-15,18,66,57,58,"#cb7a35")
	_tile(p,0,-13,47,64,54,7,"#f5ad53")
	_line(p,-54,26,54,26,56,3.5,"#ffdb84")
	# Flaps around the open rim give the box a distinct silhouette.
	_tile(p,0,42,9,62,20,8,"#ec9443")
	for side in SIDES:
		_tile(p,side*60,43,25,27,13,8,"#ffbe61","square",side*0.36)
	_tile(p,0,33,35,61,11,9,"#924824")
	_tile(p,0,24,61,66,13,8,"#ffd684")
	_tile(p,30,-23,56,17,14,4,FOAM)
	for i in 3:
		_line(p,21+i*7,-29,21+i*7,-17,60,1.8,TAFFY)
	for x in [-39,-22]:
		_line(p,x,-36,x,-14,57,2.5,TAFFY)
		_tile(p,x,-10,58,6,6,3,TAFFY,"triangle")


static func _yoyo(p: Node3D) -> void:
	_curve(p,Vector2(21,72),Vector2(45,92),Vector2(62,58),Vector2(27,64),25,3,FOAM)
	_line(p,22,72,-19,-9,25,3,FOAM)
	var wheel := _part(p,Vector3(-13,-14,27),"Wheel")
	_orb(wheel,13,-4,0,57,57,14,GOLD)
	_orb(wheel,1,2,11,55,55,11,INK)
	_tile(wheel,-6,4,22,55,55,18,CORAL,"circle")
	_tile(wheel,-6,4,32,43,43,10,"#c72a56","circle")
	_tile(wheel,-6,4,42,29,29,9,FOAM,"star")
	_orb(wheel,-6,4,48,10,10,7,GOLD)


static func _zipper(p: Node3D) -> void:
	for side in SIDES:
		_line(p,side*20,-69,side*20,0,16,16,"#2ea4e6")
		_line(p,side*20,0,side*53,61,16,16,"#2ea4e6")
		_line(p,side*28,-69,side*28,-2,31,3,"#83eaf6")
		_line(p,side*28,-2,side*60,60,31,3,"#83eaf6")
		for i in 6:
			_tile(p,side*7,-66+i*11+side*2.75,38,9,4.5,5,FOAM)
		for i in 5:
			_tile(p,side*(10+i*6),10+i*11,35,8,4.5,6,FOAM,"square",side*0.51)
	_tile(p,0,-2,46,20,20,9,GOLD)
	var pull := _part(p,Vector3(0,-2,53),"Pull")
	_tile(pull,0,-18,7,12,24,8,GOLD)
	_tile(pull,0,-28,13,7,9,4,TAFFY)
	_line(pull,-9,1,9,1,12,4,"#ffef86")


static func pose(toy: Node3D, word: String, clock: float, energy: float) -> void:
	# Animate only pieces of the active sculpture. Calling code freezes the entire
	# sculpture when reduced motion is enabled. Rest transforms are deterministic.
	var motion := sin(2.4*clock)
	var joy := sin(6.8*clock) * energy
	var bob := 2.4*motion + 5.0*energy
	var tilt := 0.03*motion + 0.09*joy
	match word:
		"ball":
			toy.get_node("Spinner").rotation.y = 0.56*clock+0.85*energy
			toy.position.y = 2.5+absf(motion)*(4+9*energy)
		"duck":
			toy.get_node("Wing").rotation.z = 0.15*sin(4.0*clock)+0.55*joy
			toy.position.y = 1+bob
		"octopus":
			for i in 8:
				toy.get_node("Arm"+str(i)).rotation.z = (0.07+0.15*energy)*sin(clock*3.1+i)
			toy.position.y = 1+bob
		"yoyo":
			var wheel := toy.get_node("Wheel") as Node3D
			wheel.rotation.z = 0.91*motion+1.25*joy
			wheel.position = Vector3(-13+6*motion,-14+10*motion,27)
		"zipper":
			toy.get_node("Pull").rotation.z = 0.45+0.33*motion+0.26*joy
		"wagon":
			for side in SIDES:
				toy.get_node("Wheel"+str(side)).rotation.z = -0.48*motion-0.51*joy
			toy.position.x = motion*5.0
		"volcano":
			for i in 4:
				var puff := toy.get_node("Steam"+str(i)) as Node3D
				var progress := fposmod(clock*0.66+0.25*i,1.0)
				puff.position.y = 42+progress*38
				puff.scale = Vector3.ONE*(0.04+(1+0.2*energy)*sin(progress*PI))
		"kite","leaf","hat","umbrella":
			var rest: float = {"kite":0.37,"leaf":-0.48,"hat":0.21,"umbrella":-0.20}[word]
			toy.rotation.z = rest+tilt*1.25
		"fish","turtle":
			toy.position.x = 6.0*motion
			toy.rotation.z = 0.04*cos(2.4*clock)+0.12*joy
		_:
			toy.rotation.z = tilt
			toy.position.y = 1+bob
