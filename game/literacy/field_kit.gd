extends RefCounted
## Small handmade 3D toys for the two alphabet activities.
const Toys = preload("res://world/toys.gd")
const Type = preload("res://literacy/letter_tiles.gd")
const Props = preload("res://literacy/picture_toys.gd")
const WORDS = ["sun","moon","fish","leaf","apple","nest","ball","cat","duck","egg",
	"goat","hat","igloo","jam","kite","octopus","pear","queen","rainbow","turtle",
	"umbrella","volcano","wagon","box","yoyo","zipper"]
const HOT := "#bd3f11"
const COOL := "#006456"
const INK := "#07374d"
const CREAM := "#fff7d5"
const MINT := "#76e9be"
const GOLD := "#ffbd3a"


static func group(parent: Node3D, at := Vector3.ZERO) -> Node3D:
	var holder := Node3D.new()
	parent.add_child(holder)
	holder.position = at
	return holder


static func disc(parent: Node3D, radius: float, face: String, trim := GOLD) -> void:
	Toys.piece(parent,"circle",Vector3(0,-8,-14),radius,"#743619",0.22)
	Toys.piece(parent,"circle",Vector3(0,0,-4),radius,trim,0.18)
	Toys.piece(parent,"circle",Vector3(0,0,4),radius*0.86,face,0.10)


static func sprig(parent: Node3D, at: Vector3, side: float) -> void:
	for i in 3:
		var v := Vector2.from_angle(0.22 + 0.57*i)
		var r := 33.0 if i!=1 else 49.0
		var leaf := Toys.ball(parent,at+Vector3(side*v.x*r,v.y*r,i*4),Vector3(r*0.46,r,13),["#208e6a","#52c452","#a6d95b"][i])
		leaf.rotation.z = -atan2(side*v.x,v.y)
	Toys.piece(parent,"flower",at+Vector3(13*side,17,18),22,"#ff7a88")
	Toys.ball(parent,at+Vector3(13*side,17,24),Vector3(9,9,6),GOLD)


static func grove(parent: Node3D, letter: String) -> Node3D:
	# A little branch cradle with one fruit ready and one waiting to grow.
	Toys.raft(parent,Vector3(0,-33,-27),540,136,"#c27b37")
	Toys.ball(parent,Vector3(0,-86,-32),Vector3(212,35,32),"#714023")
	for side in [-1,1]:
		sprig(parent,Vector3(214*side,29,-23),side)
		var x: int = side * 113
		var branch := Toys.ball(parent,Vector3(x+8,93,-12),Vector3(9,35,10),"#7e471c")
		branch.rotation.z = -0.37
		var leaf := Toys.ball(parent,Vector3(x-26,103,-5),Vector3(36,15,12),"#7bc945")
		leaf.rotation.z = -0.3
	var upper := group(parent,Vector3(-113,0,0))
	disc(upper,101,CREAM,"#ff894e")
	Type.medallion(upper,letter,24,79,INK)
	var lower := group(parent,Vector3(113,0,0))
	disc(lower,101,INK,MINT)
	for i in range(-1,2):
		Toys.ball(lower,Vector3(i*23,0,19),Vector3.ONE*6.5,CREAM)
	return lower


static func safari(parent: Node3D, name: String) -> Node3D:
	# Keep the model clear against a deep teal field, even at reduced resolution.
	disc(parent,127,"#0c445b","#fac365")
	for side in [-1,1]:
		sprig(parent,Vector3(92*side,-61,2),side)
	var toy := group(parent,Vector3(0,1,35))
	match name:
		"sun": _sun(toy)
		"moon": _moon(toy)
		"fish": _fish(toy)
		"leaf": _leaf(toy)
		"apple": _apple(toy)
		"nest": _nest(toy)
		_: Props.build(toy,name)
	return toy


