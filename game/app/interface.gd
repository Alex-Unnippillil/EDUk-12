extends "res://ui/controls.gd"
## High-contrast symbols stay at design resolution when the 3D resolution changes.
const FACE := preload("res://fonts/Nunito_700Bold.ttf")
const MINT := Color("#9df5c7")
const CORAL := Color("#ff8261")
const DARK := Color("#082939")
const Festival = preload("res://festival/festival.gd")
const Visit = preload("res://app/visit.gd")
const MAP = preload("res://app/islands.gd")
const Dress = preload("res://app/wardrobe.gd")
const Studio = preload("res://app/studio.gd")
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
	_label(Vector2(159,76),str(progress.total())+" / "+str(Journal.CAP),28,CREAM)
	_speaker(view.SOUND)
	_label(Vector2(640,99),"Lantern Cove",81,GOLD,18)
	_label(Vector2(640,93),"Lantern Cove",81,CREAM,7)
	for side in [-1,1]:
		_star(Vector2(346 if side==-1 else 934,86),16+3*pulse,GOLD)
	for i in MAP.CENTRES.size():
		var p: Vector2 = MAP.CENTRES[i]+Vector2(0,84)
		var count: int = Journal.LENGTHS[i]
		var cleared: bool = progress.marks[i] == count
		var focus: bool = i==view._selected
		_pill(p,188,79,INK if not cleared else Color("#05645c"),GOLD if focus or cleared else MINT)
		_label(p-Vector2(0,12),view.TITLES[i],23,CREAM)
		if i<4:
			_pips(p+Vector2(0,19),count,progress.marks[i])
		else:
			_star(p+Vector2(-38,17),11,GOLD)
			_label(p+Vector2(11,17),"%d / %d"%[progress.marks[i],count],21,MINT)
		if cleared:
			_star(p+Vector2(74,-32),20,GOLD)
		if view.current.reward==i and view.sparkle>0 and not progress.reduced_motion:
			for j in 12:
				var t: float = 1.0-view.sparkle/1.85
				var offset := Vector2.from_angle(TAU*j/12)*(72+t*64)
				_star(p+Vector2(0,-123)+offset,12*(1-t),GOLD)
	_style_button(view.OUTFIT,248,84)
	var pt: Vector2 = view.CONTINUE
	_pill(pt,393,100,GOLD,CREAM)
	draw_colored_polygon(PackedVector2Array([pt+Vector2(-148,-18),pt+Vector2(-148,18),pt+Vector2(-119,0)]),INK)
	_label(pt+Vector2(20,0),"Explore village",36,INK)
	for i in 2:
		var on: bool = progress.reduced_motion if i==0 else progress.eco
		var p: Vector2 = view.MOTION if i==0 else view.ECO
		_pill(p,259,66,INK,MINT if on else Color("#649aab"))
		_label(p-Vector2(24,0),"Less motion" if i==0 else "Battery saver",22,CREAM)
		draw_line(p+Vector2(70,0),p+Vector2(99,0),MINT if on else Color("#537888"),25,true)
		draw_circle(p+Vector2(99 if on else 70,0),12,GOLD if on else CREAM,true,-1,true)
	_room_button(Festival.MENU_LAMPS,326,57)
	if not view.saved:
		_label(Vector2(255,682),"Progress could not be saved",20,CREAM,5)


func _style_button(point: Vector2, w: float, h: float) -> void:
	_pill(point,w,h,INK,MINT)
	var anchor := point+Vector2(-w*0.29,0)
	for i in 5:
		draw_circle(anchor+Vector2.from_angle(i*TAU/5.0)*13,9,Color(Dress.COLOURS[view.journal.colour]),true,-1,true)
	draw_circle(anchor,9,GOLD,true,-1,true)
	_label(point+Vector2(23,0),"Outfit",27,CREAM)


