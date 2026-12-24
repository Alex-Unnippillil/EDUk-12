extends RefCounted
## Each of the six workshops has three checkpoints. The rules know nothing
## about screen coordinates. An unsuccessful guess never consumes progress.
const Guide = preload("res://festival/festival.gd")
enum { POST, PAIRS, MUFFINS, GROW, WORDS, DANCE }
enum { IGNORED, TURN, MATCH, TRY_AGAIN, SUCCESS }
const DOTS := [2,4,5]
const BAKED := [4,2,3] # Count empty wells on a five-frame.
const LETTERS := [["t","c","m"],["s","k","x"],["a","i","o"]]
const ROUTES := [[0,2],[1,0,2],[2,0,1,0]]
var kind := 0
var step := 0
var choices := []
var order := []
var moves := []
var first := -1
var wrong := -1
var solved := false
var replay := false


func _init(room:int,stage:int,again:bool) -> void:
	kind=room
	step=stage
	replay=again
	match kind:
		POST:
			choices=[[2,1,3],[2,3,4],[3,5,4]][step].duplicate()
			order=[DOTS[step]]
		PAIRS:
			# Keep the same pairs on a retry. Turned cards model a physical tray.
			choices=[[0,1,1,0],[1,0,2,0,1,2],[3,2,0,1,2,1,3,0]][step].duplicate()
			if replay:
				choices.shuffle()
		MUFFINS:
			choices=[[2,1,3],[3,4,1],[1,3,2]][step].duplicate()
			order=[5-BAKED[step]]
		GROW:
			choices=[[1,2,0],[2,0,1],[1,0,2]][step].duplicate()
			order=[0,1,2]
		WORDS:
			choices=LETTERS[step].duplicate()
			order=[Guide.WORDS[step][Guide.GAP[step]]]
		DANCE:
			choices=[0,1,2]
			order=ROUTES[step].duplicate()
			if replay:
				for i in order.size():
					order[i]=(order[i]+1)%3
	if replay and kind not in [DANCE,PAIRS]:
		choices.push_back(choices.pop_front())


func answer() -> int:
	if solved:
		return -1
	if kind==PAIRS:
		for i in choices.size():
			if i!=first and not i in moves and (first<0 or choices[first]==choices[i]):
				return i
		return -1
	return choices.find(order[moves.size()])


func attempt(i:int) -> int:
	if solved or wrong>=0 or i<0 or i>=choices.size():
		return IGNORED
	if kind==PAIRS:
		if i in moves or first==i:
			return IGNORED
		if first<0:
			first=i
			return TURN
		if choices[first]!=choices[i]:
			wrong=i
			return TRY_AGAIN
		moves.append(first)
		first=-1
	elif i!=answer():
		wrong=i
		return TRY_AGAIN
	moves.append(i)
	solved=moves.size()==(choices.size() if kind==PAIRS else order.size())
	return SUCCESS if solved else MATCH


func reset_guess() -> void:
	if wrong>=0:
		first=-1
		wrong=-1


func undo() -> void:
	if solved:
		return
	if wrong>=0 or first>=0:
		wrong=-1
		first=-1
	elif not moves.is_empty():
		moves.pop_back()
		if kind==PAIRS:
			moves.pop_back()
