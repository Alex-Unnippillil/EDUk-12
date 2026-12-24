extends RefCounted
## Two boats, one group of passengers. No scene, input or save dependencies.

var index: int = 0
var round_id: String = ""
var total: int = 0
var counts: Array[int] = [0, 0]
var targets: Array[int] = [0, 0]
var remaining: int = 0
var round_count: int = 0
var open_split: bool = false

var _rounds: Array = []
var _history: Array[int] = []


func load_pack(pack: Dictionary) -> bool:
	# A rejected pack leaves the active game untouched.
	if not _valid_pack(pack):
		return false
	_rounds = pack.rounds.duplicate(true)
	round_count = _rounds.size()
	index = 0
	reset_round()
	return true


func board(side: int) -> bool:
	if side < 0 or side > 1 or remaining == 0:
		return false
	# Let a child try an uneven split and discover how to change it.
	counts[side] += 1
	_history.append(side)
	remaining -= 1
	return true


func undo() -> bool:
	if _history.is_empty():
		return false
	var side: int = _history.pop_back()
	counts[side] -= 1
	remaining += 1
	return true


func return_one(side: int) -> bool:
	# Tapping an overloaded boat returns one passenger, even after another boat was tapped.
	var pos := _history.rfind(side)
	if pos < 0:
		return false
	_history.remove_at(pos)
	counts[side] -= 1
	remaining += 1
	return true


func reset_round() -> void:
	if _rounds.is_empty():
		return
	var stage: Dictionary = _rounds[index]
	round_id = stage.id
	total = int(stage.total)
	targets = [int(stage.targets[0]), int(stage.targets[1])]
	open_split = stage.open_split
	_history.clear()
	counts = [0, 0]
	remaining = total


func solved() -> bool:
	if total == 0 or remaining != 0:
		return false
	if open_split:
		return counts[0] > 0 and counts[1] > 0
	return counts == targets


func advance() -> bool:
	if not solved() or index + 1 >= round_count:
		return false
	index += 1
	reset_round()
	return true


func hint_side() -> int:
	if remaining == 0:
		return -1
	if open_split:
		return 0 if counts[0] <= counts[1] else 1
	if counts[0] > targets[0] or counts[1] > targets[1]:
		return -1
	return 0 if counts[0] < targets[0] else 1


static func _valid_pack(pack: Dictionary) -> bool:
	if not _count(pack.get("version")) or pack.version != 1:
		return false
	if not _id(pack.get("id")) or not _id(pack.get("skill_id")):
		return false
	var alignment: Variant = pack.get("alignment")
	if not alignment is Dictionary or not _id(alignment.get("curriculum")) or not _id(alignment.get("expectation")):
		return false
	if not pack.get("rounds") is Array or pack.rounds.is_empty():
		return false
	var seen: Dictionary = {}
	for stage in pack.rounds:
		if not stage is Dictionary or not _id(stage.get("id")) or seen.has(stage.id):
			return false
		seen[stage.id] = true
		if not _count(stage.get("total")) or stage.total < 2 or not stage.get("open_split") is bool:
			return false
		var pair: Variant = stage.get("targets")
		if not pair is Array or pair.size() != 2 or not _count(pair[0]) or not _count(pair[1]):
			return false
		if stage.open_split:
			if pair[0] != 0 or pair[1] != 0:
				return false
		elif pair[0] == 0 or pair[1] == 0 or pair[0] + pair[1] != stage.total:
			return false
	return true


static func _id(value: Variant) -> bool:
	return value is String and not value.is_empty() and value.strip_edges() == value


static func _count(value: Variant) -> bool:
	# JSON numbers usually arrive as floats. Reject fractions before casting.
	return (value is int or value is float) and value >= 0 and value <= 10 and value == int(value)
