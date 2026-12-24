extends "res://app/interface.gd"
## A flat overlay keeps text sharp with reduced 3D resolution.
const Guide = preload("res://festival/festival.gd")
const Rule = preload("res://festival/challenge.gd")


func _draw() -> void:
	var i: int=view.room
	var colour:=Color(Guide.TINT[i])
	if view.mode==view.GAME:
		_board(i)
		return
	_pill(Guide.DOOR,183,76,INK,CREAM)
	_label(Guide.DOOR,"‹  Village" if view.mode==view.ROAM else "‹  Back",28,CREAM)
	_pill(Vector2(640,64),396,76,INK,colour)
	if view.mode==view.ROAM:
		_label(Vector2(640,62),Guide.ROOMS[i],35,CREAM)
		_pill(Guide.LIST,195,76,INK,GOLD)
		_label(Guide.LIST,"Rooms  ›",29,CREAM)
		var offset:=0.0 if view.reduced_motion else sin(view.clock*3)*6
		var p: Vector2=view.actor_point()-Vector2(0,143+offset)
		_button(p,29,true)
		if view.chapter==4:
			_heart(p,1.03,true)
		else:
			_label(p,"!",38,GOLD)
		for j in 3:
			if not (view.seen & (1<<j)):
				var pt:Vector2=view.trinket(j)+Vector2(34,-42-offset)
				_star(pt,15,INK)
				_star(pt,12,GOLD)
				_star(pt+Vector2(15,-10),6,CREAM)
		_pill(view.TALK,324,85,GOLD,CREAM)
		var title: String=("Meet " if view.chapter==0 else "Help ")+Guide.CAST[i]
		_label(view.TALK,"Play again" if view.chapter==4 else title,33,INK)
		_pill(view.LESSON,340,85,INK,MINT)
		_label(view.LESSON,view.lesson_name+"  ›",30,CREAM)
		if view._pop>0:
			var item:String=[view.PICTURES[i],Guide.ICON[i],"lantern"][view._station]
			var nameplate:String=item.left(1).to_upper()+"  "+item
			if view.seen==7:
				nameplate="All three!"
			_pill(Vector2(640,576),237,64,INK,GOLD)
			_label(Vector2(640,576),nameplate,30,CREAM)
		_pill(Vector2(640,647),214,57,INK,CREAM)
		for j in 3:
			_star(Vector2(582+58*j,647),19,GOLD if view.seen & (1<<j) else Color("#547988"))
	else:
		var win: bool=view.mode==view.WIN
		_label(Vector2(640,62),Guide.GAMES[i],35,CREAM)
		var lines:Array=Guide.ENDINGS[i] if win else Guide.STORY[i]
		_pill(Vector2(518,611),641,127,INK,colour)
		_label(Vector2(518,589),lines[0],29,GOLD)
		_label(Vector2(518,633),lines[1],24,CREAM)
		if view.sound:
			_arrow(Guide.RETELL,false,true,1.05)
		_pill(Guide.NEXT,288,98,GOLD,CREAM)
		var action: String="Resume" if view.chapter in [2,3] else "Play"
		if win:
			action="Parade" if view.lamps==6 else "Back"
		_label(Guide.NEXT,action+"  ›",37,DARK)


func _board(i:int) -> void:
	_pill(Vector2(640,64),699,71,INK,GOLD)
	_label(Vector2(450,63),Guide.GAMES[i],27,CREAM)
	_home(view.LEAVE)
	_arrow(UNDO,false,true)
	_bulb()
	_label(Vector2(778,63),"Step "+str(view.stage+1),26,MINT)
	_pips(Vector2(902,64),3,view.stage+int(view.success>0),view.stage)
	var line: String=Guide.TASK[i]
	if view.success>0:
		line=["You did it!","Wonderful!","Lantern ready!"][view.stage]
	elif view.miss>0:
		line="Try another pair" if i==Rule.PAIRS else "Let’s try again"
	elif i==Rule.DANCE and view._showing:
		line="Watch the lights!"
	elif i==Rule.WORDS:
		line=Guide.CUES[view.stage]
		if not view.sound or view.hint>0:
			line="Finish the word    "+Guide.WORDS[view.stage]
	_pill(Vector2(730,153),694,68,Color("#0b4354"),MINT if view.success<=0 else GOLD)
	_label(Vector2(730,153),line,32,GOLD if view.success>0 else CREAM)
	# The pointer also tells the beat without relying on colour.
	if i==Rule.DANCE and view._showing and view.cue>=0:
		var target:Vector2=view.choice_position(view.cue)-Vector2(0,154)
		draw_colored_polygon(PackedVector2Array([target+Vector2(-27,-21),target+Vector2(27,-21),target+Vector2(0,12)]),GOLD)
		_star(target-Vector2(0,29),18,CREAM)
	var repeat: String="Hint"
	if i==Rule.DANCE:
		repeat="Watch"
	elif i==Rule.WORDS and view.sound:
		repeat="Listen"
	_pill(view.REPEAT,159,77,GOLD,CREAM)
	_label(view.REPEAT,repeat,29,DARK)
