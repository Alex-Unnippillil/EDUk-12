extends RefCounted
## Shared wood, enamel and gilded toy geometry. Local XY faces the camera, Z is depth.

const PALETTE = {"sun":"#ffae19","leaf":"#15bea0","star":"#ffcb35","circle":"#ff7759",
	"triangle":"#15c3b3","square":"#6ca5ff","diamond":"#b480f4","flower":"#f65f95",
	"brick":"#ff8647","half":"#a47be5","heart":"#f45b85"}
const GOLD = "#ffbd49"
const PALE = "#fff1bd"
const TIMBER = "#a75027"
const DARK = "#113e51"
static var paints := {}
static var library := {}


static func paint(tint: String) -> StandardMaterial3D:
	if not paints.has(tint):
		var surface := StandardMaterial3D.new()
		surface.albedo_color = Color(tint)
		surface.roughness = 0.54
		surface.cull_mode = BaseMaterial3D.CULL_DISABLED
		paints[tint] = surface
	return paints[tint]


static func add(parent: Node3D, mesh: Mesh, point: Vector3, tint: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = mesh
	m.material_override = paint(tint)
	m.position = point
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m


static func ball(parent: Node3D, point: Vector3, radii: Vector3, tint: String) -> MeshInstance3D:
	if not library.has("ball"):
		var sphere := SphereMesh.new()
		sphere.radius = 1
		sphere.height = 2
		sphere.radial_segments = 14
		sphere.rings = 7
		library.ball = sphere
	var m := add(parent, library.ball, point, tint)
	m.scale = radii
	return m


static func form(kind: String) -> PackedVector2Array:
	var pts := PackedVector2Array()
	match kind:
		"triangle":
			return PackedVector2Array([Vector2(0,1),Vector2(-1,-0.85),Vector2(1,-0.85)])
		"half":
			return PackedVector2Array([Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)])
		"square","brick":
			var h := 0.58 if kind == "brick" else 0.91
			return PackedVector2Array([Vector2(-0.91,h),Vector2(-0.91,-h),Vector2(0.91,-h),Vector2(0.91,h)])
		"diamond":
			return PackedVector2Array([Vector2(0,1),Vector2(-0.75,0),Vector2(0,-1),Vector2(0.75,0)])
	var count := 10 if kind == "star" else 36
	for i in count:
		var t := TAU * i / count
		var p := Vector2(-sin(t), cos(t))
		match kind:
			"star": p *= 1.07 if i%2==0 else 0.55
			"flower": p *= 0.86 - 0.16 * cos(6*t)
			"leaf": p.x *= 0.85 - 0.4*absf(p.y)
			"heart": p = Vector2(-pow(sin(t),3), (13*cos(t)-5*cos(2*t)-2*cos(3*t)-cos(4*t))/16.0)
		pts.append(p)
	return pts


static func _face(s: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var normal := (b-a).cross(c-a).normalized()
	for v in [a,c,b]:
		s.set_normal(normal)
		s.add_vertex(v)


static func cutout(kind: String) -> ArrayMesh:
	if library.has(kind):
		return library[kind]
	return _extrude(kind, form(kind))


static func _extrude(kind: String, points: PackedVector2Array, inset := 0.91) -> ArrayMesh:
	var indices := Geometry2D.triangulate_polygon(points)
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var face := PackedVector3Array()
	var foot := PackedVector3Array()
	var lip := PackedVector3Array()
	for v in points:
		face.append(Vector3(v.x*inset,v.y*inset,0.50))
		lip.append(Vector3(v.x,v.y,0.25))
		foot.append(Vector3(v.x,v.y,-0.50))
	for i in range(0,indices.size(),3):
		var a := indices[i]
		var b := indices[i+1]
		var c := indices[i+2]
		_face(s,face[a],face[b],face[c])
		_face(s,foot[c],foot[b],foot[a])
	for i in points.size():
		var n := (i+1)%points.size()
		for pair in [[foot,lip],[lip,face]]:
			var a = pair[0]
			var b = pair[1]
			_face(s,a[i],a[n],b[n])
			_face(s,a[i],b[n],b[i])
	s.index()
	library[kind] = s.commit()
	return library[kind]


static func piece(parent: Node3D, kind: String, at: Vector3, radius: float, tint := "", depth := 0.35) -> MeshInstance3D:
	var m := add(parent,cutout(kind),at,PALETTE[kind] if tint.is_empty() else tint)
	m.scale = Vector3(radius,radius,radius*depth)
	return m


static func _rounded_board(span: float, radius: float) -> ArrayMesh:
	# A single continuous face avoids depth fighting at the two rounded ends.
	var key := "board_%s_%s" % [span, radius]
	if library.has(key):
		return library[key]
	var points := PackedVector2Array()
	for side in [-1,1]:
		for k in 19:
			var angle := k * PI / 18
			points.append(side * Vector2(span + radius * sin(angle), -radius * cos(angle)))
	return _extrude(key, points, 0.985)


static func raft(parent: Node3D, at: Vector3, width: float, height: float, colour := "#ffce7d") -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.position = at
	for i in 2:
		var r := (height - 9*i)/2.0
		var y := 5.0*i
		var tone := colour if i else TIMBER
		var mesh := _rounded_board((width-height)*0.5,r)
		var board := add(group,mesh,Vector3(0,y,-14+i*10),tone)
		board.scale.z = 16
	return group


static func panel(parent: Node3D, cam: Camera3D, point: Vector2, depth := 17.0) -> Node3D:
	var group := Node3D.new()
	parent.add_child(group)
	group.global_position = cam.project_position(point,depth)
	group.global_basis = cam.global_basis.scaled(Vector3.ONE * (2.0*depth*tan(deg_to_rad(cam.fov*0.5))/720.0))
	return group