static func caption(parent: Node3D, word: String, focus: String) -> Node3D:
	var strip := group(parent,Vector3(0,-145,45))
	var widths := []
	var total := 0.0
	for c in word:
		var width: float = {"i":14,"l":18,"j":19,"m":41,"w":43,"r":23,"t":22,"f":23,"-":21}.get(c,31)
		widths.append(width)
		total += width
	Toys.raft(strip,Vector3.ZERO,maxf(170,total+52),68,CREAM)
	var left := -0.5*total
	var selected := word.length()-1 if focus=="final" else 0
	for i in word.length():
		var cx: float = left + widths[i] * 0.5
		var colour := HOT if i==selected else (COOL if i==1 and focus=="qu" else INK)
		var glyph := Type.make(strip,word[i],Vector3(cx,12,14),0.40,colour)
		glyph.name = "Focus" if i==selected else "Letter"+str(i)
		if i==selected:
			var width: float = widths[i] + (widths[1] if focus=="qu" else 0)
			var marker := Toys.ball(strip,Vector3(left+width*0.5,-23,15),Vector3(width*0.46,2.6,2.6),HOT)
			marker.name = "Underline"
		left += widths[i]
	return strip


static func sound_pair(parent: Node3D, focus: String) -> Node3D:
	# A missing-letter prompt during the first listen, then the spelling and
	# sound of only the highlighted part, never the whole word.
	var pair := group(parent)
	Toys.raft(pair,Vector3.ZERO,219,87,CREAM)
	var is_qu := focus=="qu"
	var word := "queen" if is_qu else "box"
	var prompt := group(pair)
	prompt.name = "Prompt"
	for i in word.length():
		var x := (i-(word.length()-1)*0.5)*34
		var wanted := (i==0 if is_qu else i==2)
		if wanted:
			Toys.piece(prompt,"circle",Vector3(x,5,14),13,"#eecc92",0.35)
			Toys.ball(prompt,Vector3(x,-16,14),Vector3(13,3,2.6),HOT)
		else:
			Type.make(prompt,word[i],Vector3(x,10,18),0.44,COOL if is_qu and i==1 else INK)
	var answer := group(pair)
	answer.name = "Reveal"
	var pair_text := "qu=/kw/" if is_qu else "x=/ks/"
	var positions := [-84,-54,-25,-4,16,46,76] if is_qu else [-66,-35,-10,12,39,63]
	for i in pair_text.length():
		var glyph := pair_text[i]
		var colour := HOT if i==0 else (COOL if i==1 and is_qu else INK)
		Type.make(answer,glyph,Vector3(positions[i],10,18),0.36,colour)
	Toys.ball(answer,Vector3(-69 if is_qu else -66,-22,14),Vector3(27 if is_qu else 13,2.6,2.6),HOT)
	return pair


static func speaker(parent: Node3D) -> void:
	disc(parent,61,"#0a4f65",MINT)
	Toys.piece(parent,"square",Vector3(-22,0,14),11,CREAM)
	var cone := Toys.piece(parent,"triangle",Vector3(-11,0,15),22,CREAM)
	cone.rotation.z = PI*0.5
	for i in 3:
		var wave := Toys.ball(parent,Vector3(12+9*i,0,17),Vector3(3.1,9+5*i,3.1),GOLD)
		wave.name = "Wave"+str(i)


static func _sun(root: Node3D) -> void:
	for i in 12:
		var a := i * TAU / 12
		var ray := Toys.piece(root,"triangle",Vector3(-sin(a)*78,cos(a)*78,0),15,GOLD)
		ray.rotation.z = a
	Toys.ball(root,Vector3.ZERO,Vector3(62,62,31),"#ffb322")
	Toys.ball(root,Vector3(0,3,6),Vector3(57,57,33),"#ffdb3c")
	for side in [-1,1]:
		Toys.ball(root,Vector3(side*21,9,37),Vector3(5,9,5),INK)
		Toys.ball(root,Vector3(side*31,-6,35),Vector3(10,5,4),"#ff8251")
	Toys.ball(root,Vector3(0,-11,38),Vector3(11,8,4),"#81381f")
	Toys.ball(root,Vector3(0,-6,40),Vector3(13,6,4),"#ffdb3c")


