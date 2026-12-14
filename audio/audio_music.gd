class_name AudioMusic
extends Node
## Plays the music (docs/audio/music-system.md): a menu loop, a fight loop with a second layer in step with it, a start and
## an end sting, on the Music bus. Made by AudioVoices only while data/music.json is enabled; what to play comes from
## AudioScore's cues and from AudioVoices.music_screen (the menus). It never reads or writes the sim.
##
## Tracks are files: user://music/<name>.ogg|wav|mp3 first (a built game takes them with no rebuild), then
## res://audio/music/tracks/, then the placeholder. The music carries on through a pause (docs/audio/direction.md 6.5).

const PATH := "res://audio/data/music.json"
const SILENT_DB := -60.0
const EXTS: Array = ["ogg", "wav", "mp3"]

var cfg: Dictionary = {}
var screen: String = "menu"
var intensity: float = 0.0                 # asked for
var heard: float = 0.0                     # where the second layer is now
var source: Dictionary = {}                # cue -> "user", "tracks", "placeholder" or ""
var _menu: AudioStreamPlayer
var _fight: AudioStreamPlayer
var _sting: AudioStreamPlayer
var _sync: AudioStreamSynchronized = null  # fight and its layer, when both come from one place
var _menu_k: float = 0.0                   # how much of each screen is heard, 0..1
var _fight_k: float = 0.0
var _ended: bool = false


func _init() -> void:
	cfg = AudioBank.load_json(PATH)


func _ready() -> void:
	_menu = _player()
	_fight = _player()
	_sting = _player()
	var menu: AudioStream = _load("menu")
	if menu != null:
		_menu.stream = menu
	var base: AudioStream = _load("fight")
	var top: AudioStream = _load("fight_intense")
	if base != null:
		if top != null and source.fight == source.fight_intense:
			_sync = AudioStreamSynchronized.new()
			_sync.stream_count = 2
			_sync.set_sync_stream(0, base)
			_sync.set_sync_stream(1, top)
			_sync.set_sync_stream_volume(0, float(cfg.cues.fight.gain_db))
			_sync.set_sync_stream_volume(1, SILENT_DB)
			_fight.stream = _sync
		else:
			_fight.stream = base
	_apply_screen()


func _player() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = "Music"
	p.volume_db = SILENT_DB
	add_child(p)
	return p


# ---- the files

## The stream for a cue, from the first place that has it, looped as the data says; null if none does.
func _load(cue: String) -> AudioStream:
	source[cue] = ""
	for place in ["user", "tracks", "placeholder"]:
		for ext in EXTS:
			var path: String = String(cfg.folders[place]) + cue + "." + ext
			var s: AudioStream = null
			if place == "user":
				if not FileAccess.file_exists(path):
					continue
				if ext == "ogg":
					s = AudioStreamOggVorbis.load_from_file(path)
				elif ext == "wav":
					s = AudioStreamWAV.load_from_file(path)
				else:
					s = AudioStreamMP3.load_from_file(path)
			elif ResourceLoader.exists(path):
				s = load(path)
			if s == null:
				continue
			source[cue] = place
			return _looped(s, cfg.cues[cue])
	return null


func _looped(src: AudioStream, C: Dictionary) -> AudioStream:
	if not bool(C.loop):
		return src
	var s: AudioStream = src.duplicate()
	var from: float = float(C.loop_start_s)
	var to: float = float(C.loop_end_s)
	if s is AudioStreamWAV:
		var w: AudioStreamWAV = s
		w.loop_begin = int(from * w.mix_rate)
		w.loop_end = int((to if to > from else w.get_length()) * w.mix_rate)
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
	else:
		s.set("loop", true)
		s.set("loop_offset", from)
	return s


# ---- what it is told

## "menu" or "fight": which loop is heard. Both fight layers keep running behind the menu, so going back is where it was.
func set_screen(name: String) -> void:
	if name != "menu" and name != "fight":
		return
	screen = name
	_apply_screen()


func _apply_screen() -> void:
	if screen == "menu" and _menu != null and _menu.stream != null and not _menu.playing:
		_menu.play()
	if screen == "fight" and _fight != null and _fight.stream != null and not _fight.playing and not _ended:
		_fight.play()


## One music cue from AudioScore.
func apply(m: Dictionary) -> void:
	if m.has("screen"):
		set_screen(String(m.screen))
	if m.has("resume"):                        # the match is on again (a K.O. taken back): the end sting stops, the fight loop fades back up
		_ended = false
		_sting.stop()
		_apply_screen()                        # starts the loop again if it had faded right out
	if m.has("sting"):
		var which: String = String(m.sting)
		if which == "start":
			_ended = false
			intensity = 0.0
			heard = 0.0
			_fight_k = 0.0
			_fight.stop()
			_apply_screen()
		else:
			_ended = true
		var s: AudioStream = _load(which)
		if s != null:
			_sting.stream = s
			_sting.volume_db = float(cfg.cues[which].gain_db)
			_sting.play()
	if m.has("intensity"):
		intensity = clampf(float(m.intensity), 0.0, 1.0)


func _process(delta: float) -> void:
	if _menu == null:
		return
	var F: Dictionary = cfg.fade
	var step: float = delta / maxf(float(F.screen_s), 0.01)
	_menu_k = move_toward(_menu_k, 1.0 if screen == "menu" else 0.0, step)
	var fight_to: float = 1.0 if (screen == "fight" and not _ended) else 0.0
	_fight_k = move_toward(_fight_k, fight_to, delta / maxf(float(F.end_s if _ended else F.screen_s), 0.01))
	var I: Dictionary = cfg.intensity
	heard = move_toward(heard, intensity, delta / maxf(float(I.rise_s if intensity > heard else I.fall_s), 0.01))
	_menu.volume_db = _db(float(cfg.cues.menu.gain_db), _menu_k)
	if _menu.playing and _menu_k <= 0.0 and screen != "menu":
		_menu.stop()
	var base_db: float = float(cfg.cues.fight.gain_db)
	if _sync != null:
		_sync.set_sync_stream_volume(0, base_db)
		_sync.set_sync_stream_volume(1, _db(float(cfg.cues.fight_intense.gain_db), heard))
		_fight.volume_db = _db(0.0, _fight_k)
	else:
		_fight.volume_db = _db(base_db + float(I.solo_boost_db) * heard, _fight_k)      # no second layer of the same make: the fight track itself comes up
	if _fight.playing and _fight_k <= 0.0 and _ended:
		_fight.stop()


func _db(level: float, k: float) -> float:
	return SILENT_DB if k <= 0.001 else maxf(level + linear_to_db(k), SILENT_DB)


## One line for the audio log.
func status() -> String:
	return "music %s%s %.2f | menu %s fight %s layer %s" % [screen, " (ended)" if _ended else "", heard, source.get("menu", "-"), source.get("fight", "-"), source.get("fight_intense", "-") if _sync != null else "none"]
