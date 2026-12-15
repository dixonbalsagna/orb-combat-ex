class_name UiPrefs
extends RefCounted
## The few things the UI remembers between runs, in one small file (`user://ui_prefs.json`; on the web that is the browser's
## storage). Today: whether the player has seen the How to play card, the menu choices, the options. Reads and writes never throw: a
## missing or unreadable file means "nothing remembered", and a write that fails is ignored (the card then shows again next run,
## which is harmless).
##
## The file is read once, the first time anything asks (and again if `path` changes), and every answer after that comes from memory:
## the HUD asks every frame while a hint is on, and a file call on the main thread inside the fight can stall for 150 ms or more on a
## PC that scans files as they are opened (Performance, docs/perf/runs/e86c642b/join-hitch/). A write updates the memory at once and
## the file is written by a worker thread (the newest text wins), never on the HUD's tick. Where threads are not available (the web
## build) the write is the old one, at once, which is cheap there. `flush()` finishes any write that is waiting; the HUD calls it when
## it leaves the tree.

static var path := "user://ui_prefs.json"
## Tests set this false: the file is then written at once, so a check can read it back (and delete it) with nothing in flight.
static var background := true

static var _data: Dictionary = {}
static var _loaded := ""            # the path _data was read from ("" : not read yet)
static var _thread: Thread = null
static var _mutex := Mutex.new()
static var _queued_path := ""
static var _queued_text := ""
static var _reaping := false


## Forget what is in memory (a test that deleted or swapped the file): the next question reads the file again. Finishes any write
## first, so nothing lands after the file has been deleted.
static func forget() -> void:
	flush()
	_loaded = ""
	_data = {}


## Finish a write that is waiting or running (blocks until the file is written).
static func flush() -> void:
	if _thread != null:
		_thread.wait_to_finish()
		_thread = null
	_mutex.lock()
	var p: String = _queued_path
	var t: String = _queued_text
	_queued_path = ""
	_queued_text = ""
	_mutex.unlock()
	if p != "":
		_write_file(p, t)


static func _ensure() -> void:
	if _loaded == path:
		return
	_data = _read_file(path)
	_loaded = path


static func _read_file(p: String) -> Dictionary:
	if not FileAccess.file_exists(p):
		return {}
	var f := FileAccess.open(p, FileAccess.READ)
	if f == null:
		return {}
	var v = JSON.parse_string(f.get_as_text())
	return v if v is Dictionary else {}


static func _write_file(p: String, text: String) -> void:
	var f := FileAccess.open(p, FileAccess.WRITE)
	if f != null:
		f.store_string(text)


## A copy, so a caller that changes what it was given does not change what is remembered (the file used to be read afresh each time).
static func load_all() -> Dictionary:
	_ensure()
	return _data.duplicate(true)


static func get_bool(key: String, default: bool = false) -> bool:
	_ensure()
	return bool(_data.get(key, default))


static func set_bool(key: String, value: bool) -> void:
	set_value(key, value)


## Any JSON value (a bool, a number, a string, a dictionary).
static func get_value(key: String, default = null):
	_ensure()
	var v = _data.get(key, default)
	return v.duplicate(true) if (v is Dictionary or v is Array) else v


static func set_value(key: String, value) -> void:
	_ensure()
	_data[key] = value.duplicate(true) if (value is Dictionary or value is Array) else value
	var text: String = JSON.stringify(_data)
	if not background or (OS.has_feature("web") and not OS.has_feature("threads")) or not (Engine.get_main_loop() is SceneTree):
		_write_file(path, text)
		return
	_mutex.lock()
	_queued_path = path
	_queued_text = text
	_mutex.unlock()
	_kick()


## Start a writer if none is running; a later write waits in the queue and the next frame's check starts it.
static func _kick() -> void:
	if _thread == null:
		_thread = Thread.new()
		_thread.start(_writer)
	_watch()


static func _writer() -> void:
	_mutex.lock()
	var p: String = _queued_path
	var t: String = _queued_text
	_queued_path = ""
	_queued_text = ""
	_mutex.unlock()
	if p != "":
		_write_file(p, t)


## Each frame while a writer exists: when it has finished, join it (a thread is always joined), and start the next if a newer text is waiting.
static func _watch() -> void:
	if _reaping:
		return
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	_reaping = true
	tree.process_frame.connect(_reap, CONNECT_ONE_SHOT)


static func _reap() -> void:
	_reaping = false
	if _thread == null:
		return
	if _thread.is_alive():
		_watch()
		return
	_thread.wait_to_finish()
	_thread = null
	_mutex.lock()
	var waiting: bool = _queued_path != ""
	_mutex.unlock()
	if waiting:
		_kick()
