extends RefCounted
## Rounded, raised strokes for the alphabet tiles. Each letter is one cached
## triangle mesh. This avoids platform-specific font triangulation differences.

const Toys = preload("res://world/toys.gd")
const LOWER := "abcdefghijklmnopqrstuvwxyz"
const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ" + LOWER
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


static func medallion(parent: Node3D, glyph: String, z: float, radius: float, colour: String) -> MeshInstance3D:
	# Descenders and asymmetric glyphs need optical centring on circular tiles.
	var item := make(parent,glyph,Vector3(0,0,z),1.0,colour)
	var bounds := item.mesh.get_aabb()
	var middle := bounds.get_center()
	var span := Vector2(bounds.size.x,bounds.size.y)
	var size := minf(radius/47.5, radius*1.84/span.length())
	item.scale = Vector3(size,size,size*0.77)
	item.position -= middle * item.scale
	return item


func _line(x1: float, y1: float, x2: float, y2: float, radius := 8.4) -> void:
	_stroke([Vector2(x1,y1), Vector2(x2,y2)],radius)


func _draw(glyph: String) -> ArrayMesh:
	# Uppercase reaches +/-42. Lowercase bowls use a common baseline and x-height.
	match glyph:
		"1":
			_line(-16,26,4,42)
			_line(4,42,4,-42)
			_line(-18,-42,24,-42)
		"2":
			var curve:=_bezier(Vector2(-27,25),Vector2(-12,56),Vector2(29,43),Vector2(26,18))
			curve.append_array(_bezier(Vector2(26,18),Vector2(26,1),Vector2(-7,-16),Vector2(-27,-41)).slice(1))
			_stroke(curve)
			_line(-27,-41,28,-41)
		"3":
			var curve:=_bezier(Vector2(-23,33),Vector2(15,62),Vector2(52,6),Vector2(-4,3))
			curve.append_array(_bezier(Vector2(-4,3),Vector2(50,7),Vector2(27,-65),Vector2(-27,-33)).slice(1))
			_stroke(curve)
		"4":
			_line(17,42,-31,-13)
			_line(-31,-13,31,-13)
			_line(17,42,17,-42)
		"5":
			_line(24,42,-21,42)
			_line(-21,42,-25,6)
			var curve:=_bezier(Vector2(-25,6),Vector2(3,20),Vector2(28,7),Vector2(28,-15))
			curve.append_array(_bezier(Vector2(28,-15),Vector2(27,-43),Vector2(-6,-51),Vector2(-27,-33)).slice(1))
			_stroke(curve)
		"B", "P", "R":
			_line(-26,-42,-26,42)
			var top := _bezier(Vector2(0,42),Vector2(36,42),Vector2(36,1),Vector2(0,1))
			top.insert(0,Vector2(-26,42))
			top.append(Vector2(-26,1))
			_stroke(top)
			if glyph == "B":
				var bottom := _bezier(Vector2(0,1),Vector2(40,1),Vector2(40,-42),Vector2(0,-42))
				bottom.insert(0,Vector2(-26,1))
				bottom.append(Vector2(-26,-42))
				_stroke(bottom)
			if glyph == "R":
				_line(0,1,30,-42)
		"C", "G":
			var arc := _arc(Vector2.ZERO,Vector2(37,42),0.80,5.50 if glyph == "C" else 6.23)
			_stroke(arc)
			if glyph == "G":
				_line(37,-2,7,-2)
		"D":
			_line(-28,-42,-28,42)
			var outer := _arc(Vector2(-8,0),Vector2(40,42),-PI/2,PI/2)
			outer.insert(0,Vector2(-28,-42))
			outer.append(Vector2(-28,42))
			_stroke(outer)
		"E":
			_line(-26,-42,-26,42)
			_line(-26,42,26,42)
			_line(-26,1,19,1)
			_line(-26,-42,26,-42)
		"H":
			_line(-30,-42,-30,42)
			_line(30,-42,30,42)
			_line(-30,0,30,0)
		"I":
			_line(0,-42,0,42)
			_line(-23,42,23,42)
			_line(-23,-42,23,-42)
		"J":
			_line(-12,42,35,42)
			_line(17,42,17,-18)
			_stroke(_arc(Vector2(-6,-18),Vector2(23,24),PI+0.13,TAU))
		"K", "k":
			var low := glyph == "k"
			var x := -23 if low else -28
			_line(x,42,x,-42)
			_line(x,-19 if low else -10,22 if low else 29,16 if low else 42)
			_line(-5,-7 if low else 9,23 if low else 30,-42)
		"O", "Q":
			_stroke(_arc(Vector2.ZERO,Vector2(36,42),0,TAU))
			if glyph == "Q":
				_line(12,-22,37,-47)
		"T":
			_line(-34,42,34,42)
			_line(0,42,0,-42)
		"U":
			var curve := _arc(Vector2(0,-10),Vector2(31,32),PI,TAU)
			curve.insert(0,Vector2(-31,42))
			curve.append(Vector2(31,42))
			_stroke(curve)
		"V", "v":
			var width := 34 if glyph == "V" else 25
			var top := 42 if glyph == "V" else 16
			_line(-width,top,0,-42)
			_line(0,-42,width,top)
		"W", "w":
			var height := 42 if glyph == "W" else 16
			var mid := 17 if glyph == "W" else 2
			_line(-43,height,-22,-42,7.8)
			_line(-22,-42,0,mid,7.8)
			_line(0,mid,22,-42,7.8)
			_line(22,-42,43,height,7.8)
		"X", "x":
			var width := 31 if glyph == "X" else 22
			var top := 42 if glyph == "X" else 16
			_line(-width,top,width,-42)
			_line(width,top,-width,-42)
		"Y":
			_line(-33,42,0,-1)
			_line(0,-1,33,42)
			_line(0,-1,0,-42)
		"Z", "z":
			var width := 32 if glyph == "Z" else 23
			var top := 42 if glyph == "Z" else 16
			_line(-width,top,width,top)
			_line(width,top,-width,-42)
			_line(-width,-42,width,-42)
		"b", "d", "q", "g":
			_stroke(_arc(Vector2(0,-13),Vector2(25,29),0,TAU))
			if glyph == "b":
				_line(-25,42,-25,-42)
			elif glyph == "d":
				_line(25,42,25,-42)
			elif glyph == "q":
				_line(25,16,25,-67)
			else:
				var tail := _bezier(Vector2(25,-40),Vector2(25,-70),Vector2(-3,-74),Vector2(-20,-62))
				tail.insert(0,Vector2(25,16))
				_stroke(tail)
		"c":
			_stroke(_arc(Vector2(2,-13),Vector2(26,29),0.76,5.53))
		"j":
			var hook := _bezier(Vector2(8,-48),Vector2(8,-62),Vector2(0,-68),Vector2(-14,-66))
			hook.insert(0,Vector2(8,12))
			_stroke(hook)
			_line(8,38,8,39,9.0)
		"r":
			_line(-16,16,-16,-42)
			_stroke(_bezier(Vector2(-16,-14),Vector2(-16,9),Vector2(4,18),Vector2(18,16)))
		"y":
			_line(-25,16,0,-41)
			_line(24,16,-12,-67)
		"-":
			_line(-14,-12,14,-12,6.4)
		"+", "=":
			if glyph=="+":
				_line(-21,-12,21,-12,6.4)
				_line(0,-33,0,9,6.4)
			else:
				_line(-22,-22,22,-22,6.2)
				_line(-22,-2,22,-2,6.2)
		"/":
			_line(-14,-60,14,39,5.9)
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
	return _build()


static func cord(parent: Node3D, points: Array, z: float, radius: float, colour: String) -> MeshInstance3D:
	var pen = new()
	pen._stroke(points,radius)
	return Toys.add(parent,pen._build(),Vector3(0,0,z),colour)


func _build() -> ArrayMesh:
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
