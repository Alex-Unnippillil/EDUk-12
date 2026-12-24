extends SceneTree
## Export posed snapshots of live game geometry for the documentation gallery.
## Run after normal import. This tool uses a throwaway journal.
const SCENES := {-1:"islands",1:"pattern-pier",2:"shape-studio",3:"lily-trail",4:"letter-grove",5:"sound-safari"}


func _initialize() -> void:
	_capture.call_deferred()


func _capture() -> void:
	var folder := ProjectSettings.globalize_path("res://../build/gallery")
	if DirAccess.make_dir_recursive_absolute(folder) != OK:
		quit(1)
		return
	var app = load("res://app/main.tscn").instantiate()
	app.journal = load("res://app/journal.gd").new("")
	app.process_mode = Node.PROCESS_MODE_DISABLED
	root.add_child(app)
	for i in SCENES:
		app._show(i)
		var current = app.current
		if i == 2:
			current.index = 5
			current._open()
			current.step = current.holes.size()
			current._refresh()
		if i == 3:
			current._begin(5)
		if i == 5:
			current.index=2
			current._open()
		current._process(0.10)
		# HUD, shader water, instanced particles and lighting are handled separately.
		for node in current.find_children("*", "", true, false):
			if not is_instance_valid(node):
				continue
			if node is CanvasLayer or node is Light3D or node is MultiMeshInstance3D or node.name == "Water":
				node.free()
			elif node is Node3D and not node.visible:
				node.free()
		var doc := GLTFDocument.new()
		var state := GLTFState.new()
		var output := folder.path_join(SCENES[i] + ".glb")
		if doc.append_from_scene(current,state) != OK or doc.write_to_filesystem(state,output) != OK:
			push_error("Gallery export failed for " + output)
			quit(1)
			return
		print(output)
	quit()
