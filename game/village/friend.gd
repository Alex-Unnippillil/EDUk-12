extends Node3D
## Poppy, Maple and Sunny. Origin at the feet, +Z forward, Y up.
## Set kind before adding to the tree. Each rigid part has its own pivot.
const MODELS := [
	preload("res://village/art/poppy.glb"),
	preload("res://village/art/maple.glb"),
	preload("res://village/art/sunny.glb")
]
const NAMES := ["Poppy", "Maple", "Sunny"]
var kind := 0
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
	kind = clampi(kind,0,MODELS.size()-1)
	_model = MODELS[kind].instantiate()
	add_child(_model)
	_torso = _model.get_node("Body")
	_head = _torso.get_node("Head")
	_eyes = _head.get_node("Eyes")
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


func gaze_at(direction: Vector2) -> void:
	_aim = direction.limit_length(1.0)


func _process(delta: float) -> void:
	_clock += delta
	_cheering = maxf(0,_cheering-delta)
	_greeting = maxf(0,_greeting-delta)
	_focus = _focus.lerp(_aim,1.0-exp(-delta*6.0))
	_pose()


func _pose() -> void:
	var t := 0.0 if reduced_motion else _clock
	var motion := 0.0 if reduced_motion else 1.0
	var wave := smoothstep(.0,.23,_greeting)*smoothstep(.0,.17,1.32-_greeting)
	var cheer_level := smoothstep(.0,.2,_cheering)*smoothstep(.0,.15,1.24-_cheering)
	var breath := sin(t*(2.9+kind*.23)) * motion
	var look := _focus*motion
	var blink_t := fposmod(t,7.04)
	var blink := minf(absf(blink_t-1.65),minf(absf(blink_t-5.36),absf(blink_t-5.67)))
	_eyes.scale.y = lerpf(.057,1.0,smoothstep(.006,.101,blink)) * (1.0+.079*wave)
	_eyes.position.x = look.x*.022
	_eyes.position.y = .065+look.y*.016
	var chip := .5 + .5*sin(16*t)
	var talk := (wave*.68+cheer_level)*motion
	if kind==2:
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
	var bounce := leap*(.39 if kind==0 else .25)
	var sway := sin(2.21*t)*(.029 if kind!=1 else .043)*motion
	_model.position.y = bounce
	_torso.scale.y = 1+.022*breath-.078*settle+.034*leap
	_torso.rotation.z = sway+.031*stomp
	_head.rotation.x = head_pitch-.038*breath+.037*stomp-look.y*.115
	_head.rotation.y = .33*look.x+.068*sin(1.82*t)
	_head.rotation.z = -.42*sway+.083*stomp-.056*wave
	for i in 2:
		var side := -1.0 if i==0 else 1.0
		var reach := 1.79*cheer_level
		if kind==0:
			reach += wave*(1.18+.29*stomp)
		elif kind==1:
			reach += wave*((1.88+.36*stomp) if i==1 else .23)
		else:
			reach += wave*(.97+.43*sin(t*13.1)*motion)
		_arms[i].rotation = Vector3(-.11*breath-.31*wave,0.0,side*(reach+.089*breath))
		_ears[i].rotation.x = -.089*breath+.23*leap
		_ears[i].rotation.z = side*(.09*breath+.24*stomp+.13*leap) * (1.0 if kind==0 else .36)
		_feet[i].rotation.x = -.34*leap + .13*stomp*side
		_feet[i].rotation.z = side*leap*.21
