extends RefCounted
## Small rigid accessories move with the face. Colour is applied locally on each
## actor, so dressing the hero never mutates the shared imported materials.
const Toy = preload("res://world/toys.gd")
const TITLES := ["Pip", "Sprout", "Blossom", "Captain", "Royal", "Pilot"]
const COLOURS := ["#28cadc","#ff5665","#79da55","#ae7afe","#ffac35"]
const GOLD := "#ffc441"
const NAVY := "#103257"
const CREAM := "#fff7d9"
static var colour := 0


static func dress(model: Node3D, look: int) -> void:
	var head := model.find_child("Face", true, false) as Node3D
	if not head:
		return
	var old := head.get_node_or_null("Outfit")
	if old:
		old.free()
	var holder := Node3D.new()
	holder.name = "Outfit"
	head.add_child(holder)
	var tint: String = COLOURS[clampi(colour, 0, COLOURS.size()-1)]
	# A pair of velvet folds and a polished clasp sit over the model's scarf.
	var bow := Node3D.new()
	holder.add_child(bow)
	bow.position = Vector3(-0.065,-0.16,0.285)
	for side in [-1,1]:
		var fold := Toy.ball(bow, Vector3(side*0.075,0,0),Vector3(0.077,0.06,0.034),tint)
		fold.rotation.z = side*0.31
	Toy.ball(bow,Vector3(0,0,0.03),Vector3.ONE*0.049,GOLD)
	Toy.ball(bow,Vector3(-0.012,0.017,0.07),Vector3.ONE*0.013,CREAM)
	var hat := Node3D.new()
	holder.add_child(hat)
	hat.position = Vector3(0,0.354,0.099)
	match look:
		0:
			Toy.piece(hat,"star",Vector3(-0.214,-0.047,0.09),0.078,tint,0.44).rotation.z = 0.27
		1:
			hat.rotation.z = -0.15
			Toy.ball(hat,Vector3(0,0.03,0),Vector3(0.234,0.098,0.169),"#188657")
			for side in [-1,1]:
				var leaf := Toy.piece(hat,"leaf",Vector3(side*0.085,0.174,0.03),0.131,"#b6f25b" if side<0 else "#60cf62")
				leaf.rotation.z = -side*0.89
				leaf.scale.x *= 0.64
			Toy.ball(hat,Vector3(0,0.02,0.154),Vector3.ONE*0.055,tint)
		2:
			hat.position = Vector3(0.194,0.34,0.165)
			hat.rotation.y = 0.28
			for i in 7:
				var p := Vector2.from_angle(i*TAU/7.0)
				Toy.ball(hat,Vector3(p.x,p.y,0)*0.093,Vector3(0.064,0.072,0.04),tint if i%2 else "#ff88b7")
			Toy.ball(hat,Vector3(0,0,0.037),Vector3.ONE*0.077,"#ffbe21")
		3:
			hat.rotation.z = -0.088
			Toy.ball(hat,Vector3(0,0.007,0.064),Vector3(0.276,0.049,0.206),NAVY)
			Toy.ball(hat,Vector3(0,0.063,0),Vector3(0.27,0.116,0.213),CREAM)
			Toy.ball(hat,Vector3(0,0.065,0.198),Vector3(0.079,0.081,0.033),tint)
			Toy.piece(hat,"star",Vector3(0,0.064,0.236),0.054,CREAM)
		4:
			Toy.ball(hat,Vector3.ZERO,Vector3(0.231,0.075,0.19),GOLD)
			for i in 5:
				var a := (i-2)*0.72
				var p := Vector3(sin(a)*0.19,0.074,cos(a)*0.145)
				var point := Toy.piece(hat,"triangle",p,0.098,GOLD,0.57)
				point.rotation.y = a
				Toy.ball(hat,p+Vector3.UP*0.11,Vector3.ONE*0.035,CREAM)
			Toy.piece(hat,"diamond",Vector3(0,0.035,0.194),0.068,tint)
		5:
			Toy.ball(hat,Vector3(0,0,0.102),Vector3(0.31,0.051,0.108),NAVY)
			for side in [-1,1]:
				var frame := Vector3(side*0.117,0,0.176)
				Toy.ball(hat,frame,Vector3(0.122,0.111,0.061),"#d08c52")
				Toy.ball(hat,frame+Vector3.BACK*0.028,Vector3(0.097,0.089,0.058),NAVY)
				Toy.ball(hat,frame+Vector3.BACK*0.053,Vector3(0.079,0.071,0.05),tint)
				Toy.ball(hat,frame+Vector3(-0.021,0.028,0.096),Vector3.ONE*0.02,CREAM)
