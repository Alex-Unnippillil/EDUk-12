extends RefCounted
## Three-dimensional props in local units. Cache the turned shapes across visits.
const Toy = preload("res://world/toys.gd")
const INK := "#382139"
const CREAM := "#fff7ce"
const TANGERINE := "#ff8842"
const GOLD := "#ffce45"
static var shapes := {}


static func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	n.position = at
	return n


static func _turned(key: String, section: Array) -> ArrayMesh:
	if shapes.has(key):
		return shapes[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const STEPS := 24
	for j in section.size():
		var profile: Vector2 = section[j]
		var tangent: Vector2 = section[mini(j+1,section.size()-1)]-section[maxi(0,j-1)]
		for i in STEPS:
			var a := i*TAU/STEPS
			var radial := Vector3(sin(a),0,cos(a))
			st.set_normal((radial*tangent.y-Vector3.UP*tangent.x).normalized())
			st.add_vertex(radial*profile.x+Vector3.UP*profile.y)
			if j>0:
				var from := (j-1)*STEPS+i
				var to := (j-1)*STEPS+(i+1)%STEPS
				for index in [from,from+STEPS,to,to,from+STEPS,to+STEPS]:
					st.add_index(index)
	shapes[key] = st.commit()
	return shapes[key]


static func ring(parent: Node3D, point: Vector3, radius: float, thick: float, tint: String) -> MeshInstance3D:
	var key := "ring_%s_%s" % [radius,thick]
	if not shapes.has(key):
		var hoop := TorusMesh.new()
		hoop.inner_radius = radius-thick
		hoop.outer_radius = radius+thick
		hoop.rings = 28
		hoop.ring_segments = 6
		shapes[key] = hoop
	return Toy.add(parent,shapes[key],point,tint)


static func flower(parent: Node3D, at: Vector3, size: float, tint: String) -> void:
	Toy.piece(parent,"flower",at,size,tint,0.33)
	Toy.ball(parent,at+Vector3.BACK*size*0.21,Vector3.ONE*size*0.34,GOLD)


static func platform(parent: Node3D) -> void:
	Toy.ball(parent,Vector3(0,-27,0),Vector3(115,39,54),"#804333")
	Toy.ball(parent,Vector3(0,-12,0),Vector3(119,31,61),"#77c957")
	Toy.ball(parent,Vector3(0,0,0),Vector3(107,22,57),"#c1ed75")
	for side in [-1,1]:
		var leaf := Toy.ball(parent,Vector3(side*91,13,8),Vector3(15,33,15),"#38ad65")
		leaf.rotation.z = -0.66*side
		flower(parent,Vector3(side*85,-7,39),21,"#ff8fb1")
		flower(parent,Vector3(side*62,-17,47),12,CREAM)


static func soil(parent: Node3D) -> void:
	Toy.ball(parent,Vector3(0,-18,-15),Vector3(107,36,48),"#774034")
	Toy.ball(parent,Vector3(0,-8,-13),Vector3(107,34,47),"#7ec84e")
	Toy.ball(parent,Vector3(0,0,-7),Vector3(91,27,42),"#ac623b")
	Toy.ball(parent,Vector3(0,3,10),Vector3(44,15,28),"#64362b")
	for side in [-1,1]:
		Toy.ball(parent,Vector3(64*side,2,25),Vector3(9,5,7),"#db8e55")
		var blade := Toy.ball(parent,Vector3(80*side,15,14),Vector3(9,22,8),"#b4e75c")
		blade.rotation.z = -0.45*side
	flower(parent,Vector3(-76,5,32),13,"#fff4d1")


static func carrot(parent: Node3D, index: int) -> Node3D:
	var root := group(parent)
	var body := _turned("carrot",[Vector2(0,-67),Vector2(6,-60),Vector2(21,-29),Vector2(32,8),
		Vector2(34,28),Vector2(28,39),Vector2(15,44),Vector2(0,45)])
	Toy.add(root,body,Vector3.ZERO,["#ff8332","#ff9a32","#ff7131"][index%3])
	for i in 3:
		var y := 17.0-21*i
		var side := -1.0 if i%2==0 else 1.0
		var mark := Toy.ball(root,Vector3(side*(13-3*i),y,29-6*i),Vector3(11-2*i,2.5,2.6),"#de532a")
		mark.rotation.y = side*0.54
	Toy.ball(root,Vector3(-15,28,29),Vector3(7,4,3),"#ffd183")
	for i in 5:
		var leaf := Toy.ball(root,Vector3((i-2)*13,61-abs(i-2)*7,i%2*8),Vector3(12,29,8),
			["#2fa74e","#72d64b","#c2ed5e","#60c851","#2aa568"][i])
		leaf.rotation.z = (2-i)*0.47
	return root


static func basket(parent: Node3D) -> void:
	var strap := ring(parent,Vector3(0,19,-68),104,9,"#b46733")
	strap.rotation.x=PI/2
	var wicker := _turned("basket",[Vector2(0,-73),Vector2(74,-73),Vector2(87,-66),Vector2(107,6),
		Vector2(106,18),Vector2(97,20),Vector2(78,-57),Vector2(0,-57)])
	Toy.add(parent,wicker,Vector3.ZERO,"#de8e3b")
	for i in 4:
		ring(parent,Vector3(0,-61+22*i,0),88+6*i,5,"#ffbf61")
	ring(parent,Vector3(0,14,0),104,8,"#a45430")
	for i in 11:
		var a := (i-5)*0.26
		var rope := Toy.ball(parent,Vector3(sin(a)*96,-24,cos(a)*96),Vector3(5,42,5),"#ffbf61")
		rope.rotation = Vector3(0.28,a,0)
	Toy.ball(parent,Vector3(0,-25,104),Vector3(39,29,9),"#28675e")
	Toy.piece(parent,"heart",Vector3(0,-22,116),19,"#ffbd8b")


static func jar(parent: Node3D, rank: int) -> Node3D:
	var base := group(parent)
	var root := group(base)
	root.scale = Vector3.ONE * [0.61,0.86,1.14][rank]
	var profile := _turned("pot",[Vector2(0,-73),Vector2(52,-73),Vector2(61,-68),Vector2(67,-42),
		Vector2(67,19),Vector2(64,35),Vector2(53,48),Vector2(51,54),Vector2(0,54)])
	Toy.add(root,profile,Vector3.ZERO,"#fa9826")
	ring(root,Vector3(0,-63,0),60,4,"#ffcf63")
	ring(root,Vector3(0,33,0),61,5,"#ffc43b")
	var lid := _turned("lid",[Vector2(0,54),Vector2(57,54),Vector2(61,58),Vector2(61,72),
		Vector2(55,77),Vector2(0,77)])
	Toy.add(root,lid,Vector3.ZERO,["#62d8c3","#f77683","#9f91ff"][rank])
	ring(root,Vector3(0,55,0),57,5,CREAM)
	for i in 7:
		var a := (i-3)*0.42
		Toy.ball(root,Vector3(sin(a)*59,51,cos(a)*59),Vector3(14,9,10),CREAM)
	Toy.ball(root,Vector3(-43,14,49),Vector3(6,16,5),"#ffe58e")
	Toy.ball(root,Vector3(0,-12,61),Vector3(39,31,11),CREAM)
	# A tiny bee on the jar's oval paper label.
	for side in [-1,1]:
		Toy.ball(root,Vector3(8*side,1,73),Vector3(8,10,4),"#78cdd3").rotation.z=-side*0.5
	Toy.ball(root,Vector3(0,-14,75),Vector3(20,13,5),"#ffa920")
	for x in [-8,3]:
		Toy.ball(root,Vector3(x,-14,79),Vector3(3,12,3),INK)
	Toy.ball(root,Vector3(13,-12,80),Vector3.ONE*2.5,INK)
	return base


static func pad(parent: Node3D, home: bool, rock: bool, i: int) -> void:
	Toy.ball(parent,Vector3(0,-11,-4),Vector3(89,30,28),"#0f6f75")
	if rock:
		for n in 3:
			Toy.ball(parent,Vector3((n-1)*44,12,0),Vector3(37,42-n*8,30),"#799aa2")
		Toy.ball(parent,Vector3(-36,41,5),Vector3(42,14,25),"#a6d961")
		flower(parent,Vector3(-22,55,19),15,"#ffaccc")
		return
	Toy.ball(parent,Vector3(0,-7,0),Vector3(89,34,33),"#318660")
	Toy.ball(parent,Vector3(0,1,0),Vector3(87,34,32),"#b4e765" if i%2 else "#8fde79")
	for side in [-1,1]:
		Toy.ball(parent,Vector3(side*57,1,25),Vector3(19,4,4),"#68b958").rotation.z=side*0.45
	if home:
		for k in 3:
			var rim := ring(parent,Vector3(0,k*8,0),48+k*5,8,"#efaf5e" if k%2 else "#cc843e")
			rim.rotation.x=0.29
		flower(parent,Vector3(47,8,42),19,"#ff89b9")
		Toy.piece(parent,"heart",Vector3(-56,34,11),19,"#ff6b89")


static func duckling(parent: Node3D, index: int) -> Node3D:
	var base := group(parent)
	var body := group(base)
	Toy.ball(body,Vector3(0,-16,0),Vector3(38,23,24),"#ffb835")
	Toy.ball(body,Vector3(0,-16,12),Vector3(23,21,17),CREAM)
	Toy.ball(body,Vector3(0,12,0),Vector3(37,33,30),"#ffdf58")
	for side in [-1,1]:
		Toy.ball(body,Vector3(15*side,12,28),Vector3(5.3,7,4),INK)
		Toy.ball(body,Vector3(15*side-1,15,32),Vector3.ONE*2.1,"#fffef0")
		Toy.ball(body,Vector3(23*side,3,23),Vector3(7,4,4),"#ff9271")
		var wing := Toy.ball(body,Vector3(32*side,-14,12),Vector3(12,17,10),"#ffc52f")
		wing.name = "LeftWing" if side<0 else "RightWing"
	Toy.ball(body,Vector3(0,4,32),Vector3(11,6,8),TANGERINE)
	var tuft := Toy.ball(body,Vector3(-5,44,0),Vector3(6,13,6),"#ffbf37")
	tuft.rotation.z=0.56
	flower(body,Vector3(20,38,17),11,["#ff829b","#8c86ff","#4dd5ae"][index])
	return body
