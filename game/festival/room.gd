extends Node3D
## Free flight, conversations, cutscenes and puzzle play share one room.
## The child can always back out. Finished stages are saved before the camera moves.
signal exit_requested
signal open_book
signal lesson(id:int)
signal parade
signal placed
signal checkpoint(step:int)
signal changed

const Guide = preload("res://festival/festival.gd")
const Props = preload("res://festival/props.gd")
const Rule = preload("res://festival/challenge.gd")
const Toy = preload("res://world/toys.gd")
const Friend = preload("res://village/friend.gd")
const Actor = preload("res://world/firefly_actor.gd")
const Dress = preload("res://app/wardrobe.gd")
const BASE := Vector3(-2.66,.143,-.32)
const LESSON := Vector2(1030,641)
const TALK := Vector2(259,641)
const HINT := Vector2(1177,90)
const RESET := Vector2(103,90)
const LEAVE := Vector2(640,65)
const REPEAT := Vector2(151,576)
const PICTURES := ["fish","yoyo","egg","pear","moon","cat"]
const STATIONS := [Vector3(-5.93,1.71,1.04),Vector3(5.93,1.71,1.04),Vector3(0,2.16,-3.53)]
const NONE := -99
enum { ROAM, ASK, GAME, WIN }
var mode := ROAM
var room := 0
var chapter := 0
var lamps := 0
var look := 0
var sound := true
var reduced_motion := false
var lesson_name := ""
var point := Vector2(1.37,2.05)
var timer := 0.0
var clock := 0.0
var seen := 0
var resident: Friend
var rule: Rule
var stage := 0
var miss := 0.0
var success := 0.0
var hint := 0.0
var dance := 0.0
var cue := -1
var idle := 0.0
var _pilot := Actor.new()
var _lamp: Node3D
var _stars: Array[Node3D]=[]
var _stations: Array[Node3D]=[]
var _bunting: Array[Node3D]=[]
var _bloom:=0.0
var _redraw:=0.0
var _shadow: Node3D
var _contact: Node3D
var _marker: Node3D
var _token: Node3D
var _display: Node3D
var _illustration: Node3D
var _answer_group: Node3D
var _buttons: Array[Node3D]=[]
var _halos: Array[Node3D]=[]
var _held := {}
var _finger := NONE
var _pressed := NONE
var _start := Vector2.ZERO
var _drag := false
var _go := false
var _goal := Vector2.ZERO
var _velocity := Vector2.ZERO
var _centre := Vector2.ZERO
var _response := 0.0
var _station := -1
var _pop := 0.0
var _word_wait := 0.0
var _spoken := false
var _showing := false
var _intro_start := Vector3.ZERO
var _resident_start := BASE
var _start_camera := Vector3.ZERO
var _start_aim := Vector3.ZERO
var _aim := Vector3.ZERO
@onready var cam: Camera3D = $Camera
@onready var pip: Node3D = $Pip
@onready var voice: AudioStreamPlayer = $Voice
@onready var ui: Node2D = $Overlay/RoomUI