func _studio() -> void:
	var scene = view.current
	_pill(Vector2(640,68),410,76,INK,GOLD)
	_label(Vector2(640,68),"Dress up Pip",42,CREAM)
	_arrow(Vector2(94,73),false,true)
	_pill(Vector2(348,569),287,76,INK,MINT)
	_label(Vector2(348,569),Dress.TITLES[scene.look],35,CREAM)
	for i in Dress.COLOURS.size():
		var p := Studio.chip(i)
		draw_circle(p,40,INK,true,-1,true)
		draw_circle(p,34,Color(Dress.COLOURS[i]),true,-1,true)
		if i==scene.colour:
			draw_arc(p,37,0,TAU,40,CREAM,5,true)
			draw_polyline(PackedVector2Array([p+Vector2(-15,0),p+Vector2(-4,11),p+Vector2(16,-12)]),INK,7,true)
	_pill(Studio.SAVE,292,76,GOLD,CREAM)
	_label(Studio.SAVE,"Wear it!",34,INK)


func _room_button(p:Vector2,w:int,h:int) -> void:
	_pill(p,w,h,INK,GOLD)
	_star(p-Vector2(w*.36,0),18,GOLD)
	_label(p+Vector2(18,0),"Rooms   %d / 6"%view.journal.lamps(),26,CREAM)


func _rooms() -> void:
	_pill(Festival.DOOR,170,73,INK,CREAM)
	_label(Festival.DOOR,"‹  Back",27,CREAM)
	_label(Vector2(640,55),"Village rooms",51,CREAM,10)
	for i in 6:
		var p:=Festival.portrait(i)+Vector2(0,97)
		var progress:int=view.journal.chapters[i]
		var tint:=Color(Festival.TINT[i])
		_pill(p,341,65,INK,GOLD if progress==4 else tint)
		_label(p-Vector2(0,10),Festival.CAST[i]+"  •  "+Festival.ROOMS[i],23,CREAM)
		_pips(p+Vector2(0,16),3,maxi(0,progress-1),progress-1)
	var count:int=view.journal.lamps()
	var unlocked:=count==6
	_pill(Festival.LIST_PLAY,449,84,GOLD if unlocked else INK,CREAM if unlocked else GOLD)
	_label(Festival.LIST_PLAY,"Play the parade  ›" if unlocked else "Lantern parade   %d / 6"%count,32,INK if unlocked else GOLD)


func _parade() -> void:
	_label(Vector2(640,62),"Six lanterns, six friends!",48,GOLD,10)
	_pill(Vector2(640,652),354,88,GOLD,CREAM)
	_label(Vector2(640,652),"Back  ›",36,INK)


func _village() -> void:
	_room_button(Festival.LANTERN,242,73)
	_pill(Vector2(107,74),154,73,INK,GOLD)
	_label(Vector2(107,74),"Map",27,CREAM)
	_pill(view.FRIENDS,285,75,INK,MINT)
	_heart(Vector2(545,72),1.32,true)
	_label(Vector2(668,74),"Friends  %d / 3"%view.journal.quests.count(Journal.DONE),26,CREAM)
	_style_button(Vector2(1166,74),187,73)


func _cinema() -> void:
	var item: int = view.current.earned
	var title: String = "Welcome to Lantern Cove" if item<0 else view.TITLES[item]+" complete!"
	_label(Vector2(640,87),title,49,CREAM,12)
	_pill(Vector2(1112,633),193,64,INK,GOLD)
	_label(Vector2(1112,633),"Skip   »",26,CREAM)


func _book() -> void:
	_arrow(UNDO,false,true)
	_pill(Vector2(640,74),440,86,INK,GOLD)
	_label(Vector2(640,74),"Village friends",44,CREAM)
	for i in 3:
		var p := Visit.slot(i)+Vector2(0,194)
		var status: int=view.journal.quests[i]
		var color := Color(Visit.TINT[i])
		_pill(p,327,102,INK,color)
		_label(p-Vector2(0,17),Visit.NAMES[i],36,CREAM)
		_label(p+Vector2(0,22),Visit.GAMES[i],25,MINT)
		var tag: String=["Help","Try again","Play again"][status]
		_pill(p+Vector2(0,92),205,68,color,CREAM)
		_label(p+Vector2(0,91),tag,28,DARK)


