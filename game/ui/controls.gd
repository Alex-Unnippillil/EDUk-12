extends Node2D
## Only controls and symbols live here. All physical objects are meshes.

@onready var view = get_node("../..")
const UNDO = Vector2(103, 90)
const HELP = Vector2(1177, 90)
const AGAIN = Vector2(640, 494)
const GOLD = Color("#ffdc76")
const INK = Color("#082f46")
const CREAM = Color("#fffae0")

func _draw() -> void:
	if not view.ready_to_play:
		return
	if view.finished:
		if view.hosted:
			return
		_celebrate(1.0)
		_arrow(AGAIN, true, true)
		return
	if not view.game.solved():
		_arrow(UNDO, false, view.game.remaining != view.game.total)
		_bulb()
	for side in 2:
		var p: Vector2 = view._dock(side)
		if view.game.open_split and view.travel < 0.2:
			_heart(p + Vector2(0, 27), 1.2, view.game.counts[side] > 0)
		if view._overloaded(side):
			_arrow(p + Vector2(0, -165), false, true, 0.68)
	if view.travel > 1.0 and not view.reduced_motion:
		_celebrate(smoothstep(1.0,view.CROSSING,view.travel))


func _glow(p: Vector2, r: float) -> void:
	for j in 6:
		draw_circle(p, r * (1.0 - j * 0.116), Color(GOLD, 0.038 + j * 0.009), true, -1, true)


func _heart(p: Vector2, s: float, lit: bool) -> void:
	var pts := PackedVector2Array()
	for i in 48:
		var t := TAU * i / 48
		pts.append(p + s * Vector2(16 * pow(sin(t), 3), -13 * cos(t) + 5 * cos(2*t) + 2 * cos(3*t) + cos(4*t)))
	draw_colored_polygon(pts, GOLD if lit else INK)
	pts.append(pts[0])
	draw_polyline(pts, CREAM, 2.7 * s, true)


func _button(p: Vector2, r: float, active: bool) -> void:
	draw_circle(p + Vector2(0, 5), r, Color(0, 0.09, 0.15, 0.65), true, -1, true)
	draw_circle(p, r, GOLD if active else Color("#9eafa4"), true, -1, true)
	draw_circle(p, r - 4, INK, true, -1, true)


func _arrow(p: Vector2, replay: bool, active: bool, s: float = 1.0) -> void:
	if replay:
		s = 1.38
	_button(p, 46 * s, active)
	var colour := CREAM if active else Color("#9eafa4")
	draw_arc(p + Vector2(3, 2)*s, 19*s, -PI/2, PI * (0.99 if replay else 0.68), 32, colour, 7*s, true)
	draw_colored_polygon(PackedVector2Array([p+Vector2(-20,-17)*s, p+Vector2(5,-32)*s, p+Vector2(5,-2)*s]), colour)


func _bulb() -> void:
	_button(HELP, 46, true)
	draw_circle(HELP - Vector2(0, 6), 16, GOLD, true, -1, true)
	for j in 2:
		draw_line(HELP + Vector2(-9, 11+j*9), HELP + Vector2(9, 11+j*9), CREAM, 5, true)
	for j in 5:
		var dir := Vector2.from_angle(PI + PI * j / 4)
		draw_line(HELP - Vector2(0, 6) + 21*dir, HELP - Vector2(0, 6) + 28*dir, GOLD, 3, true)


func _celebrate(t: float) -> void:
	for i in 19:
		var p := Vector2(130 + i * 57, 241 - t * (42 + (i * 43) % 115) + 4 * sin(view.clock * 2 + i))
		var r := (4 + 3 * sin(i * 9 + view.clock * 3)) * t
		_glow(p, 4 * r)
		draw_circle(p, r, CREAM, true, -1, true)