func _ready() -> void:
	var set_dressing: Node3D=load("res://festival/art/"+Guide.SETS[room]+".glb").instantiate()
	add_child(set_dressing)
	resident=Friend.new()
	resident.kind=room+3
	resident.head_pitch=-.24
	resident.reduced_motion=reduced_motion
	resident.position=BASE
	resident.scale=Vector3.ONE*1.24
	add_child(resident)
	resident.greet()
	Dress.dress(pip,look)
	_pilot.setup(pip)
	pip.scale=Vector3.ONE*1.65
	_shadow=_shade(Vector3.ZERO,Vector2(1.77,1.1))
	_contact=_shade(BASE+Vector3.UP*.026,Vector2(2.78,1.87))
	_marker=Guide.ring(self,.395,"#fff5a2")
	for i in 3:
		var display:=Props.node(self,STATIONS[i])
		_stations.append(display)
		if i==2:
			_lamp=Guide.lantern(display,room,chapter==4)
			_lamp.scale=Vector3.ONE*1.28
		else:
			# Small, tactile discoveries on either side of the rug.
			Toy.ball(display,Vector3(0,-.57,0),Vector3(.76,.155,.67),"#ffc262")
			Toy.ball(display,Vector3(0,-.84,0),Vector3(.59,.352,.524),"#a04c3a")
			Toy.ball(display,Vector3(0,-1.28,0),Vector3(.39,.51,.39),"#824535")
			var toy:=Props.node(display)
			if i==0:
				var picture: String=PICTURES[room]
				var kit=preload("res://literacy/field_kit.gd")
				var picture_model:=kit.safari(toy,picture)
				toy.scale=Vector3.ONE*.0048
				picture_model.rotation.z=.09
			else:
				Toy.piece(toy,Guide.ICON[room],Vector3(0,.084,0),.544,Guide.TINT[room])
				for side in [-1,1]:
					Toy.ball(toy,Vector3(.127*side,.12,.146),Vector3(.052,.072,.05),Props.COCOA)
					Toy.ball(toy,Vector3(.124*side,.151,.193),Vector3.ONE*.018,Props.CREAM)
					Toy.ball(toy,Vector3(.181*side,.01,.139),Vector3(.066,.029,.033),Props.ROSE)
	for i in 16:
		_stars.append(Toy.piece(self,"star",Vector3.ZERO,.07,Props.GOLD if i%2 else Props.CREAM))
	_lighting()
	_hang_garland()
	_centre=point
	_roam(0)
	_pose(0)


func _hang_garland() -> void:
	# A completed search decorates the window, even after changing rooms.
	var tile=preload("res://literacy/letter_tiles.gd")
	for side in [-1,1]:
		var anchor:=Props.node(self,Vector3(4.81*side,4.51,-3.099))
		var cord: Array=[]
		for i in 17:
			var u:=i/16.0
			cord.append(Vector2((u-.5)*4.48,-.525*sin(PI*u)))
		tile.cord(anchor,cord,0,.024,"#864737")
		for j in 5:
			var pos:Vector2=cord[2+j*3]
			var ornament:=Props.node(anchor,Vector3(pos.x,pos.y-.123,.06))
			if j%2:
				Toy.piece(ornament,"star",Vector3.ZERO,.187,"#fff09f")
			else:
				var flag:=Toy.piece(ornament,"triangle",Vector3.ZERO,.213,Guide.TINT[(room+j)%6])
				flag.rotation.z=PI
				flag.scale.y*=1.23
				Toy.ball(ornament,Vector3(0,.045,.041),Vector3.ONE*.054,Props.CREAM)
			_bunting.append(ornament)
		anchor.visible=seen==7 or chapter==4


func _shade(at:Vector3,extent:Vector2) -> Node3D:
	var mesh:=PlaneMesh.new()
	mesh.size=extent
	var paint:=ShaderMaterial.new()
	paint.shader=preload("res://village/soft_shadow.gdshader")
	mesh.material=paint
	var plane:=MeshInstance3D.new()
	plane.mesh=mesh
	plane.position=at
	plane.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(plane)
	return plane


func _lighting() -> void:
	# Additive warm halos with depth testing avoid full-screen bloom.
	var gradient:=Gradient.new()
	gradient.offsets=PackedFloat32Array([0,.3,.62,1])
	gradient.colors=PackedColorArray([Color(1,.91,.48,.6),Color(1,.75,.3,.24),Color(1,.36,.09,.089),Color(1,.36,.09,0)])
	var tex:=GradientTexture2D.new()
	tex.gradient=gradient
	tex.width=64
	tex.height=64
	tex.fill=GradientTexture2D.FILL_RADIAL
	tex.fill_from=Vector2(.5,.5)
	tex.fill_to=Vector2(1,.5)
	var shade:=StandardMaterial3D.new()
	shade.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	shade.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	shade.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
	shade.albedo_texture=tex
	var quad:=QuadMesh.new()
	quad.size=Vector2(2.86,2.86)
	quad.material=shade
	for x in [-6.83,-2.69,2.69,6.83]:
		var glow:=MeshInstance3D.new()
		glow.mesh=quad
		glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		glow.position=Vector3(x,3.28,-3.76)
		glow.rotation.x=-.49
		add_child(glow)