static func _moon(root: Node3D) -> void:
	if not Toys.library.has("crescent"):
		var points := PackedVector2Array()
		for i in 29:
			points.append(Vector2.from_angle(PI/3 + i*4.0*PI/84.0))
		for i in range(1,19):
			var a := PI*i/19.0
			points.append(Vector2(0.5-0.78*sin(a),-0.8660254*cos(a)))
		Toys._extrude("crescent",points)
	var moon := Toys.piece(root,"crescent",Vector3(16,0,0),88,"#fff3a8")
	moon.rotation.z = 0.32
	for point in [Vector3(41,11,8),Vector3(67,-21,1),Vector3(5,52,12)]:
		Toys.piece(root,"star",point,17 if point.y==11 else 10,GOLD)
	for v in [Vector3(-48,-6,16),Vector3(-20,-54,16),Vector3(-49,-31,16)]:
		Toys.ball(root,v,Vector3(7,7,3),"#f2cb79")


static func _fish(root: Node3D) -> void:
	var tail := Toys.piece(root,"triangle",Vector3(-67,0,-2),33,"#fe8539")
	tail.rotation.z = -PI*0.5
	var fin := Toys.piece(root,"triangle",Vector3(0,38,-4),31,"#fc6f23")
	fin.rotation.z = 0.37
	Toys.ball(root,Vector3(16,0,0),Vector3(67,47,32),"#ff842e")
	Toys.ball(root,Vector3(-10,0,1),Vector3(17,45,32),CREAM)
	Toys.ball(root,Vector3(17,-9,29),Vector3(19,12,9),"#ffb449").rotation.z = 0.40
	Toys.ball(root,Vector3(53,10,24),Vector3(14,15,10),CREAM)
	Toys.ball(root,Vector3(56,11,33),Vector3(7,9,4),INK)
	Toys.ball(root,Vector3(59,15,37),Vector3.ONE*2.5,CREAM)
	for p in [Vector3(79,40,3),Vector3(56,64,4)]:
		Toys.ball(root,p,Vector3.ONE*7,"#83e9fb")


static func _leaf(root: Node3D) -> void:
	var blade := Toys.piece(root,"leaf",Vector3(0,6,0),88,"#7dd942")
	blade.scale.x *= 0.8
	Toys.ball(root,Vector3(0,-17,17),Vector3(4,87,4),"#dae969")
	for side in [-1,1]:
		for i in 3:
			var vein := Toys.ball(root,Vector3(side*17,-34+28*i,17),Vector3(3,23,3),"#dcf17d")
			vein.rotation.z = -side*0.84
	Toys.ball(root,Vector3(27,4,21),Vector3(8,11,5),"#baeff7")
	Toys.ball(root,Vector3(26,9,25),Vector3.ONE*3,CREAM)
	root.rotation.z = -0.48


static func _apple(root: Node3D) -> void:
	Toys.ball(root,Vector3(1,57,0),Vector3(7,32,6),"#98502e").rotation.z = -0.38
	Toys.ball(root,Vector3(30,68,0),Vector3(30,13,12),"#a9dd48").rotation.z = 0.38
	for side in [-1,1]:
		Toys.ball(root,Vector3(23*side,-12,0),Vector3(49,63,43),"#ff4334").rotation.z = -0.22 * side
	Toys.ball(root,Vector3(0,-16,0),Vector3(42,50,42),"#ff4334")
	Toys.ball(root,Vector3(-40,23,35),Vector3(7,15,4),"#ffbf9d").rotation.z = -0.47


static func _nest(root: Node3D) -> void:
	Toys.ball(root,Vector3(0,-12,-14),Vector3(87,44,27),"#914219")
	for i in 3:
		var x := (i-1)*39
		var egg := Toys.ball(root,Vector3(x,22 if i==1 else 13,1),Vector3(25,39,23),"#9ce4dd")
		egg.rotation.z = -x*0.011
		for point in [Vector3(0.25,0.3,0.92),Vector3(-0.25,0.55,0.78),Vector3(-0.47,0.15,0.87)]:
			Toys.ball(egg,point,Vector3(0.125,0.085,0.12),"#368782")
	for i in 4:
		for side in [-1,1]:
			var twig := Toys.ball(root,Vector3(29*side,-11-i*11,28+side*2+i*4),Vector3(68-i*6,9,7),["#ecaa43","#d07525","#f8bd4b","#bf5b21"][i])
			twig.rotation.z = side * (0.17 + i*0.02)
