extends RefCounted
## Reusable local-space animation. The caller owns the model's world transform.
## Pass a different time offset per actor to stagger their blinks and wingbeats.

var wings: Array[Node3D] = []
var hands: Array[Node3D] = []
var aim := Vector2.ZERO
var bank := 0.0
var grounded := false
var _hover: Node3D
var _face: Node3D
var _eyes: Node3D
var _pupils: Node3D
var _smile: Node3D
var _grin: Node3D
var _ribbon: Node3D
var _hover_rest: Vector3
var _gaze_rest: Vector3


func setup(model: Node3D) -> void:
	_hover = model.find_child("Hover", true, false)
	_face = _hover.get_node("Face")
	_eyes = _face.get_node("Eyes")
	_pupils = _eyes.get_node("Pupils")
	_smile = _face.get_node("Smile")
	_grin = _face.get_node("Grin")
	_ribbon = _hover.get_node("Ribbon")
	wings = [_hover.get_node("WingL"), _hover.get_node("WingR")]
	hands = [_hover.get_node("HandL"), _hover.get_node("HandR")]
	_hover_rest = _hover.rotation
	_gaze_rest = _pupils.position


func pose(time: float, energy: float, reduced: bool) -> void:
	var t := 0.0 if reduced else time
	var e := clampf(energy, 0.0, 1.0)
	var motion := 0.0 if reduced else 1.0
	var breath := sin(t * 3.1) * motion
	var skip := sin(t * 5.5) * e * motion
	var turn := clampf(bank, -1.0, 1.0) * motion
	# The head trails the bob, then tilts toward the next object. Give the
	# round body a soft rebound on the downward part of the wing stroke.
	var joy := smoothstep(0.6,0.94,e)
	var bob := 0.044*skip + 0.017*breath
	_hover.scale=Vector3(1.0-0.5*bob,1.0+bob,1.0-0.5*bob)
	var up := 0.012 if grounded else 0.033
	_hover.position.y = up * breath + 0.044 * skip
	_hover.rotation = _hover_rest + Vector3(0.035 * breath, 0.13 * turn, -0.21 * turn + 0.06 * skip)
	_face.rotation = Vector3(-0.053 * skip + 0.025*breath, 0.115 * aim.x, (0.052+joy*0.093) * sin(t * 2.1) - 0.065 * turn)
	# Hold the gaze between brief eye movements. Blink twice occasionally.
	var blink_time := fposmod(t, 8.64)
	var distance := minf(absf(blink_time - 2.08), minf(absf(blink_time - 5.92), absf(blink_time - 6.22)))
	_eyes.scale.y = lerpf(0.06, 1.0 + 0.035 * e, smoothstep(0.008, 0.101, distance))
	var glance := clampf(sin(1.62 * t) * 3.0, -1.0, 1.0)
	var gaze := aim.limit_length() * 0.009 + Vector2(glance, breath * 0.4) * 0.004
	_pupils.position = _gaze_rest + Vector3(gaze.x, gaze.y, 0)
	_grin.visible=joy>0.33
	_grin.scale=Vector3(1.0+0.09*joy,0.5+joy*0.68+0.1*skip,1)
	_smile.visible=not _grin.visible
	_smile.scale = Vector3(1 + e * 0.1, 1 + e * 0.55 + 0.07 * skip, 1)
	# Shorter upstroke, softer recovery. Modulate amplitude rather than changing
	# the phase with excitement so entering the flight pose never skips a beat.
	var phase := 15.5 * t + 0.51 * sin(3.2 * t)
	var strength := (0.11 if grounded else 0.28) + e * 0.24
	var raise_hand := smoothstep(0.27, 0.98, e)
	for i in 2:
		var sign_x := -1.0 if i == 0 else 1.0
		var beat := phase + sign_x * 0.08
		var stroke := strength * (sin(beat) + 0.18 * sin(beat * 2.0)) * motion
		wings[i].rotation = Vector3(0.08 * stroke, sign_x * (0.18 + stroke),
			sign_x * (0.065 + 0.36 * strength * cos(beat - 0.6) * motion))
		var reach := raise_hand * (1.61 if i == 1 else 0.63+joy*0.62)
		var wave := raise_hand * sin(8.4 * t + i) * motion * 0.32
		hands[i].rotation = Vector3(-0.28 * e, 0, sign_x * (0.08 * breath + reach + wave))
	_ribbon.rotation.z = 0.12 * breath + 0.25 * turn + strength * 0.22 * sin(phase * 0.54)
