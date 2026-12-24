extends Node2D
## Only input and instruction glyphs are drawn in screen space.
const Plan = preload("res://trail/plan.gd")
const INK = Color("#073049")
const TEAL = Color("#146378")
const CREAM = Color("#fff7d8")
const GOLD = Color("#ffcd4f")
const MINT = Color("#a2f4cf")
const SHADE = Color("#032b40ad")
@onready var view = get_node("../..")


func _draw() -> void:
	var plan: Plan = view.plan
	var centre: Vector2 = view.CENTER
	var pulse := 0.5 if view.reduced_motion else 0.5 + 0.5 * sin(view.clock * 4.5)
	var show_hint: bool = not view.busy() and (view.hint > 0 or view.idle > 5.0)
	var suggestion := plan.suggest() if show_hint else -1
	if show_hint and suggestion >= 0:
		var to: Vector2 = view.pond.screen(plan.destination() + Plan.DIRS[suggestion])
		_ring(to, 74 + pulse * 4, GOLD)
	draw_circle(centre, 111, SHADE, true, -1, true)
	for d in 4:
		var p := centre + Vector2(Plan.DIRS[d]) * 130
		var active: bool = not view.busy() and plan.valid(d)
		var glow := suggestion == d
		if view.pressed == view.GUIDE and active and not glow:
			_ring(view.pond.screen(plan.cell + Plan.DIRS[d]), 73, MINT)
		var push: bool = view.pressed == d or (view.feedback > 0 and d == view.last)
		if glow:
			draw_circle(p, 65 + pulse * 5, Color("#ffe59580"), true, -1, true)
		var rim := GOLD if glow else (CREAM if active else Color("#78a5ab"))
		var radius := 54.0 if push and not view.reduced_motion else 59.0
		_button(p, radius, rim, TEAL if active else INK)
		_arrow(p, d, 32, rim)
	var run: bool = not plan.pending.is_empty() and not view.busy()
	_button(centre, 50, CREAM if run else TEAL, GOLD if run else INK)
	if run:
		draw_colored_polygon(PackedVector2Array([centre + Vector2(-12,-21),
			centre + Vector2(22,0), centre + Vector2(-12,21)]), INK)
	else:
		for i in 6:
			draw_circle(centre + Vector2.from_angle(i*TAU/6)*15, 9, MINT, true, -1, true)
		draw_circle(centre, 11, GOLD, true, -1, true)
	_sequence(plan)


func _sequence(plan: Plan) -> void:
	# Gold arrows are planned. Mint arrows have already flown.
	var all := plan.history + plan.pending
	var first := maxi(0, all.size() - 8)
	var n := all.size() - first
	if n == 0:
		return
	var pos := Vector2(504 - (n - 1) * 39, 635)
	if n > 1:
		draw_line(pos, pos + Vector2((n - 1)*78, 0), INK, 18, true)
	for i in range(first, all.size()):
		var pending := i >= plan.history.size()
		var colour := GOLD if pending else MINT
		if view.fly > 0 and i == plan.history.size() - 1:
			colour = GOLD
		_button(pos, 32, colour, INK)
		_arrow(pos, all[i], 18, colour)
		pos.x += 78
	if view.fly == 0:
		var tile := plan.cell
		for d in plan.pending:
			var a: Vector2 = view.pond.screen(tile)
			tile += Plan.DIRS[d]
			var b: Vector2 = view.pond.screen(tile)
			var mid := a.lerp(b, 0.5)
			draw_circle(mid, 19, INK, true, -1, true)
			_arrow(mid, d, 11, GOLD)
		if not plan.pending.is_empty():
			_ring(view.pond.screen(tile), 59, GOLD)


func _button(p: Vector2, r: float, rim: Color, face: Color) -> void:
	draw_circle(p + Vector2(0, 6), r, SHADE, true, -1, true)
	draw_circle(p, r, rim, true, -1, true)
	draw_circle(p, r - 5, face, true, -1, true)


func _ring(p: Vector2, radius: float, colour: Color) -> void:
	draw_set_transform(p, 0, Vector2(1, 0.77))
	draw_arc(Vector2.ZERO, radius, 0, TAU, 48, colour, 5, true)
	draw_set_transform(Vector2.ZERO)


func _arrow(p: Vector2, d: int, r: float, colour: Color) -> void:
	var v := Vector2(Plan.DIRS[d]) * r
	var side := v.orthogonal()
	draw_line(p - v*0.8, p + v*0.63, colour, r*0.49, true)
	draw_polyline(PackedVector2Array([p + side*0.74, p + v*0.78, p - side*0.74]), colour, r*0.49, true)