func _camera(at:Vector3,eye:Vector3) -> void:
	_aim=at
	cam.position=eye
	cam.look_at(at)


func _clamp(p:Vector2) -> Vector2:
	return p.clamp(Vector2(-4.68,-2.57),Vector2(4.68,3.88))


func _to_floor(p:Vector2) -> Vector2:
	var ray:=cam.project_ray_normal(p)
	var origin:=cam.project_ray_origin(p)
	var at:=origin+ray*((.15-origin.y)/minf(-.005,ray.y))
	return _clamp(Vector2(at.x,at.z))


func _move(p:Vector2) -> void:
	_goal=_to_floor(p)
	_go=true


func _roam(dt:float) -> void:
	var direction:=Vector2(float(_held.has(KEY_RIGHT) or _held.has(KEY_D))-float(_held.has(KEY_LEFT) or _held.has(KEY_A)),
		float(_held.has(KEY_DOWN) or _held.has(KEY_S))-float(_held.has(KEY_UP) or _held.has(KEY_W))).normalized()
	if direction!=Vector2.ZERO:
		_go=false
	if _go:
		direction=(_goal-point).normalized()
	_velocity=_velocity.move_toward(direction*5.84,dt*28.0)
	var shift:=_velocity*dt
	if _go and (point.distance_to(_goal)<.08 or shift.length()>=point.distance_to(_goal)):
		_go=false
		point=_goal
		_velocity=Vector2.ZERO
	else:
		point=_clamp(point+shift)
	var at:=Vector3(point.x,1.363,point.y)
	var distance:=at.distance_to(BASE+Vector3.UP*1.22)
	var rise:=2.37*(1-smoothstep(.27,1.86,distance))
	pip.position=at+Vector3.UP*(rise+(.097*sin(clock*2.58) if not reduced_motion else 0.0))
	pip.rotation=Vector3(.092,_velocity.x*.13,0)
	pip.scale=Vector3.ONE*1.65
	_pilot.bank=_velocity.x/6.0
	_pilot.aim=_velocity/6.0
	_marker.position=Vector3(_goal.x,.221,_goal.y)
	_marker.visible=_go
	_centre=_centre.lerp(point,1-exp(-dt*5))
	var target:=Vector3(0,1.32,.32)
	var distance_back:=14.85
	if not reduced_motion:
		target+=Vector3(.207*_centre.x,0,.323*_centre.y)
		distance_back-=.153*_centre.length()
	_camera(target,target+Vector3(0,.556,.831)*distance_back)
	resident.gaze_at(Vector2(at.x-BASE.x,-at.z)*.31)
	resident.rotation.y=clampf((at.x-BASE.x)*.09,-.47,.47)
	resident.position=BASE
	_lamp.visible=true
	_lamp.position=Vector3.ZERO
	_lamp.scale=Vector3.ONE*1.28
	_lamp.rotation=Vector3.ZERO


func _cancel() -> void:
	_pressed=NONE
	_finger=NONE
	_drag=false
	_held.clear()
	_go=false
	_velocity=Vector2.ZERO


