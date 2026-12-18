class_name ChuckHotReload extends Node
## Debug-only hot reload for ChucK programs.
## Reruns the listed .ck files when reload_key is pressed or a file's mtime changes.
## Use res:// paths. Connect `reloaded` to re-apply any global values you set from GDScript.

signal reloaded
signal reload_failed(file: String)

@export var vm: ChuckVMManager
@export_file("*.ck") var files: Array[String] = []   ## programs to (re)run, in order
@export_file("*.ck") var prelude_file := ""          ## optional shared code prepended to each program
@export var reload_key: Key = KEY_F6
@export var watch := true                            ## auto-reload when a file changes

var _mtimes := {}

func _ready() -> void:
	if not OS.is_debug_build() or vm == null:
		set_process(false)
		set_process_unhandled_input(false)
		return
	reload()

func reload() -> void:
	if vm == null:
		return
	vm.remove_all_shreds()
	var lib := FileAccess.get_file_as_string(prelude_file) if prelude_file != "" else ""
	for f in files:
		if not vm.run_code(lib + "\n" + FileAccess.get_file_as_string(f)):
			reload_failed.emit(f)
		_mtimes[f] = FileAccess.get_modified_time(f)
	if prelude_file != "":
		_mtimes[prelude_file] = FileAccess.get_modified_time(prelude_file)
	reloaded.emit()

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == reload_key:
		reload()

func _process(_d: float) -> void:
	if not watch:
		return
	var watched: Array = files.duplicate()
	if prelude_file != "":
		watched.append(prelude_file)
	for f in watched:
		if FileAccess.get_modified_time(f) != _mtimes.get(f, 0):
			reload()
			return
