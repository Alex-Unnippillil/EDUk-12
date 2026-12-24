extends RefCounted
## A four-column pond. Each state includes the current pad and the ducklings
## already following Pip. A detour or undo can always get a fresh route home.
const HOME := 8
const ALL := 7
var cell := HOME
var flock := 0
var rock := 5
var babies := [0,6,11]
var history: Array[Vector2i] = []


func _init(replay := false) -> void:
	if replay:
		rock = 6
		babies = [2,4,11]


func _bit(tile: int) -> int:
	var i := babies.find(tile)
	return 0 if i < 0 else 1 << i


func adjacent(a: int, b: int) -> bool:
	if b < 0 or b >= 12 or b == rock:
		return false
	return absi(a-b)==4 or (absi(a-b)==1 and floori(a/4.0)==floori(b/4.0))


func move(tile: int) -> bool:
	if not adjacent(cell,tile):
		return false
	history.append(Vector2i(cell,flock))
	if history.size()>80:
		history.pop_front()
	cell = tile
	flock |= _bit(cell)
	return true


func undo() -> bool:
	if history.is_empty():
		return false
	var prev: Vector2i = history.pop_back()
	cell = prev.x
	flock = prev.y
	return true


func count() -> int:
	return (flock&1)+((flock>>1)&1)+((flock>>2)&1)


func home() -> bool:
	return cell==HOME and flock==ALL


func suggest() -> int:
	# Carry only the first hop. The shortest path may visit the same pad
	# twice with different collections, so position alone is insufficient.
	var queue: Array[Vector3i] = [Vector3i(cell,flock,-1)]
	var seen := {}
	seen[Vector2i(cell,flock)] = true
	while not queue.is_empty():
		var state: Vector3i = queue.pop_front()
		if state.x==HOME and state.y==ALL:
			return state.z
		for offset in [-4,1,4,-1]:
			var tile: int = state.x+offset
			if not adjacent(state.x,tile):
				continue
			var key := Vector2i(tile,state.y|_bit(tile))
			if not seen.has(key):
				seen[key] = true
				queue.append(Vector3i(tile,key.y,tile if state.z<0 else state.z))
	return -1
