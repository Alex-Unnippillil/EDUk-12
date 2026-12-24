extends Node3D
## A single shared mesh per plant type, with vertex colours and no extra shadow pass.
const Actor = preload("res://world/firefly_actor.gd")
const Firefly = preload("res://models/firefly.glb")
const Plan = preload("res://trail/plan.gd")
const MAX_PADS = 12

@onready var camera: Camera3D = $Camera
var cast := Actor.new()
var friend: Node3D
var blossom: MeshInstance3D
var petals: Array[MeshInstance3D] = []
var pads: Array[MeshInstance3D] = []
var halo: MeshInstance3D
var origin := Vector3.ZERO


func _ready() -> void:
	var leaf := _leaf()
	for i in MAX_PADS:
		pads.append(_node(leaf))
	blossom = _node(_lotus())
	var torus := TorusMesh.new()
	torus.inner_radius = 1.035
	torus.outer_radius = 1.105
	torus.rings = 40
	torus.ring_segments = 5
	torus.material = _light(Color("#ffe16a"))
	halo = _node(torus)
	var spark := SphereMesh.new()
	spark.radial_segments = 7
	spark.rings = 3
	spark.material = _light(Color("#fff6a0"))
	for i in 14:
		petals.append(_node(spark))
	friend = Firefly.instantiate()
	add_child(friend)
	friend.scale = Vector3.ONE * 0.99
	friend.rotation.x = -0.53
	cast.setup(friend)


func _node(mesh: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n


func _light(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


func prepare(plan: Plan) -> void:
	origin = Vector3(-1.92, 0.06, 0.75) - Vector3((plan.size.x-1)*1.19, 0, (plan.size.y-1)*1.22)
	for i in MAX_PADS:
		var pad := pads[i]
		pad.visible = i < plan.pads.size()
		if pad.visible:
			pad.position = point(plan.pads[i])
			pad.rotation.y = 2.4 * i - 0.69
	blossom.position = point(plan.goal) + Vector3.UP * 0.14


func point(tile: Vector2i) -> Vector3:
	return origin + Vector3(2.38 * tile.x, 0, 2.44 * tile.y)


func screen(tile: Vector2i) -> Vector2:
	return camera.unproject_position(point(tile))


func pose(tile: Vector2i, previous: Vector2i, t: float, time: float, win: float, reduced: bool) -> void:
	var phase := 0.0 if reduced else time
	var leap := 0.0 if reduced else sin(t * PI)
	var landing := point(tile)
	halo.position = landing + Vector3.UP * 0.03
	halo.scale = Vector3.ONE * (1.0 + 0.023 * sin(4 * phase))
	friend.position = point(previous).lerp(landing, smoothstep(0, 1, t))
	friend.position.y += 0.91 + 0.51 * leap + 0.044 * sin(phase * 2.9) + 0.44 * win
	cast.bank = (tile.x - previous.x) * leap
	cast.aim = Vector2(tile - previous) * leap
	cast.pose(time, maxf(leap, win), reduced)
	blossom.scale = Vector3.ONE * (1.0 + 0.049 * sin(phase * 2.3) + 0.23 * win)
	for i in petals.size():
		var mote := petals[i]
		mote.visible = not reduced and (i < 5 or win > 0)
		if not mote.visible:
			continue
		var angle := i * 2.4 + phase * 0.5
		var lift := fposmod(phase * 0.53 + i * 0.23, 1.0)
		mote.position = blossom.position + Vector3(cos(angle), 0, sin(angle)) * (0.6 + win * 1.0)
		mote.position.y += 0.45 + lift * 0.45 + win * 0.65
		var r := (0.034 + 0.071 * win) * sin(PI * lift)
		mote.scale = Vector3(r, r * 1.45, r)


func _triangle(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, colour: Color) -> void:
	s.set_color(colour)
	s.set_normal((c-a).cross(b-a).normalized())
	s.add_vertex(a)
	s.add_vertex(b)
	s.add_vertex(c)


func _plant(s: SurfaceTool) -> ArrayMesh:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.77
	s.set_material(m)
	return s.commit()


func _leaf() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mid := Vector3(0, 0.065, 0)
	for i in 36:
		var a := Vector3.RIGHT.rotated(Vector3.UP, -i * 0.165)
		var b := Vector3.RIGHT.rotated(Vector3.UP, -(i+1) * 0.165)
		var rim_a := a + Vector3.UP * 0.095
		var rim_b := b + Vector3.UP * 0.095
		var shade := Color("#82d449").lerp(Color("#4aaf4b"), 0.5 + 0.5 * sin(0.75*i))
		_triangle(s, mid, rim_a, rim_b, shade)
		_triangle(s, rim_a, a, rim_b, Color("#288454"))
		_triangle(s, a, b, rim_b, Color("#197053"))
		_triangle(s, Vector3.ZERO, a * 1.04, b * 1.04, Color("#0b5960"))
		if i % 5 == 2:
			_triangle(s, mid + Vector3.UP * 0.012, rim_a * 0.86 + Vector3.UP * 0.011,
				(a * 0.47 + b * 0.19) + Vector3.UP * 0.093, Color("#abe56b"))
	return _plant(s)


func _lotus() -> ArrayMesh:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for i in 8:
			var v := Vector3.RIGHT.rotated(Vector3.UP, (i + 0.5 * layer) * TAU/8)
			var side := v.cross(Vector3.UP) * (0.24 - layer * 0.04)
			var base := Vector3.UP * (0.02 + 0.1 * layer)
			var tip := v * (0.86 - layer * 0.24) + Vector3.UP * (0.39 + layer * 0.25)
			var centre := tip * 0.58 + Vector3.UP * 0.04
			var pink := Color("#ff65a4") if layer == 0 else Color("#ffa6ca")
			var cream := Color("#ffb8ce") if layer == 0 else Color("#fff1dd")
			_triangle(s, base, centre - side, centre, pink)
			_triangle(s, base, centre, centre + side, pink.darkened(0.13))
			_triangle(s, centre, centre - side, tip, cream)
			_triangle(s, centre, tip, centre + side, pink)
	for i in 14:
		var a := Vector3.RIGHT.rotated(Vector3.UP, -i*TAU/14) * 0.266
		var b := a.rotated(Vector3.UP, -TAU/14)
		_triangle(s, Vector3.UP*0.625, a+Vector3.UP*0.48, b+Vector3.UP*0.48, Color("#ffcf36"))
		_triangle(s, Vector3.UP*0.16, b+Vector3.UP*0.48, a+Vector3.UP*0.48, Color("#f38818"))
	return _plant(s)
