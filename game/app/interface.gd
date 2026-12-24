extends "res://ui/controls.gd"
## High-contrast symbols stay at design resolution when the 3D resolution changes.
const FACE := preload("res://fonts/Nunito_700Bold.ttf")
const MINT := Color("#9df5c7")
const CORAL := Color("#ff8261")
const DARK := Color("#082939")
const MAP = preload("res://app/islands.gd")
const Journal = preload("res://app/journal.gd")


func _label(p: Vector2, text: String, size: int, colour: Color, edge := 0) -> void:
	var origin := p+Vector2(-FACE.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x/2,size*0.34)
	if edge>0:
		draw_string_outline(FACE,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,edge,DARK)
	draw_string(FACE,origin,text,HORIZONTAL_ALIGNMENT_LEFT,-1,size,colour)


func _pill(p: Vector2, w: float, h: float, tint: Color, outline: Color) -> void:
	var half := (w-h)*0.5
	for part in 3:
		var col: Color = [Color(0.01,0.07,0.12,0.54),outline,tint][part]
		var point := p+Vector2(0,5 if part==0 else 0)
		var r := h*0.5 - (3 if part==2 else 0)
		draw_rect(Rect2(point-Vector2(half,r),Vector2(half*2,r*2)),col)
		for sign_x in [-1,1]:
			draw_circle(point+Vector2(half*sign_x,0),r,col,true,-1,true)


func _star(p: Vector2, r: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p+Vector2.from_angle(TAU*i/10-PI/2)*r*(1.0 if i%2==0 else 0.52))
	draw_colored_polygon(pts,col)


func _home(p: Vector2) -> void:
	_button(p,45,true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-28,-3),p-Vector2(0,27),p+Vector2(28,-3)]),CREAM)
	draw_rect(Rect2(p+Vector2(-19,-5),Vector2(38,26)),CREAM)
	draw_rect(Rect2(p+Vector2(-7,4),Vector2(14,18)),INK)


func _speaker(p: Vector2) -> void:
	_button(p,44,true)
	draw_rect(Rect2(p+Vector2(-23,-8),Vector2(15,16)),CREAM)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-17,0),p+Vector2(1,-21),p+Vector2(1,21)]),CREAM)
	if view.journal.sound:
		for r in [12,22]:
			draw_arc(p,r,-0.88,0.88,12,CREAM,4,true)
	else:
		for i in [-1,1]:
			draw_line(p+Vector2(9,i*9),p+Vector2(26,-i*9),CORAL,4,true)


func _pips(p: Vector2, count: int, got: int, active: int=-1) -> void:
	for i in count:
		var pt := p+Vector2(21*(i-(count-1)*0.5),0)
		if i<got:
			_star(pt,9,GOLD)
		else:
			draw_circle(pt,6,CREAM if i==active else Color("#78a7ae"),i==active,-1 if i==active else 2,true)


func _map() -> void:
	var progress = view.journal
	var pulse := 0.0 if progress.reduced_motion else sin(view.clock*2.1)
	_pill(Vector2(139,77),175,66,INK,GOLD)
	_star(Vector2(87,76),21,GOLD)
	_label(Vector2(159,76),str(progress.total())+" / 23",28,CREAM)
	_speaker(view.SOUND)
	_label(Vector2(640,99),"Lantern Cove",81,GOLD,18)
	_label(Vector2(640,93),"Lantern Cove",81,CREAM,7)
	for side in [-1,1]:
		_star(Vector2(346 if side==-1 else 934,86),16+3*pulse,GOLD)
	for i in 4:
		var p: Vector2 = MAP.CENTRES[i]+Vector2(0,122)
		var count: int = Journal.LENGTHS[i]
		var cleared: bool = progress.marks[i] == count
		var focus: bool = i==view._selected
		_pill(p,252,87,INK if not cleared else Color("#05645c"),GOLD if focus or cleared else MINT)
		_label(p-Vector2(0,12),view.TITLES[i],26,CREAM)
		_pips(p+Vector2(0,19),count,progress.marks[i])
		if cleared:
			_star(p+Vector2(100,-36),20,GOLD)
		if view.current.reward==i and view.sparkle>0:
			for j in 12:
				var t: float = 1.0-view.sparkle/1.85
				var offset := Vector2.from_angle(TAU*j/12)*(72+t*64)
				_star(p+Vector2(0,-123)+offset,12*(1-t),GOLD)
	_pill(view.CONTINUE,280,72,GOLD,CREAM)
	var pt: Vector2 = view.CONTINUE
	draw_colored_polygon(PackedVector2Array([pt+Vector2(-88,-15),pt+Vector2(-88,15),pt+Vector2(-63,0)]),INK)
	var done: int = progress.marks[view._selected]
	_label(pt+Vector2(17,0),"Play again" if done==Journal.LENGTHS[view._selected] else ("Continue" if done>0 else "Play"),28,INK)
	for i in 2:
		var on: bool = progress.reduced_motion if i==0 else progress.eco
		var p: Vector2 = view.MOTION if i==0 else view.ECO
		_pill(p,259,66,INK,MINT if on else Color("#649aab"))
		_label(p-Vector2(24,0),"Less motion" if i==0 else "Battery saver",22,CREAM)
		draw_line(p+Vector2(70,0),p+Vector2(99,0),MINT if on else Color("#537888"),25,true)
		draw_circle(p+Vector2(99 if on else 70,0),12,GOLD if on else CREAM,true,-1,true)
	if not view.saved:
		_label(Vector2(640,698),"Progress could not be saved",19,CREAM,5)


func _draw() -> void:
	if not is_instance_valid(view.current):
		return
	if view.activity<0:
		_map()
	else:
		_pill(Vector2(640,65),668,68,Color("#0a3949"),GOLD)
		_label(Vector2(467,63),view.TITLES[view.activity],26,CREAM)
		_home(view.HOME)
		_pips(Vector2(811,65),Journal.LENGTHS[view.activity],view.journal.marks[view.activity],view.current_round)
		if view.activity!=0:
			_arrow(UNDO,false,true)
			_bulb()
		if view.sparkle>0 and not view.journal.reduced_motion:
			for i in 14:
				var t := 1.0-float(view.sparkle)/1.2
				var p := Vector2(100+(i%7)*180,183-i%2*28-86*t)
				_star(p,11*sin(t*PI),GOLD if i%2 else MINT)
	if view._fade!=0:
		draw_rect(Rect2(0,0,1280,720),Color(DARK,absf(view._fade)))
