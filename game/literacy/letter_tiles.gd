extends RefCounted
## Rounded, raised strokes for the alphabet tiles. Each letter is one cached
## triangle mesh. This avoids platform-specific font triangulation differences.

const Toys = preload("res://world/toys.gd")
const LETTERS := "SMFLANsmflan"
const SIDES := 10
static var meshes := {}
var positions := PackedVector3Array()
var normals := PackedVector3Array()
var indices := PackedInt32Array()


static func make(parent: Node3D, glyph: String, pos: Vector3, size: float, colour: String) -> MeshInstance3D:
	if not meshes.has(glyph):
		var pen = new()
		meshes[glyph] = pen._draw(glyph)
	var item := Toys.add(parent, meshes[glyph], pos, colour)
	item.scale = Vector3(size, size, size * 0.77)
	return item


func _draw(glyph: String) -> ArrayMesh:
	# Uppercase reaches +/-42. Lowercase bowls use a common baseline and x-height.
	match glyph:
		"S", "s":
			var s := _bezier(Vector2(25,34),Vector2(2,51),Vector2(-29,41),Vector2(-28,21))
			s.append_array(_bezier(Vector2(-28,21),Vector2(-27,-6),Vector2(30,8),Vector2(29,-20)).slice(1))
			s.append_array(_bezier(Vector2(29,-20),Vector2(28,-45),Vector2(-5,-49),Vector2(-29,-32)).slice(1))
			if glyph == "s":
				for i in s.size():
					s[i] = s[i] * 0.72 + Vector2(0,-12)
			_stroke(s)
		"M":
			_stroke([Vector2(-37,-42),Vector2(-37,42)])
			_stroke([Vector2(-37,42),Vector2(0,-13)])
			_stroke([Vector2(0,-13),Vector2(37,42)])
			_stroke([Vector2(37,42),Vector2(37,-42)])
		"F":
			_stroke([Vector2(-24,-42),Vector2(-24,42)])
			_stroke([Vector2(-24,42),Vector2(25,42)])
			_stroke([Vector2(-24,2),Vector2(16,2)])
		"L":
			_stroke([Vector2(-23,42),Vector2(-23,-42)])
			_stroke([Vector2(-23,-42),Vector2(25,-42)])
		"A":
			_stroke([Vector2(-35,-42),Vector2(0,42)])
			_stroke([Vector2(0,42),Vector2(35,-42)])
			_stroke([Vector2(-21,-12),Vector2(21,-12)])
		"N":
			_stroke([Vector2(-31,-42),Vector2(-31,42)])
			_stroke([Vector2(-31,42),Vector2(31,-42)])
			_stroke([Vector2(31,42),Vector2(31,-42)])
		"m", "n", "h":
			var count := 2 if glyph == "m" else 1
			var length := 38 if count == 2 else 46
			var left := -length * count * 0.5
			_stroke([Vector2(left,-42),Vector2(left,42 if glyph == "h" else 16)])
			for i in count:
				var x := left + i * length
				var arch := _bezier(Vector2(x,-6),Vector2(x,23),Vector2(x+length,29),Vector2(x+length,-3))
				arch.append(Vector2(x + length,-42))
				_stroke(arch)
		"f":
			var hook := _bezier(Vector2(20,42),Vector2(-6,46),Vector2(-7,30),Vector2(-7,17))
			hook.append(Vector2(-7,-42))
			_stroke(hook)
			_stroke([Vector2(-22,13),Vector2(14,13)])
		"l":
			var tail := _bezier(Vector2(-7,-24),Vector2(-7,-37),Vector2(-1,-42),Vector2(12,-42))
			tail.insert(0,Vector2(-7,42))
			_stroke(tail)
		"a", "o", "p":
			_stroke(_arc(Vector2(0,-13),Vector2(25,29),0,TAU))
			if glyph == "a":
				_stroke([Vector2(25,-42),Vector2(25,16)])
			if glyph == "p":
				_stroke([Vector2(-25,16),Vector2(-25,-67)])
		"u":
			var bowl := _bezier(Vector2(-23,-19),Vector2(-23,-50),Vector2(23,-50),Vector2(23,-16))
			bowl.insert(0,Vector2(-23,16))
			_stroke(bowl)
			_stroke([Vector2(23,-42),Vector2(23,16)])
		"i":
			_stroke([Vector2(0,-42),Vector2(0,12)])
			_stroke([Vector2(0,38),Vector2(0,39)],9.0)
		"e":
			var loop := _arc(Vector2(0,-13),Vector2(25,29),0.09,5.46)
			loop.insert(0,Vector2(-23,-10))
			_stroke(loop)
		"t":
			var stem := _bezier(Vector2(-6,-23),Vector2(-6,-37),Vector2(-1,-42),Vector2(14,-42))
			stem.insert(0,Vector2(-6,34))
			_stroke(stem)
			_stroke([Vector2(-20,13),Vector2(14,13)])
	var buffers := []
	buffers.resize(Mesh.ARRAY_MAX)
	buffers[Mesh.ARRAY_VERTEX] = positions
	buffers[Mesh.ARRAY_NORMAL] = normals
	buffers[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, buffers)
	return mesh


func _bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2) -> Array:
	var path := []
	for i in 11:
		path.append(a.bezier_interpolate(b,c,d,i/10.0))
	return path


func _arc(origin: Vector2, radius: Vector2, start: float, end: float) -> Array:
	var path := []
	for i in 25:
		path.append(origin + radius * Vector2.from_angle(lerpf(start,end,i/24.0)))
	return path


func _stroke(path: Array, radius := 8.4) -> void:
	var begin := positions.size()
	for i in path.size():
		var delta: Vector2 = path[mini(i+1,path.size()-1)] - path[maxi(i-1,0)]
		var tangent := Vector3(delta.x,delta.y,0).normalized()
		var across := Vector3(-tangent.y,tangent.x,0)
		var center := Vector3(path[i].x,path[i].y,0)
		# Quarter circles at each end give the stroke hemispherical caps.
		var start := -3 if i == 0 else 0
		var end := 4 if i == path.size()-1 else 1
		for band in range(start,end):
			var angle := band * PI / 6.0
			var ring := positions.size()
			for side in SIDES:
				var theta := TAU * side / SIDES
				var outward := across * cos(theta) + Vector3.BACK * sin(theta)
				var normal := tangent * sin(angle) + outward * cos(angle)
				positions.append(center + normal * radius)
				normals.append(normal)
				if ring > begin:
					var a := ring + side
					var b := ring + (side+1) % SIDES
					indices.append_array(PackedInt32Array([a-SIDES,a,b, a-SIDES,b,b-SIDES]))
