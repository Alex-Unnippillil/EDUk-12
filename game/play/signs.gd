extends Node2D
## The toy models are in the 3D stage. Only text, counts and proximity cues
## stay on the canvas, preserving sharp edges on small screens.
const FACE := preload("res://fonts/Nunito_700Bold.ttf")
const INK := Color("#103c4a")
const CREAM := Color("#fff5d6")
const GOLD := Color("#ffda68")
const MINT := Color("#96f3bd")
@onready var quest = get_parent().get_parent()


func _plate(at: Vector2, length: float, height: float, colour: Color, border: Color) -> void:
	var half := Vector2((length-height)*0.5,0)
	draw_line(at-half+Vector2(0,4),at+half+Vector2(0,4),Color(0.025,0.11,0.15,0.55),height+5,true)
	for j in 3:
		var center := at + (Vector2(0,4) if j==0 else Vector2.ZERO)
		var tint: Color = [Color(0.025,0.11,0.15,0.58),border,colour][j]
		var r: float = height*0.5 + [2.5,2.5,0.0][j]
		draw_rect(Rect2(center-half-Vector2(0,r),Vector2(half.x*2,2*r)),tint)
		for side in [-1,1]:
			draw_circle(center+half*side,r,tint,true,-1,true)


func _text(at: Vector2, value: String, size: int, tint: Color, edge := 0) -> void:
	var offset := at+Vector2(-0.5*FACE.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x,size*0.34)
	if edge:
		draw_string_outline(FACE,offset,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,INK)
	draw_string(FACE,offset,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size,tint)


func _jar_outline(i: int, first: bool) -> void:
	var center: Vector2 = quest.shelf_position(i)
	var size: float = [0.43,0.61,0.79][i]
	var shape := PackedVector2Array()
	for p in [Vector2(-54,-72),Vector2(54,-72),Vector2(54,-44),Vector2(65,-29),
			Vector2(65,50),Vector2(52,69),Vector2(-52,69),Vector2(-65,50),
			Vector2(-65,-29),Vector2(-54,-44),Vector2(-54,-72)]:
		shape.append(center+size*p)
	draw_colored_polygon(shape.slice(0,shape.size()-1),Color(0.06,0.21,0.24,0.67))
	var tint := GOLD if first else Color("#91e5d4")
	draw_polyline(shape,tint,4,true)
	draw_line(center+Vector2(-54,-44)*size,center+Vector2(54,-44)*size,tint,4,true)
	if first:
		for j in 3:
			draw_circle(center+Vector2((j-1)*14,5),4,GOLD,true,-1,true)


func _draw() -> void:
	if not quest.is_node_ready():
		return
	var kind: int = quest.kind
	var need: int = quest.target if kind==0 else 3
	var count: int = quest.pond.count() if kind==2 else quest.taken.size()
	var message: String = ["Pick 4 carrots","Smallest to biggest","Find 3 ducklings"][kind]
	if kind==0:
		if count==need:
			message = "Tap the basket!"
		elif count>need:
			message = "Tap an empty patch to put one back"
	elif kind==2 and count==need:
		message = "Back to the nest!"
	if quest.feedback_time>0:
		message = quest.feedback
	if quest.solved:
		message = ["Four carrots for Poppy!","Perfect order!","Everyone is home!"][kind]
	var width := FACE.get_string_size(message,HORIZONTAL_ALIGNMENT_LEFT,-1,29).x
	_plate(Vector2(668,161),width+57,52,MINT if quest.solved else INK,GOLD if quest.solved else CREAM)
	_text(Vector2(668,161),message,29,INK if quest.solved else CREAM)
	var p := Vector2(151,618)
	_plate(p,200,86,INK,GOLD if count==need else CREAM)
	_text(p-Vector2(0,15),"%d / %d"%[count,need],32,MINT if count==need else CREAM)
	for i in need:
		var at := p+Vector2((i-(need-1)*0.5)*33,20)
		draw_circle(at,11,CREAM,true,-1,true)
		draw_circle(at,8,GOLD if i<count else INK,true,-1,true)
	if kind==0:
		var basket := Vector2(1049,602)
		_plate(basket,218,65,MINT if count==need else GOLD,CREAM)
		_text(basket,"Give to Poppy",25,INK)
		for i in quest.taken:
			var back: Vector2 = quest.choice_position(i)+Vector2(0,42)
			draw_circle(back,23,INK,true,-1,true)
			draw_arc(back,12,0.0,4.9,22,CREAM,4,true)
			draw_colored_polygon(PackedVector2Array([back+Vector2(10,-20),back+Vector2(-4,-13),back+Vector2(9,-6)]),CREAM)
	elif kind==1:
		for i in 3:
			var point: Vector2 = Vector2(quest.shelf_position(i).x,644)
			_text(point,str(i+1),29,MINT if i<count else CREAM,5)
			if i>=count and quest.selected<0 and not quest.busy():
				_jar_outline(i,i==count)
	elif not quest.busy():
		var pos: Vector2 = quest.choice_position(quest.pond.cell)
		for i in 12:
			if quest.pond.adjacent(quest.pond.cell,i):
				var to: Vector2 = quest.choice_position(i)
				var d := (to-pos).normalized()
				var mid: Vector2 = quest.direction_position(i)
				draw_circle(mid,22,INK,true,-1,true)
				var pts := PackedVector2Array([mid+d*12,mid-d*8+d.orthogonal()*11,mid-d*8-d.orthogonal()*11])
				draw_colored_polygon(pts,GOLD if quest.clue==i and quest.signal_time>0 else MINT)
	if quest.signal_time>0 and not quest.busy():
		var at: Vector2 = quest.choice_position(quest.clue)
		if kind==0 and quest.clue==6:
			at = Vector2(1049,602)
		else:
			if kind==0 and quest.clue in quest.taken:
				at.y += 42
			draw_arc(at,65,0,TAU,48,GOLD,5,true)
