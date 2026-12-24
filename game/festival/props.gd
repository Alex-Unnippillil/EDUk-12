extends RefCounted
## Hand-sized toys. Everything inside a card, including digits and stitches,
## rotates with the solid card. All radii are in the camera-facing local plane.
const Toy = preload("res://world/toys.gd")
const Kit = preload("res://literacy/field_kit.gd")
const Tile = preload("res://literacy/letter_tiles.gd")
const Guide = preload("res://festival/festival.gd")
const Rule = preload("res://festival/challenge.gd")
const CREAM := "#fff1ca"
const COCOA := "#642842"
const BLUE := "#194460"
const MINT := "#80efca"
const ROSE := "#ff658d"
const GOLD := "#ffbc45"
const COLOURS := ["#ef5379","#1ca69a","#ffab23","#8658dc"]
const SHAPES := ["heart","flower","star","diamond"]


static func node(parent:Node3D,p:=Vector3.ZERO) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position=p
	return group


static func berry(parent:Node3D,p:Vector3,r:float,c:String) -> void:
	Toy.ball(parent,p,Vector3(r,r,r*.62),c)
	Toy.ball(parent,p+Vector3(-.25,.27,.56)*r,Vector3.ONE*r*.18,CREAM)


static func muffin(parent:Node3D,p:Vector3,c:String) -> void:
	var cup := node(parent,p)
	Toy.ball(cup,Vector3(0,-7,0),Vector3(26,24,21),"#964627")
	for j in 5:
		Toy.ball(cup,Vector3((j-2)*9,-9,10),Vector3(7,19,11),c if j%2==0 else "#ffb94b")
	Toy.ball(cup,Vector3(0,11,3),Vector3(31,19,25),"#ffe3a0")
	Toy.ball(cup,Vector3(-3,22,5),Vector3(22,13,17),CREAM)
	berry(cup,Vector3(0,35,11),8,ROSE)


static func plant(parent:Node3D,stage:int,colour:String) -> void:
	Toy.ball(parent,Vector3(0,-39,0),Vector3(44,23,27),"#ba4b3b")
	Toy.ball(parent,Vector3(0,-28,4),Vector3(51,12,32),"#ff8944")
	Toy.ball(parent,Vector3(0,-23,11),Vector3(43,9,21),"#7d3626")
	if stage==0:
		Toy.ball(parent,Vector3(0,1,19),Vector3(16,23,14),"#d68c39").rotation.z=-.51
		Toy.ball(parent,Vector3(-4,8,29),Vector3(7,12,6),CREAM).rotation.z=-.51
		return
	Toy.ball(parent,Vector3(0,1,16),Vector3(5,27,5),"#149748")
	for side in [-1,1]:
		var leaf:=Toy.piece(parent,"leaf",Vector3(19*side,3 if stage==2 else 21,15),25,"#29bb6b")
		leaf.rotation.z=-.88*side
	if stage==2:
		Toy.piece(parent,"flower",Vector3(0,34,27),36,colour)
		berry(parent,Vector3(0,34,34),14,GOLD)


static func parcel(parent:Node3D,count:int) -> void:
	Toy.raft(parent,Vector3(0,0,-21),287,155,"#cd7239")
	Toy.raft(parent,Vector3(0,1,0),259,128,CREAM)
	for side in [-1,1]:
		Toy.ball(parent,Vector3(side*25,83,2),Vector3(36,18,15),ROSE).rotation.z=side*.47
	berry(parent,Vector3(0,73,8),15,ROSE)
	var pattern:Array=[[],[0],[-1,1],[],[-1,1,-1,1],[-1,1,0,-1,1]][count]
	for j in count:
		var y:=0 if count<3 or (count==5 and j==2) else (-29 if j<2 else 29)
		berry(parent,Vector3(pattern[j]*72,y,13),18,BLUE)