func _notification(what:int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_DISABLED:
		_cancel()


func _set_mode(next:int) -> void:
	_cancel()
	voice.stop()
	_word_wait=0
	_spoken=false
	timer=0
	mode=next
	for j in 2:
		_stations[j].visible=mode==ROAM
	_marker.visible=false
	_pop=0
	resident.dancing=0
	resident.stride=0
	changed.emit()
	ui.queue_redraw()


func _discover(i:int) -> void:
	var before:=seen
	seen|=1<<i
	if seen==7 and before!=7:
		_bloom=1.5
		for flag in _bunting:
			flag.get_parent().visible=true
		resident.cheer()
	_station=i
	_pop=1.85
	resident.listen()
	placed.emit()
	_goal=_clamp(Vector2(STATIONS[i].x,STATIONS[i].z))
	_go=true
	ui.queue_redraw()


func actor_point() -> Vector2:
	return cam.unproject_position(resident.position+Vector3.UP*1.69)


func trinket(i:int) -> Vector2:
	return cam.unproject_position(STATIONS[i])


func talk() -> void:
	_intro_start=pip.position
	_resident_start=resident.position
	_start_camera=cam.position
	_start_aim=_aim
	_set_mode(ASK)
	_lamp.visible=false
	resident.greet()
	placed.emit()
	_token=Props.node(self)
	# Show a physical clue to the task while the camera closes in.
	match room:
		0: Props.parcel(_token,2)
		1:
			for s in [-1,1]:
				Toy.piece(_token,"heart",Vector3(s*48,0,0),53,Props.ROSE)
		2: Props.muffin(_token,Vector3.ZERO,Props.ROSE)
		3: Props.plant(_token,2,"#ff72b4")
		4: preload("res://literacy/field_kit.gd").safari(_token,"cat")
		5:
			for j in 3:
				Toy.piece(_token,Props.SHAPES[j],Vector3((j-1)*67,0,0),32,Props.COLOURS[j])
	_cut(0)


func _say() -> void:
	_spoken=true
	if not sound:
		return
	var key: String=""
	if mode in [ASK,WIN]:
		key=("wish" if mode==ASK else "glow")+str(room)
	elif mode==GAME and room==Rule.WORDS:
		key="read"+Guide.WORDS[stage]
	if not key.is_empty():
		voice.stream=load("res://audio/"+key+".wav")
		voice.play()


func _cut(dt:float) -> void:
	var win:=mode==WIN
	var t:=0.0 if reduced_motion else timer
	var glide:=1.0 if reduced_motion else smoothstep(0,1.25,t)
	var focus:=Vector3(-.57,1.31,.08)
	var eye:=Vector3(-.85+.47*sin(t*.74),3.19,7.81)
	_camera(_start_aim.lerp(focus,glide),_start_camera.lerp(eye,glide))
	if not _spoken and timer>=.19:
		_say()
	var join:=1.0 if reduced_motion else smoothstep(.11,1.69,timer)
	var to:=Vector3(.941,1.88,.16)
	# On the way back from a puzzle Pip swoops across the foreground,
	# leaving the top of the frame clear for the lantern and caption.
	var arc:=Vector3(0,-1.38,1.64) if win else Vector3(0,.51,.71)
	pip.position=_intro_start.lerp(to,join)+arc*sin(PI*join)+Vector3.UP*.083*sin(t*3.03)
	pip.rotation=Vector3(.22,-.54+.21*sin(t*2)+TAU*join if not reduced_motion else -.35,.0)
	pip.scale=Vector3.ONE*1.39
	_pilot.bank=0
	_pilot.aim=Vector2(-1,.23)
	resident.position=_resident_start.lerp(Vector3(-1.96,.15,-.15),glide)
	resident.rotation.y=.27+.136*sin(t*2.4)
	resident.stride=sin(PI*glide)
	resident.gaze_at(Vector2(.6,.26+.34*sin(t*2)))
	if timer-dt<1.32 and timer>=1.32:
		if win:
			resident.cheer()
		else:
			resident.listen()
	if timer-dt<3.78 and timer>=3.78:
		resident.greet()
	var lift:=smoothstep(1.34,2.82,t) if win else smoothstep(.91,2.07,t)
	if reduced_motion:
		lift=1.0
	if win:
		var dest:=Vector3(-.464,2.19,.19)
		_lamp.global_position=STATIONS[2].lerp(dest,lift)+Vector3.UP*(.34*sin(lift*PI)+.063*cos(t*3))
		_lamp.rotation.y=lift*TAU+.19*sin(t*2.2)
		_lamp.scale=Vector3.ONE*(1.03+.17*lift)
		resident.dancing=.69*smoothstep(1.9,3.1,t)
	else:
		var size: float=[.0056,.007,.0143,.0092,.0046,.0064][room]
		_token.position=Vector3(-.507,1.88+.34*lift+.121*sin(t*3),.369)
		_token.rotation=Vector3(-.1,.21*sin(t*2)+.24*sin(TAU*lift),.04*sin(t*2.2))
		_token.scale=Vector3.ONE*size*maxf(.001,lift)
		if room==Rule.DANCE:
			resident.dancing=.77*lift


func _free_board() -> void:
	if is_instance_valid(_display):
		_display.free()
	if is_instance_valid(_answer_group):
		_answer_group.free()
	_buttons.clear()
	_halos.clear()


func _return() -> void:
	_free_board()
	if is_instance_valid(_token):
		_token.free()
	_set_mode(ROAM)
	miss=0
	success=0
	hint=0
	_centre=point
	resident.greet()
	_roam(0)
	_pose(0)


func back() -> void:
	if mode==ROAM:
		exit_requested.emit()
	else:
		_return()


func _start_stage() -> void:
	_free_board()
	if is_instance_valid(_token):
		_token.free()
	stage=chapter if chapter in [1,2,3] else 1
	if chapter==0:
		chapter=1
		checkpoint.emit(1)
	stage-=1
	_round()


func _round() -> void:
	_free_board()
	rule=Rule.new(room,stage,chapter==4)
	_set_mode(GAME)
	idle=0
	miss=0
	success=0
	hint=0
	_response=0
	cue=-1
	dance=0
	_showing=false
	_camera(Vector3(.18,1.23,.2),Vector3(.18,4.33,10.12))
	resident.position=Vector3(-4.636,.143,.377)
	resident.rotation.y=.36
	resident.gaze_at(Vector2(.8,-.03))
	pip.position=Vector3(-3.77,3.42,-.44)
	pip.scale=Vector3.ONE*.91
	pip.rotation=Vector3(.118,.42,0)
	_lamp.visible=false
	_answer_group=Toy.panel(self,cam,Vector2(640,360),5.3)
	# Raised backboard shields the toys from the textured background.
	var width:=915 if room==Rule.PAIRS else 885
	Toy.raft(_answer_group,Vector3(92,-50,-167),width,515,"#1a5260")
	for i in rule.choices.size():
		var p:=choice_position(i)
		var holder:=Toy.panel(_answer_group,cam,p,4.95)
		var halo:=Toy.piece(holder,"circle",Vector3(0,0,-38),81 if room==Rule.PAIRS else 103,"#fff173")
		_halos.append(halo)
		var tile:=Props.node(holder)
		Props.choice(tile,rule,i,false)
		_buttons.append(tile)
	_refresh_prompt()
	if room==Rule.DANCE:
		_demo()
	if room==Rule.WORDS:
		_word_wait=.34
	_game(0)


func _refresh_prompt() -> void:
	if is_instance_valid(_display):
		_display.free()
	var p:=Vector2(730,248 if room==Rule.PAIRS else 302)
	_display=Toy.panel(self,cam,p,5.03)
	_illustration=Props.node(_display)
	Props.prompt(_illustration,rule)


func choice_position(i:int) -> Vector2:
	if room==Rule.PAIRS:
		var cols:=rule.choices.size()>>1
		return Vector2(733+(i%cols-(cols-1)*.5)*188,381+166*floori(float(i)/cols))
	return Vector2(733+(i-1)*259,529)


func _demo() -> void:
	_showing=true
	dance=.22+rule.order.size()*.89
	cue=-1
	resident.dancing=1
	idle=0


func help() -> void:
	if mode!=GAME or success>0 or miss>0:
		return
	if room==Rule.DANCE:
		_demo()
	elif room==Rule.WORDS:
		_word_wait=0
		_say()
	hint=3.41
	idle=0
	resident.listen()
	ui.queue_redraw()


func _pick(id:int) -> void:
	if _showing or miss>0 or success>0:
		return
	var outcome:=rule.attempt(id)
	if outcome==Rule.IGNORED:
		return
	placed.emit()
	idle=0
	hint=0
	_response=.34
	cue=id
	match outcome:
		Rule.TRY_AGAIN:
			miss=1.32 if room==Rule.PAIRS else .69
			resident.listen()
		Rule.SUCCESS:
			success=1.36 if not reduced_motion else .57
			voice.stop()
			_word_wait=0
			resident.cheer()
			if chapter==stage+1:
				chapter=stage+2
				if chapter==4:
					lamps+=1
					for flag in _bunting:
						flag.get_parent().visible=true
					_lamp.free()
					_lamp=Guide.lantern(_stations[2],room,true)
					_lamp.visible=false
				checkpoint.emit(chapter)
		Rule.MATCH:
			resident.greet()
	if room in [Rule.GROW,Rule.DANCE] or outcome==Rule.SUCCESS:
		_refresh_prompt()
	ui.queue_redraw()


func _win() -> void:
	_free_board()
	_start_camera=cam.position
	_start_aim=_aim
	_intro_start=pip.position
	_resident_start=resident.position
	_set_mode(WIN)
	_lamp.visible=true
	_cut(0)


func _game(dt:float) -> void:
	idle+=dt
	if _word_wait>0:
		_word_wait-=dt
		if _word_wait<=0:
			_say()
	if _showing:
		dance=maxf(0,dance-dt)
		var old_cue:=cue
		var progress:=rule.order.size()*.89-dance
		var index:=floori(progress/.89)
		cue=rule.order[index] if index>=0 and index<rule.order.size() and fmod(progress,.89)<.635 else -1
		if old_cue!=cue:
			ui.queue_redraw()
		if dance<=0:
			_showing=false
			resident.dancing=0
			cue=-1
			idle=0
			ui.queue_redraw()
	if miss>0:
		miss=maxf(0,miss-dt)
		if miss<=0:
			rule.reset_guess()
			cue=-1
			ui.queue_redraw()
	if success>0:
		success=maxf(0,success-dt)
		if success<=0:
			if stage==2:
				_win()
			else:
				stage+=1
				_round()
			return
	if idle>8.0 and success<=0:
		help()
	if success>0 and not reduced_motion:
		var lift:=1.0-clampf(success/1.36,0,1)
		_illustration.rotation.z=.078*sin(TAU*lift)*sin(PI*lift)
		_illustration.scale=Vector3.ONE*(1+.077*sin(PI*lift))
	var previous:=hint
	hint=maxf(0,hint-dt)
	if previous>0 and hint==0:
		ui.queue_redraw()
	_response=maxf(0,_response-dt)
	if _response<=0 and not _showing and miss<=0 and success<=0:
		cue=-1
	var suggestion:=rule.answer() if hint>0 and not _showing else -1
	for i in _buttons.size():
		var tile:=_buttons[i]
		var raised:=i==cue and miss<=0
		var known:bool=i in rule.moves or i==rule.first or i==rule.wrong
		var light:bool=i==suggestion
		var emphasis:=1.0
		if room==Rule.PAIRS:
			var turn:=0.0 if known else PI
			tile.rotation.y=turn if reduced_motion else move_toward(tile.rotation.y,turn,dt*12.9)
		if (room==Rule.GROW or room==Rule.PAIRS) and i in rule.moves:
			emphasis=.82
		if raised and not reduced_motion:
			emphasis=1.13
		tile.scale=Vector3.ONE*emphasis
		tile.position.y=17.0 if raised and not reduced_motion else 0.0
		tile.position.x=9.0*sin(timer*36) if miss>0 and i==cue and not reduced_motion else 0.0
		_halos[i].visible=raised or light
		var reach:=1.25 if raised else 1.09
		_halos[i].scale=Vector3.ONE*(81 if room==Rule.PAIRS else 103)*reach
		_halos[i].scale.z*=.19
		_halos[i].position.y=tile.position.y
	resident.gaze_at(Vector2((cue-1)*.7 if _showing and cue>=0 else .43+.21*cue,-.1))
	pip.position.y=3.42 if reduced_motion else 3.42+.069*sin(3.05*clock)
	_pilot.aim=Vector2(.69,-.31)


func _pose(dt:float) -> void:
	var t:=0.0 if reduced_motion else clock
	_bloom=maxf(0,_bloom-dt)
	if seen==7 or chapter==4:
		for j in _bunting.size():
			var wave:=0.0 if reduced_motion else sin(t*2.8+j*.62)
			var unfurl:=1.0 if reduced_motion else smoothstep(0,.67,1.5-_bloom-.07*j)
			_bunting[j].rotation.z=wave*(.09+.31*_bloom)
			_bunting[j].scale=Vector3.ONE*maxf(.01,unfurl)
	_pilot.pose(t,.92 if mode==WIN or success>0 else (.28+_velocity.length()*.11),reduced_motion)
	_shadow.position=Vector3(pip.position.x,.205,pip.position.z)
	_contact.position=resident.position+Vector3.UP*.026
	for i in _stations.size():
		var holder:=_stations[i]
		var response:=maxf(0,sin(PI*_pop/1.85)) if _station==i and not reduced_motion else 0.0
		holder.rotation.y=(TAU*smoothstep(.0,1.85,_pop) if response>0 else .0)+.137*sin(t+i)
		holder.position.y=STATIONS[i].y+.076*sin(t*2.2+i)+response*.314
	for i in _stars.size():
		var mote:=_stars[i]
		mote.visible=not reduced_motion and (mode!=GAME or success>0)
		if not mote.visible:
			continue
		var u:=fposmod(t*.48+.293*i,1)
		var a:=i*2.39+.69*t
		var home:=Vector3(0,1.4,-1)
		var span:=5.41
		if mode==ASK or mode==WIN:
			home=Vector3(-.55,1.22,.28)
			span=1.15+u
		elif mode==GAME:
			home=resident.position+Vector3.UP*.68
			span=1.19
		elif _bloom>0:
			home=Vector3(0,1.4,-3)
			span=2.6+u*3.76
		elif _pop>0:
			home=STATIONS[_station]-Vector3.UP*.779
			span=.9
		mote.position=home+Vector3(cos(a)*span,2.57*u,.55*sin(a))
		mote.scale=Vector3.ONE*(.034 if mode==ROAM and _pop==0 else .097)*maxf(.01,sin(PI*u))
		mote.rotation.z=t+i


func _process(dt:float) -> void:
	timer+=dt
	clock+=dt
	var was_open:=_pop>0
	_pop=maxf(0,_pop-dt)
	if was_open and _pop<=0:
		ui.queue_redraw()
	match mode:
		ROAM:
			_roam(minf(dt,.12))
			_redraw-=dt
			if _redraw<=0 and not reduced_motion:
				ui.queue_redraw()
				_redraw=.04
		ASK,WIN: _cut(dt)
		GAME: _game(dt)
	_pose(dt)


func hit(p:Vector2) -> int:
	if mode==GAME:
		if p.distance_to(LEAVE)<62:
			return 10
		if p.distance_to(RESET)<67:
			return 11
		if p.distance_to(HINT)<67:
			return 12
		if p.distance_to(REPEAT)<82:
			return 13
		for i in rule.choices.size():
			if p.distance_to(choice_position(i))<(81 if room==Rule.PAIRS else 108):
				return i
		return NONE
	if absf(p.x-Guide.DOOR.x)<98 and p.y<123:
		return 10
	if mode==ROAM:
		if absf(p.x-Guide.LIST.x)<111 and p.y<126:
			return 14
		if absf(p.x-LESSON.x)<184 and absf(p.y-LESSON.y)<62:
			return 15
		if absf(p.x-TALK.x)<167 and absf(p.y-TALK.y)<62:
			return 16
		if p.distance_to(actor_point())<111 or p.distance_to(actor_point()-Vector2(0,143))<72:
			return 16
		for i in 3:
			if p.distance_to(trinket(i))<84:
				return 20+i
		if p.y>=125:
			return 30
	else:
		if absf(p.x-Guide.NEXT.x)<173 and absf(p.y-Guide.NEXT.y)<64:
			return 17
		if sound and p.distance_to(Guide.RETELL)<82:
			return 18
	return NONE


func press(action:int) -> void:
	match action:
		10: back()
		11:
			if success<=0 and not _showing:
				rule.undo()
				cue=-1
				miss=0
				if room in [Rule.GROW,Rule.DANCE]:
					_refresh_prompt()
				ui.queue_redraw()
		12: help()
		13:
			if room==Rule.DANCE:
				if success<=0 and miss<=0:
					_demo()
					ui.queue_redraw()
			elif room==Rule.WORDS and sound and success<=0:
				_word_wait=0
				_say()
			else: help()
		14: open_book.emit()
		15: lesson.emit(room)
		16: talk()
		17:
			if mode==ASK:
				_start_stage()
			elif lamps==6:
				parade.emit()
			else: _return()
		18: _say()
		20,21,22: _discover(action-20)
		_: _pick(action)


func _key(key:int,down:bool) -> void:
	if mode==ROAM and key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:
		if down:
			_held[key]=true
		else:
			_held.erase(key)
		return
	if not down:
		return
	if mode==ROAM:
		if key==KEY_L: press(15)
		elif key==KEY_F: press(14)
		elif key in [KEY_E,KEY_SPACE,KEY_ENTER]: press(16)
		elif key>=KEY_1 and key<=KEY_3: press(20+key-KEY_1)
	elif mode==GAME:
		if key>=KEY_1 and key<KEY_1+rule.choices.size():
			_pick(key-KEY_1)
		elif key==KEY_SPACE: help()
		elif key==KEY_R: press(13)
		elif key==KEY_BACKSPACE: press(11)
	elif key==KEY_ENTER:
		press(17)
	elif key==KEY_SPACE:
		press(18)


func _input(e:InputEvent) -> void:
	if e is InputEventKey and not e.echo:
		_key(e.keycode,e.pressed)
	elif e is InputEventScreenTouch:
		_pointer(e.index,e.position,e.pressed,e.canceled)
	elif e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT:
		_pointer(-1,e.position,e.pressed,false)
	elif (e is InputEventScreenDrag and e.index==_finger) or (e is InputEventMouseMotion and _finger==-1):
		if mode==ROAM and _pressed==30 and e.position.distance_to(_start)>16:
			_drag=true
			_move(e.position)


func _pointer(id:int,p:Vector2,down:bool,cancelled:bool) -> void:
	if cancelled and _finger==id:
		_cancel()
		return
	if down:
		if _finger==NONE:
			_pressed=hit(p)
			_finger=id
			_start=p
		return
	if _finger!=id:
		return
	var action:=_pressed
	_finger=NONE
	_pressed=NONE
	if _drag:
		_drag=false
		_go=false
		_velocity=Vector2.ZERO
	elif action==30 and mode==ROAM:
		_move(p)
	elif action!=NONE and hit(p)==action:
		press(action)
