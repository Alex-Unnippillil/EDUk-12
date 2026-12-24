extends RefCounted
## Ontario K 2026 B11.1–B11.3. Record, run and revise directional instructions.
## S = start, F = flower, o = lily pad, . = open water. A batch of one gives instant play.
const ROUNDS = [
	{"id": "trail.across", "map": ["SF"], "batch": 1},
	{"id": "trail.corner", "map": [".F", "So"], "batch": 1},
	{"id": "trail.west", "map": ["ooS", "F.."], "batch": 2},
	{"id": "trail.fork", "map": ["..F", "ooo", "So."], "batch": 2},
	{"id": "trail.bend", "map": ["Soo.", "o.oo", "o.oF"], "batch": 3},
	{"id": "trail.lagoon", "map": ["F.oS", "o.oo", "ooo."], "batch": 4},
]
const DIRS = [Vector2i.UP, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT]

var index := 0
var size: Vector2i
var goal: Vector2i
var cell: Vector2i
var pads: Array[Vector2i] = []
var pending: Array[int] = []
var history: Array[int] = []
var _distance: Dictionary = {}


func begin(i: int) -> void:
	index = clampi(i, 0, ROUNDS.size() - 1)
	var rows: Array = ROUNDS[index].map
	size = Vector2i(rows[0].length(), rows.size())
	pads.clear()
	pending.clear()
	history.clear()
	for y in size.y:
		for x in size.x:
			var tile := Vector2i(x, y)
			if rows[y][x] != ".":
				pads.append(tile)
			if rows[y][x] == "S":
				cell = tile
			if rows[y][x] == "F":
				goal = tile
	# Breadth-first distance also gives a useful hint after a detour.
	_distance = {goal: 0}
	var frontier: Array[Vector2i] = [goal]
	while not frontier.is_empty():
		var tile: Vector2i = frontier.pop_front()
		for dir: Vector2i in DIRS:
			var next := tile + dir
			if next in pads and not _distance.has(next):
				_distance[next] = _distance[tile] + 1
				frontier.append(next)


func destination() -> Vector2i:
	var tile := cell
	for d in pending:
		tile += DIRS[d]
	return tile


func valid(d: int) -> bool:
	var tile := destination()
	return d >= 0 and d < 4 and tile != goal and (tile + DIRS[d]) in pads


func suggest() -> int:
	var tile := destination()
	for d in 4:
		if _distance.get(tile + DIRS[d], 999) < _distance[tile]:
			return d
	return -1


func commit_one() -> void:
	var d: int = pending.pop_front()
	cell += DIRS[d]
	history.append(d)
	# Keep memory bounded even when a child plays in circles.
	if history.size() > 64:
		history.pop_front()


func undo() -> void:
	if not pending.is_empty():
		pending.pop_back()
	elif not history.is_empty():
		cell -= DIRS[history.pop_back()]
