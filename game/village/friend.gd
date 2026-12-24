extends Node3D
## Articulated friends in the village, workshops and parade. Origin at the feet, +Z forward, Y up.
## Set kind before adding to the tree. Each rigid part has its own pivot.
const MODELS := [
	preload("res://village/art/poppy.glb"),
	preload("res://village/art/maple.glb"),
	preload("res://village/art/sunny.glb")
]
const NAMES := ["Poppy", "Maple", "Sunny"]
var kind := 0
var stride := 0.0
var dancing := 0.0
var _tail: Node3D
var _tail_rest := Vector3.ZERO
var _listen := 0.0
var head_pitch := 0.0
var reduced_motion := false
var _model: Node3D
var _torso: Node3D
var _head: Node3D
var _eyes: Node3D
var _smile: Node3D
var _ears: Array[Node3D] = []
var _arms: Array[Node3D] = []
var _feet: Array[Node3D] = []
var _aim := Vector2.ZERO
var _focus := Vector2.ZERO
var _clock := 0.0
var _cheering := 0.0
var _greeting := 0.0


func _ready() -> void:
	kind = clampi(kind,0,8)
	if kind<3:
		_model = MODELS[kind].instantiate()
	else:
		var person: String=preload("res://festival/festival.gd").CAST[kind-3]
		_model = load("res://festival/art/"+person.to_lower()+".glb").instantiate()
	add_child(_model)
	_torso = _model.get_node("Body")
	_head = _torso.get_node("Head")
	_eyes = _head.get_node("Eyes")
	_tail = _torso.get_node_or_null("Tail")
	if _tail:
		_tail_rest = _tail.rotation
	_smile = _head.get_node("Smile")
	for side in ["L","R"]:
		_arms.append(_torso.get_node("Hand"+side))
		_ears.append(_head.get_node("Ear"+side))
		_feet.append(_model.get_node("Foot"+side))
	_clock = kind * 1.87
	_pose()


func cheer() -> void:
	_cheering = 1.24
	_greeting = 0.0


func greet() -> void:
	if _cheering<=0:
		_greeting = 1.32


func listen() -> void:
	_listen=1.12


func gaze_at(direction: Vector2) -> void:
	_aim = direction.limit_length(1.0)


func _process(delta: float) -> void:
	_clock += delta
	_listen=maxf(0,_listen-delta)
	_cheering = maxf(0,_cheering-delta)
	_greeting = maxf(0,_greeting-delta)
	_focus = _focus.lerp(_aim,1.0-exp(-delta*6.0))
	_pose()


func _pose() -> void:
	var t := 0.0 if reduced_motion else _clock
	var motion := 0.0 if reduced_motion else 1.0
	var wave := smoothstep(.0,.23,_greeting)*smoothstep(.0,.17,1.32-_greeting)
	var cheer_level := smoothstep(.0,.2,_cheering)*smoothstep(.0,.15,1.24-_cheering)
	var dance := clampf(dancing,0,1)*motion
	var walk := clampf(stride,0,1)*motion
	var listen_level := sin(_listen*PI/1.12)*motion
	var beat := sin(t*7.1)
	var breath := sin(t*(2.9+kind*.23)) * motion
	var look := _focus*motion
	var blink_t := fposmod(t,7.04)
	var blink := minf(absf(blink_t-1.65),minf(absf(blink_t-5.36),absf(blink_t-5.67)))
	_eyes.scale.y = lerpf(.057,1.0,smoothstep(.006,.101,blink)) * (1.0+.079*wave)
	_eyes.position.x = look.x*.022
	_eyes.position.y = .065+look.y*.016
	var chip := .5 + .5*sin(16*t)
	var talk := (wave*.68+cheer_level)*motion
	if kind in [2,7]:
		_smile.rotation.x = chip*.37*talk
		_smile.position.y = -.163-.038*chip*talk
	else:
		_smile.scale = Vector3(1.0+.17*wave+.27*cheer_level,.85+.38*talk*chip+.21*cheer_level,1.0)
	# Compress before each leap, then use a parabola between takeoff and landing.
	var phase := fposmod(1.24-_cheering,.57)
	var air := clampf((phase-.09)/.41,.0,1.0)
	var leap := 4*air*(1-air)*cheer_level*motion
	var settle := maxf(0,1-absf(phase-.07)*13.0)*cheer_level*motion
	var stomp := sin(7*t)*wave*motion
	var bounce := leap*(.43 if kind in [0,6] else .25)
	bounce += (.081*walk+.136*dance)*absf(beat)
	if _tail:
		_tail.rotation = _tail_rest + Vector3(.14*breath, sin(t*3.7)*(.16+.16*wave), .09*breath+.24*leap)
	var sway := sin(2.21*t)*(.029 if kind!=1 else .043)*motion
	_model.position.y = bounce
	_torso.scale.y = 1+.022*breath-.078*settle+.034*leap
	_torso.rotation.z = sway+.031*stomp+.058*beat*walk+.148*beat*dance
	_head.rotation.x = head_pitch-.038*breath+.037*stomp-look.y*.115
	_head.rotation.y = .33*look.x+.068*sin(1.82*t)
	_head.rotation.z = -.42*sway+.083*stomp-.056*wave+.22*listen_level-.095*beat*dance
	_head.rotation.y+=.3*beat*dance
	if kind==7:
		_head.rotation.z+=.085*sin(t*1.6)
	if kind==6:
		_torso.scale.x=1+.055*settle+.013*breath
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var reach := 1.79*cheer_level
		if kind==0:
			reach += wave*(1.18+.29*stomp)
		elif kind==1:
			reach += wave*((1.88+.36*stomp) if i==1 else .23)
		elif kind in [2,7]:
			reach += wave*(.97+.43*sin(t*13.1)*motion)
		elif kind in [3,5]:
			reach += wave*((1.64+.37*stomp) if i==0 else .28)
		else:
			reach += wave*(1.2+.33*stomp*side)
		reach+=dance*(1.1+.56*beat*side)+.39*listen_level
		_arms[i].rotation = Vector3(-.11*breath-.31*wave-.66*side*beat*walk,0.0,side*(reach+.089*breath))
		_ears[i].rotation.x = -.089*breath+.23*leap
		_ears[i].rotation.z = side*(.09*breath+.24*stomp+.13*leap) * (1.0 if kind==0 else .36)
		_feet[i].position.y=.203+.12*maxf(beat*side,0)*(walk+dance)
		_feet[i].rotation.x = -.34*leap + .13*stomp*side+.62*side*beat*walk
		_ears[i].rotation.z+=side*(.095*dance*beat+.12*listen_level)
		_feet[i].rotation.z = side*leap*.21