static func prompt(parent:Node3D,rule:Rule) -> void:
	match rule.kind:
		Rule.POST:
			parcel(parent,Rule.DOTS[rule.step])
		Rule.PAIRS:
			Toy.raft(parent,Vector3.ZERO,303,90,CREAM)
			for s in [-1,1]:
				Toy.piece(parent,"heart",Vector3(s*67,2,13),31,ROSE)
			for i in [-1,1]:
				Toy.ball(parent,Vector3(0,i*7,11),Vector3(18,4,4),BLUE)
		Rule.MUFFINS:
			Toy.raft(parent,Vector3.ZERO,574,149,"#6fb0d1")
			for j in 5:
				var p:=Vector3((j-2)*104,0,15)
				Toy.piece(parent,"circle",p,47,BLUE)
				if j<Rule.BAKED[rule.step] or rule.solved:
					muffin(parent,p+Vector3(0,0,23),ROSE if j<Rule.BAKED[rule.step] else MINT)
		Rule.GROW:
			Toy.raft(parent,Vector3.ZERO,450,116,"#f5cb82")
			for j in 3:
				var p:=Vector3((j-1)*144,1,29)
				Toy.piece(parent,"circle",p-Vector3(0,0,22),51,"#7b4538")
				if j<rule.moves.size():
					var sprig:=node(parent,p)
					sprig.scale=Vector3.ONE*.64
					plant(sprig,j,COLOURS[rule.step])
				else:
					for i in 3:
						berry(parent,p+Vector3(16*(i-1),0,0),4,CREAM)
		Rule.WORDS:
			var toy := Kit.safari(node(parent,Vector3(-197,3,0)),Guide.WORDS[rule.step])
			toy.get_parent().scale=Vector3.ONE*.66
			Toy.raft(parent,Vector3(101,0,0),347,143,CREAM)
			for j in 3:
				var p:=Vector3(103+(j-1)*91,11,20)
				if j==Guide.GAP[rule.step] and not rule.solved:
					Toy.ball(parent,p+Vector3(0,-48,0),Vector3(36,6,7),ROSE)
				else:
					Tile.make(parent,Guide.WORDS[rule.step][j],p,.99,BLUE if j!=Guide.GAP[rule.step] else "#00895b")
		Rule.DANCE:
			Toy.raft(parent,Vector3.ZERO,412,95,"#562f67")
			for i in rule.order.size():
				var p:=Vector3(90*(i-(rule.order.size()-1)*.5),3,15)
				if i<rule.moves.size():
					Toy.piece(parent,SHAPES[rule.order[i]],p,32,COLOURS[rule.order[i]])
				else:
					Toy.piece(parent,"circle",p,25,"#b087b8")
					berry(parent,p+Vector3(0,0,6),6,CREAM)


static func choice(parent:Node3D,rule:Rule,i:int,visible_face:bool) -> void:
	var item=rule.choices[i]
	if rule.kind==Rule.PAIRS:
		# Two faces of a real button. The back turns toward the viewer.
		Toy.piece(parent,"circle",Vector3.ZERO,74,"#a64845",.32)
		Toy.piece(parent,"circle",Vector3(0,0,9),70,CREAM,.18)
		Toy.piece(parent,SHAPES[item],Vector3(0,0,20),48,COLOURS[item])
		var back:=node(parent)
		back.rotation.y=PI
		Toy.piece(back,"circle",Vector3(0,0,9),70,"#8859b8",.2)
		Toy.piece(back,"circle",Vector3(0,0,15),56,"#b374d1",.18)
		for j in 4:
			Toy.piece(back,"circle",Vector3(18*(1 if j%2 else -1),18*(1 if j>1 else -1),22),9,COCOA)
		parent.rotation.y=0 if visible_face else PI
		return
	Kit.disc(parent,91,CREAM,MINT if i%2 else GOLD)
	var ornament:=node(parent,Vector3(0,0,28))
	match rule.kind:
		Rule.POST:
			Tile.medallion(ornament,str(item),0,61,BLUE)
		Rule.MUFFINS:
			var span:=.84 if item>2 else 1.0
			ornament.scale=Vector3.ONE*span
			for j in item:
				var p:=Vector3.ZERO
				if item>2:
					p=Vector3((j%2)*66-33 if j<2 or item==4 else 0,32 if j<2 else -33,0)
				elif item==2:
					p.x=33*(2*j-1)
				muffin(ornament,p,ROSE)
		Rule.GROW:
			plant(ornament,item,COLOURS[rule.step])
		Rule.WORDS:
			Tile.medallion(ornament,item,0,61,BLUE)
		Rule.DANCE:
			Toy.piece(ornament,SHAPES[item],Vector3.ZERO,59,COLOURS[item])
