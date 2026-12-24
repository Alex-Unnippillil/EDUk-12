extends SceneTree
## Run from the repository root with godot --headless --path game --script res://tests/ferry_test.gd

const Ferry = preload("res://domain/ferry.gd")
const EXPECTED = [[1, 2], [2, 2], [3, 2], [1, 4], [0, 0]]
const TOTALS = [3, 4, 5, 5, 5]
var game := Ferry.new()
var failures := 0
var sequences := 0


func _initialize() -> void:
	var pack: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://content/k_ferry.json"))
	_check(not game.solved() and not game.board(0) and not game.undo(), "empty game")
	if not pack is Dictionary or not game.load_pack(pack) or game.round_count != TOTALS.size():
		push_error("Cannot load the five ferry rounds")
		quit(1)
		return
	_check(pack.alignment.expectation == "A6.5", "curriculum alignment")
	_check(not game.board(-1) and not game.board(2) and game.remaining == 3, "invalid boat")
	_check(game.board(0) and game.board(0) and game.hint_side() == -1, "excess requires undo")
	_check(game.undo() and game.hint_side() == 1, "recover from excess")
	_test_invalid_packs(pack)
	_check(game.load_pack(pack) and game.index == 0 and game.remaining == 3, "restart")
	pack.rounds[0].total = 9
	game.reset_round()
	_check(game.total == 3, "isolate the active pack from caller changes")
	for i in TOTALS.size():
		_test_round(i)
	print("Ferry tests: %d boarding sequences, %d failures" % [sequences, failures])
	quit(0 if failures == 0 else 1)


func _test_round(i: int) -> void:
	var n: int = TOTALS[i]
	_check(game.index == i and game.total == n and game.targets == EXPECTED[i], "round data")
	_check(game.open_split == (i == 4) and not game.advance(), "new round")
	# Try every possible order, including all passengers in the same boat.
	for bits in range(1 << n):
		sequences += 1
		game.reset_round()
		_check(game.counts == [0, 0] and game.remaining == n and not game.undo(), "reset history")
		var left := 0
		for turn in n:
			var side: int = (bits >> turn) & 1
			left += 1 - side
			_check(not game.solved() and game.board(side), "board")
		var correct: bool = left > 0 and left < n if i == 4 else left == EXPECTED[i][0]
		_check(game.counts == [left, n - left] and game.solved() == correct, "split %d/%d" % [i, bits])
		_check(game.hint_side() == -1 and not game.board(0), "full boats")
		if not correct:
			_check(not game.advance(), "reject incomplete solution")
		for turn in range(n - 1, -1, -1):
			left -= 1 - ((bits >> turn) & 1)
			_check(game.undo() and game.counts == [left, turn - left], "last boarded leaves first")
		_check(not game.undo() and game.remaining == n, "empty history")
	for turn in n:
		_check(game.board(game.hint_side()), "follow hint")
	_check(game.solved() and game.advance() == (i < TOTALS.size() - 1), "advance or finish")


func _test_invalid_packs(pack: Dictionary) -> void:
	for fields in [{"version": 2}, {"skill_id": ""}, {"alignment": {}}, {"rounds": []}, {"rounds": [null]}]:
		_check(not game.load_pack(pack.merged(fields, true)), "reject %s" % fields)
	for fields in [
		{"id": "k.ferry.02"}, {"total": "3"}, {"total": 3.5}, {"total": 11},
		{"targets": [1]}, {"targets": [0, 3]}, {"targets": [-1, 4]}, {"targets": [1.5, 1.5]},
		{"targets": [1, 1]}, {"open_split": true}, {"open_split": 0}
	]:
		var bad := pack.duplicate(true)
		bad.rounds[0].merge(fields, true)
		_check(not game.load_pack(bad), "reject stage %s" % fields)
	_check(game.counts == [1, 0] and game.remaining == 2, "rejection preserves state")


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures += 1
		push_error(label)