func _quest() -> void:
	var k: int=view._pal
	var won: bool=view._reward
	var accent := Color(Visit.TINT[k])
	var lines: Array=Visit.THANKS[k] if won else Visit.REQUESTS[k]
	_arrow(UNDO,false,true)
	_pill(Vector2(337,610),267,79,INK,accent)
	_label(Vector2(337,609),Visit.NAMES[k],40,CREAM)
	# A warm, rounded note floats alongside the actual animated character.
	var note := StyleBoxFlat.new()
	note.bg_color=Color("#fff7df")
	note.border_color=accent
	note.set_border_width_all(7)
	note.set_corner_radius_all(53)
	note.shadow_color=Color(0.01,0.07,0.12,0.35)
	note.shadow_offset=Vector2(0,9)
	note.shadow_size=4
	draw_style_box(note,Rect2(619,153,592,300))
	draw_colored_polygon(PackedVector2Array([Vector2(623,311),Vector2(571,274),Vector2(623,259)]),accent)
	_pill(Vector2(915,170),448,82,INK,accent)
	_label(Vector2(915,168),"Thank you!" if won else Visit.GAMES[k],42,CREAM)
	for i in 2:
		_label(Vector2(915,289+66*i),lines[i],38 if won else 40,DARK)
	_pill(Visit.START,315,96,GOLD,CREAM)
	var caption := "Village" if won else ("Play again" if view.journal.quests[k]==Journal.DONE else "Let’s help!")
	_label(Visit.START,caption,38,DARK)
	if view.journal.sound:
		_speaker(Visit.VOICE)
	else:
		_button(Visit.VOICE,45,true)
		_heart(Visit.VOICE,1.45,true)
	if won:
		_pill(Vector2(907,651),220,66,INK,MINT)
		_label(Vector2(907,651),"Play again",28,CREAM)
		if view.sparkle>0 and not view.journal.reduced_motion:
			var t: float=1.0-view.sparkle/2.4
			for i in 26:
				var u := fposmod(t+i*0.213,1.0)
				var x := 332+sin(i*5.92+u*0.6)*(180+81*sin(u*PI))
				var point := Vector2(x,563-492*u)
				var size := (9+4*sin(float(i)))*sin(u*PI)
				_star(point,size,GOLD if i%2==0 else accent)


func _draw() -> void:
	if not is_instance_valid(view.current):
		return
	if view.activity==view.MENU:
		_map()
	elif view.activity==view.STYLE:
		_studio()
	elif view.activity==view.VILLAGE:
		_village()
	elif view.activity==view.CINEMA:
		_cinema()
	elif view.activity==view.ALBUM:
		_rooms()
	elif view.activity==view.PARADE:
		_parade()
	elif view.activity==view.ROOM:
		if not view.saved:
			_label(Vector2(640,701),"Progress could not be saved",19,CREAM,6)
	elif view.activity==view.BOOK:
		_book()
	elif view.activity==view.QUEST:
		_quest()
	elif view.activity==view.ALPHABET:
		_arrow(UNDO,false,true)
		_pill(Vector2(640,69),486,83,INK,GOLD)
		_label(Vector2(640,69),"Choose a letter",42,CREAM)
		_label(Vector2(640,664),view.TITLES[view._literacy]+"   •   %d / 26"%view.journal.marks[view._literacy],28,CREAM,7)
	else:
		_pill(Vector2(640,65),668,68,Color("#0a3949"),GOLD)
		var mini_game: bool=view.activity==view.PLAY
		var title: String=Visit.GAMES[view._pal] if mini_game else view.TITLES[view.activity]
		_label(Vector2(467,63),title,26,CREAM)
		_home(view.HOME)
		if mini_game:
			_heart(Vector2(749,65),1.03,true)
			_label(Vector2(837,65),Visit.NAMES[view._pal],29,CREAM)
		elif view.activity>=4:
			_pill(view.AZ,243,72,MINT,CREAM)
			_label(view.AZ,"A–Z    %d / 26"%view.journal.marks[view.activity],27,DARK)
		else:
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
