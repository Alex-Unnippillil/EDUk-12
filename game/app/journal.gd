extends RefCounted
## Local settings, stars, friendship badges and lanterns. No personal information.
const NAMES := ["ferry","pattern","shapes","trail","letters","sounds"]
const LENGTHS := [5,6,6,6,26,26]
const CAP := 75
const AVAILABLE := 0
const ACTIVE := 1
const DONE := 2
var chapters := [0,0,0,0,0,0] # 0 unvisited, 1–3 next task, 4 lantern lit
var quests := [AVAILABLE, AVAILABLE, AVAILABLE]
var letters := [0,0]  # One bit per content row for each of the two literacy activities.
var path := "user://lantern-v1.json"
var marks := [0,0,0,0,0,0]
var reduced_motion := false
var sound := true
var eco := false
var look := 0
var colour := 0
var intro_seen := false


func _init(save_path := "user://lantern-v1.json") -> void:
	path = save_path


func total() -> int:
	return marks.reduce(func(a,b): return a+b, 0)


func earned(activity: int, index: int) -> bool:
	if activity<4:
		return index<marks[activity]
	return (letters[activity-4] & (1<<index))!=0


func first_open(activity: int) -> int:
	for i in LENGTHS[activity]:
		if not earned(activity,i):
			return i
	return 0


func complete(activity: int, index: int) -> bool:
	if activity<0 or activity>=NAMES.size() or index<0 or index>=LENGTHS[activity]:
		return false
	if activity>=4:
		if earned(activity,index):
			return false
		letters[activity-4] |= 1<<index
	elif index!=marks[activity]:
		return false
	marks[activity]+=1
	return true


func lamps() -> int:
	return chapters.count(4)


func advance(room:int,step:int) -> bool:
	if room<0 or room>=chapters.size() or step!=chapters[room]+1 or step>4:
		return false
	chapters[room]=step
	return true


func _browser_store():
	if OS.has_feature("web") and path=="user://lantern-v1.json":
		return JavaScriptBridge.get_interface("lanternJournal")
	return null


func save() -> bool:
	if path.is_empty():
		return true
	var state := {"version":4,"chapters":chapters,"quests":quests,"letters":letters,"look":look,"colour":colour,"intro":intro_seen,"counts":{},"reduced_motion":reduced_motion,"sound":sound,"eco":eco}
	for i in NAMES.size():
		state.counts[NAMES[i]]=marks[i]
	var encoded := JSON.stringify(state)
	if _decode(encoded).is_empty():
		return false
	# Browser files can sync to IndexedDB before an atomic rename finishes.
	# Commit the small journal synchronously in the web shell where available.
	var storage = _browser_store()
	if storage and storage.write(encoded):
		return true
	var f := FileAccess.open(path+".new",FileAccess.WRITE)
	if f==null:
		return false
	f.store_string(encoded)
	f.flush()
	var ok := f.get_error()==OK
	f.close()
	if not ok or _read(path+".new").is_empty():
		return false
	if not _read(path).is_empty():
		if DirAccess.copy_absolute(path,path+".bak")!=OK:
			return false
	return DirAccess.rename_absolute(path+".new",path)==OK


func _read(filename: String) -> Dictionary:
	if not FileAccess.file_exists(filename):
		return {}
	return _decode(FileAccess.get_file_as_string(filename))


func _decode(encoded: String) -> Dictionary:
	if encoded.is_empty():
		return {}
	var parser := JSON.new()
	if parser.parse(encoded)!=OK:
		return {}
	var v: Variant = parser.data
	if not v is Dictionary or (v.get("version")!=1 and v.get("version")!=2 and v.get("version")!=3 and v.get("version")!=4) or not v.get("counts") is Dictionary:
		return {}
	# Preserve all four earlier checkpoints and settings when upgrading from 0.2.
	if v.version == 1:
		v.counts.letters = 0
		v.counts.sounds = 0
		v.look = 0
		v.colour = 0
		v.intro = false
	for key in ["look","colour"]:
		var item: Variant = v.get(key)
		if typeof(item) not in [TYPE_FLOAT,TYPE_INT] or item<0 or item> (5 if key=="look" else 4) or int(item)!=item:
			return {}
	for key in ["sound","eco","reduced_motion","intro"]:
		if not v.get(key) is bool:
			return {}
	for i in NAMES.size():
		var n: Variant = v.counts.get(NAMES[i])
		if typeof(n) not in [TYPE_FLOAT,TYPE_INT] or n<0 or n>LENGTHS[i] or int(n)!=n:
			return {}
	# v2 always unlocked a contiguous prefix of the first six letters.
	if v.version<3:
		if v.counts.letters>6 or v.counts.sounds>6:
			return {}
		v.letters=[(1<<int(v.counts.letters))-1,(1<<int(v.counts.sounds))-1]
		v.quests=[AVAILABLE,AVAILABLE,AVAILABLE]
	if v.version<4:
		v.chapters=[0,0,0,0,0,0]
	if not v.get("chapters") is Array or v.chapters.size()!=6:
		return {}
	for step in v.chapters:
		if typeof(step) not in [TYPE_FLOAT,TYPE_INT] or step<0 or step>4 or step!=int(step):
			return {}
	if not v.get("quests") is Array or v.quests.size()!=3 or not v.get("letters") is Array or v.letters.size()!=2:
		return {}
	for mark in v.quests:
		if typeof(mark) not in [TYPE_FLOAT,TYPE_INT] or mark<0 or mark>DONE or mark!=int(mark):
			return {}
	for i in 2:
		var bits: Variant = v.letters[i]
		if typeof(bits) not in [TYPE_FLOAT,TYPE_INT] or bits<0 or bits>=(1<<LENGTHS[4+i]) or bits!=int(bits):
			return {}
		var count := 0
		for j in LENGTHS[4+i]:
			count += (int(bits)>>j)&1
		if count!=v.counts[NAMES[4+i]]:
			return {}
	return v


func restore() -> void:
	if path.is_empty():
		return
	var state := {}
	var storage = _browser_store()
	if storage:
		state = _decode(storage.read())
	# Existing 0.2 and initial web builds used the Godot user directory.
	# Read them with the same validation if no browser record exists.
	if state.is_empty():
		for suffix in ["",".new",".bak"]:
			state = _read(path+suffix)
			if not state.is_empty():
				break
	if state.is_empty():
		return
	for i in NAMES.size():
		marks[i] = int(state.counts[NAMES[i]])
		chapters[i]=int(state.chapters[i])
	for i in 2:
		letters[i]=int(state.letters[i])
	for i in 3:
		quests[i]=int(state.quests[i])
	sound=state.sound
	eco=state.eco
	look=int(state.look)
	colour=int(state.colour)
	intro_seen=state.intro
	reduced_motion=state.reduced_motion
