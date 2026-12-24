extends Node3D
## Shared animation and lighting for the lake. All scenery is cosmetic and
## deliberately stays away from the children’s touch targets.

@export var reduced_motion := false:
	set(value):
		reduced_motion = value
		if is_node_ready():
			set_process(not value)

const MOTES := 16
const PETALS := 10
const WISPS := 4
const LAMPS := [
	Vector3(-5.79, 1.59, -8.35), Vector3(6.62, 1.46, -6.62), Vector3(2.55, 1.41, -8.32),
	Vector3(-7.2, 1.24, -8.32), Vector3(-4.33, 1.06, -9.04), Vector3(7.27, 1.19, -8.43)
]
var _water: ShaderMaterial
var _beds: Array[Node3D] = []
var _motes: Decorations
var _petals: Decorations
var _wisps: Decorations
var _seconds := 0.0
var _accumulated := 0.0


func _ready() -> void:
	var bay := get_parent()
	if not bay:
		set_process(false)
		return
	_light_bay(bay)
	var lake := bay.get_node_or_null("Water") as MeshInstance3D
	if lake and lake.mesh and lake.mesh.get_surface_count() > 0:
		var source := lake.get_active_material(0) as ShaderMaterial
		if source and source.shader and source.shader.resource_path == "res://world/cove.gdshader":
			# Each scene can pause or reduce motion independently.
			_water = source.duplicate() as ShaderMaterial
			lake.set_surface_override_material(0, _water)
	var shore := bay.get_node_or_null("Shore")
	if shore:
		for bed_name in ["LiliesWest", "LiliesEast"]:
			var bed := shore.find_child(bed_name, true, false) as Node3D
			if bed:
				_beds.append(bed)
		_motes = _batch("GlowSeeds", MOTES, Color("fff1a6"))
		_petals = _batch("Blossoms", PETALS, Color("ffc1bf"))
		_wisps = _batch("Chimney", WISPS, Color("b3d2db"))
		_lantern_halations()
	if _water:
		_water.set_shader_parameter("lake_seconds", _seconds)
	_draw_motion()
	set_process(not reduced_motion and (_water != null or _motes != null))


func _light_bay(bay: Node) -> void:
	var sun := bay.get_node_or_null("Sun") as DirectionalLight3D
	if sun:
		sun.light_color = Color("ffe1bc")
		sun.light_energy = 1.19
		sun.rotation_degrees = Vector3(-43, -38, 0)
		sun.shadow_enabled = false
	var sky := bay.get_node_or_null("Environment") as WorldEnvironment
	if sky and sky.environment:
		# Cool fill keeps faces and silhouettes readable in the evening light.
		sky.environment = sky.environment.duplicate() as Environment
		sky.environment.ambient_light_color = Color("ccdcff")
		sky.environment.ambient_light_energy = 0.83
		sky.environment.background_color = Color("89bada")


# WebGL 2 can reuse stale instance buffers when changing islands. For these
# small decorative sets the browser can share a mesh across ordinary nodes.
# Native builds keep a single MultiMesh draw for each set.
class Decorations:
	var batch: MultiMesh
	var items: Array[MeshInstance3D] = []

	func place(index: int, pose: Transform3D) -> void:
		if batch:
			batch.set_instance_transform(index, pose)
		else:
			items[index].transform = pose


func _instances(label: String, count: int, mesh: Mesh) -> Decorations:
	var group := Decorations.new()
	if OS.has_feature("web"):
		for i in count:
			var item := MeshInstance3D.new()
			item.name = label + str(i)
			item.mesh = mesh
			item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(item)
			group.items.append(item)
		return group
	group.batch = MultiMesh.new()
	group.batch.transform_format = MultiMesh.TRANSFORM_3D
	group.batch.mesh = mesh
	group.batch.instance_count = count
	var display := MultiMeshInstance3D.new()
	display.name = label
	display.multimesh = group.batch
	display.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(display)
	return group


func _batch(label: String, count: int, tint: Color) -> Decorations:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_color = tint
	var shape := SphereMesh.new()
	shape.radius = 1.0
	shape.height = 2.0
	shape.radial_segments = 6
	shape.rings = 3
	shape.material = material
	return _instances(label, count, shape)


func _lantern_halations() -> void:
	# A tiny radial gradient on depth-tested quads replaces full-screen bloom.
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.25, 0.64, 1.0])
	falloff.colors = PackedColorArray([
		Color(1, 0.75, 0.26, 0.55), Color(1, 0.61, 0.19, 0.32),
		Color(1, 0.42, 0.12, 0.085), Color(1, 0.38, 0.06, 0)
	])
	var gradient := GradientTexture2D.new()
	gradient.gradient = falloff
	gradient.width = 64
	gradient.height = 64
	gradient.fill = GradientTexture2D.FILL_RADIAL
	gradient.fill_from = Vector2(0.5, 0.5)
	gradient.fill_to = Vector2(1.0, 0.5)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.albedo_texture = gradient
	var shape := QuadMesh.new()
	shape.material = mat
	var lights := _instances("LampGlow", LAMPS.size(), shape)
	for i in LAMPS.size():
		var size := 1.28 if i < 3 else 2.64
		var basis := Basis(Vector3.RIGHT, -0.42).scaled(Vector3.ONE * size)
		lights.place(i, Transform3D(basis, LAMPS[i] + Vector3(0, 0.1, 0.31)))


func _process(delta: float) -> void:
	# Keep water smooth but update small distant decorations at most 30 Hz.
	_seconds += minf(delta, 0.12)
	if _water:
		_water.set_shader_parameter("lake_seconds", _seconds)
	_accumulated+=delta
	if _accumulated>=1.0/30.0:
		_accumulated=fmod(_accumulated,1.0/30.0)
		_draw_motion()


func _draw_motion() -> void:
	var t := _seconds
	if not _motes:
		return
	for i in _beds.size():
		_beds[i].position.y = 0.019 * sin(t * 1.41 + 2.1 * i)
		_beds[i].position.x = 0.025 * sin(t * 0.86 + 1.3 * i)
	for i in MOTES:
		var phase := i * 2.4
		var x := (-1.0 if i % 2 else 1.0) * (2.2 + 0.84 * (i >> 1))
		var pos := Vector3(x + sin(t * 0.65 + phase) * 0.41,
			1.04 + sin(t * 0.83 + phase) * 0.42, -7.21 + 0.54 * cos(t * 0.57 + phase))
		var size := 0.024 + 0.016 * sin(t * 1.51 + phase)
		_motes.place(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), pos))
	for i in PETALS:
		var phase := i * 1.73
		var life := fposmod(t * 0.105 + phase, 1.0)
		var x := (8.46 - life * 0.84) * (-1.0 if i % 2 else 1.0)
		var pos := Vector3(x + sin(t * 1.61 + phase) * 0.29, 3.2 * (1.0 - life),
			-5.85 + 1.12 * (i >> 1) + 0.86 * life)
		var size := 0.076 * sin(life * PI)
		var basis := Basis.from_scale(Vector3(1, 0.31, 0.67) * size)
		basis = basis.rotated(Vector3.FORWARD, t * 1.61 + phase)
		_petals.place(i, Transform3D(basis, pos))
	for i in WISPS:
		var age := fposmod(t * 0.22 + float(i) / WISPS, 1.0)
		var pos := Vector3(-3.79 + 0.58 * age * age, 2.33 + 1.26 * age, -9.72)
		var size := (0.088 + 0.14 * age) * sin(age * PI)
		_wisps.place(i, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * size), pos))
