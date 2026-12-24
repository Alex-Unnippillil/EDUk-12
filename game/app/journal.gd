extends RefCounted
## Only settings and completed round counts are saved. No personal information.
const NAMES := ["ferry","pattern","shapes","trail","letters","sounds"]
const LENGTHS := [5,6,6,6,6,6]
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


func complete(activity: int, index: int) -> bool:
	if activity<0 or activity>=NAMES.size() or index!=marks[activity] or index>=LENGTHS[activity]:
		return false
	marks[activity]+=1
	return true


func save() -> bool:
	if path.is_empty():
		return true
	var state := {"version":2,"look":look,"colour":colour,"intro":intro_seen,"counts":{},"reduced_motion":reduced_motion,"sound":sound,"eco":eco}
	for i in NAMES.size():
		state.counts[NAMES[i]]=marks[i]
	var f := FileAccess.open(path+".new",FileAccess.WRITE)
	if f==null:
		return false
	f.store_string(JSON.stringify(state))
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
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(filename))!=OK:
		return {}
	var v: Variant = parser.data
	if not v is Dictionary or (v.get("version")!=1 and v.get("version")!=2) or not v.get("counts") is Dictionary:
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
	return v


func restore() -> void:
	if path.is_empty():
		return
	for suffix in ["",".new",".bak"]:
		var state := _read(path+suffix)
		if not state.is_empty():
			for i in NAMES.size():
				marks[i] = int(state.counts[NAMES[i]])
			sound=state.sound
			eco=state.eco
			look=int(state.look)
			colour=int(state.colour)
			intro_seen=state.intro
			reduced_motion=state.reduced_motion
			return
