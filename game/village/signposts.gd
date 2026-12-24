extends Node2D
## Map symbols and touch targets share one projection. Keep them independent
## of the 3D render scale and out of the way as the pilot approaches a gate.
const FACE := preload("res://fonts/Nunito_700Bold.ttf")
const INK := Color("#08354c")
const GOLD := Color("#ffcb55")
const CREAM := Color("#fff8dc")
const MINT := Color("#76efc0")
const COLOURS := ["#52e0ce","#ff78ba","#ffc74d","#a4ed70","#75dcff","#ff9663"]
@onready var world = get_parent().get_parent()


func _label(p: Vector2, line: String, size: int, paint: Color) -> void:
	var x := FACE.get_string_size(line,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x * .5
	draw_string(FACE,p+Vector2(-x,.34*size),line,HORIZONTAL_ALIGNMENT_LEFT,-1,size,paint)


func _badge(p: Vector2, width: float, height: float, fill: Color, trim: Color) -> void:
	var span := (width-height)*.5
	for layer in 3:
		var ink: Color = [Color(.02,.08,.18,.36),trim,fill][layer]
		var centre := p+Vector2(0,4 if layer==0 else 0)
		var r := .5*height-(3 if layer==2 else 0)
		draw_rect(Rect2(centre-Vector2(span,r),Vector2(span*2,r*2)),ink)
		for side in [-1,1]:
			draw_circle(centre+Vector2(side*span,0),r,ink,true,-1,true)


func _emblem(i: int, p: Vector2) -> void:
	draw_circle(p,18,Color(COLOURS[i]),true,-1,true)
	match i:
		0:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-13,2),p+Vector2(13,2),
				p+Vector2(8,9),p+Vector2(-8,9)]),INK)
			draw_colored_polygon(PackedVector2Array([p+Vector2(-7,-1),p+Vector2(5,-1),p+Vector2(5,-12)]),INK)
		1:
			for x in [-1,0,1]:
				draw_circle(p+Vector2(9*x,0),3.8,INK if x!=0 else CREAM)
		2:
			draw_colored_polygon(PackedVector2Array([p+Vector2(0,-12),p+Vector2(12,9),p+Vector2(-12,9)]),INK)
		3:
			for j in 5:
				draw_circle(p+Vector2.from_angle(j*TAU/5)*7,5,INK)
			draw_circle(p,4,CREAM)
		4:
			_label(p,"A",24,INK)
		5:
			draw_colored_polygon(PackedVector2Array([p+Vector2(-9,-4),p+Vector2(-5,-4),p+Vector2(1,-10),
				p+Vector2(1,10),p+Vector2(-5,4),p+Vector2(-9,4)]),INK)
			draw_arc(p,9,-.85,.85,12,INK,3,true)


func label_position(i: int) -> Vector2:
	var p: Vector2 = world.marker(i)
	return p + Vector2(0,-52 if i==0 else 5)


func show_sign(i: int) -> bool:
	var p := label_position(i)
	if p.x<103 or p.x>1177 or p.y<165 or p.y>675 or i==world.near_index:
		return false
	if world.near_index>=0 and p.y>550 and absf(p.x-640)<288:
		return false
	var character: Vector2 = world.cam.unproject_position(world.pilot.position)
	return absf(p.x-character.x)>134 or absf(p.y-character.y)>85


func _draw() -> void:
	for i in world.GATES.size():
		if not show_sign(i):
			continue
		var p := label_position(i)
		var focus: bool = world.target_index==i or world._pressed==i
		var edge := GOLD if focus else (MINT if world._has_progress(i) else CREAM)
		_badge(p,197,52,INK,edge)
		_emblem(i,p+Vector2(-71,0))
		_label(p+Vector2(18,0),world.TITLES[i],20,CREAM)
	if world.near_index>=0:
		var p: Vector2 = world.BUTTON
		_badge(p,352,82,GOLD,CREAM)
		draw_colored_polygon(PackedVector2Array([p+Vector2(-135,-15),p+Vector2(-135,15),p+Vector2(-109,0)]),INK)
		_label(p+Vector2(17,0),world.TITLES[world.near_index],29,INK)
	elif not world._visited or world._idle>9:
		var p := Vector2(958,640)
		_badge(p,283,55,INK,CREAM)
		_label(p,"Tap a path to fly",23,CREAM)
	if world.friends>0:
		var p := Vector2(142,640)
		_badge(p,143,55,INK,MINT if world.friends==world.BLOOMS.size() else CREAM)
		var icon := p+Vector2(-36,-1)
		for side in [-1,1]:
			draw_circle(icon+Vector2(8*side,-4),8.5,Color("#ff89b7"))
			draw_circle(icon+Vector2(6*side,7),5.6,GOLD)
		draw_line(icon-Vector2(0,10),icon+Vector2(0,11),CREAM,3)
		_label(p+Vector2(16,0),"%d / %d"%[world.friends,world.BLOOMS.size()],22,CREAM)
