class_name AudioMoments
extends RefCounted
## The moments a player would notice that had no sound: a beam charging and firing, a KO, the biggest blows, a launch, the meteor's
## landing, a parry and two bolts meeting (docs/audio/first-play-sound.md, the EP's brief of 2026-11-01). Created and called by
## AudioCues. It reads the sim's events and returns sound cues; it never writes the sim and needs no sound device.
##
## EXISTING SOUNDS ONLY (no new recipe): the gather, the blast, the heavy hit, the crater, the whoosh of a rush, the guard and the
## absorbed hit, each at its own pitch and level in data/moment_cues.json. The silence while the meteor flies is left as it is (it
## stands in for "the silence before a huge hit"). PARKED behind that file's "enabled" (false): off, nothing here runs and audio is
## byte-for-byte what it was (no cue, and no draw from the audio stream).
##
## TWO PCs: a tick is shown before both players' presses are in, so a K.O. can be taken back, and one that only appears in the re-run sends no
## event (a re-run's are dropped). The K.O. thud is played at once, never held. Taken back inside ko.takeback_ticks, its tail is faded
## (ko.retract_ms; the crack has been heard). A K.O. the state has that made no sound, still under ko.late_s old, is played from the state. On
## one PC neither happens, and the K.O. sounds as it did: each layer only has a group of its own now, to be faded by.

const PATH := "res://audio/data/moment_cues.json"

var cfg: Dictionary = {}
var cues                                  # AudioCues
var _meteor_until: int = -1               # a crater until this tick is the meteor's landing
var _ko_keys: String = ""                 # whose K.O. thud sounded last, while that K.O. stands
var _ko_tick: int = 0                     # ... and the tick it sounded


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_meteor_until = -1
	_ko_keys = ""
	_ko_tick = 0


func enabled() -> bool:
	return bool(cfg.get("enabled", false))


## Every event, in order (AudioCues.consume calls this for each).
func on_event(S: SimState, e, out: Array) -> void:
	if not enabled():
		return
	match String(e.type):
		"cue":
			match String(e.kind):
				"beam_charge":
					_charge(S, e, out)
				"beam_fire":
					_fire(S, e, out)
				"arc_send":
					if String(e.text) == "meteor":
						_meteor_until = S.tick + int(cfg.meteor.within_ticks)
		"ko":
			var l: int = int(e.loser)
			_thud(S, S.fighters[l] if l >= 0 and l < S.fighters.size() else S.fighters[0], out)
		"decisive":
			var D: Dictionary = cfg.decisive
			if D.kinds.has(String(e.kind)):
				_layers(S, D.kinds[String(e.kind)], _slot(S, int(e.loser)), out)
		"launch":
			_layers(S, cues.bank.chunk.launch if cues.bank.chunk_on() else cfg.launch, _slot(S, int(e.actor)), out)      # the brawl pass has its own launch
		"parry":
			_layers(S, cfg.parry, _slot(S, int(e.actor)), out)
		"shot_clash":
			_layers(S, cfg.shot_clash, Vector2(float(e.x), float(e.y)), out)
		"crater":
			if _meteor_until >= S.tick and float(e.energy) >= float(cfg.meteor.min_energy):
				_meteor_until = -1
				_layers(S, cfg.meteor, Vector2(float(e.x), float(e.y)), out)


## Once a tick, after its events (AudioCues.consume): the K.O. thud against what the match says now. It reads only.
func after(S: SimState, out: Array) -> void:
	var R: Dictionary = cfg.ko
	if _ko_keys != "" and S.tick - _ko_tick <= int(R.takeback_ticks) and not _still_down(S, _ko_keys):
		for i in range(R.layers.size()):
			var stop = cues.Cue.new()
			stop.stop_group = "ko.%d" % i
			stop.fade_ms = int(R.retract_ms)
			out.append(stop)
		_ko_keys = ""
	var k = S.game.ko
	if k != null and not S.hordeOn and String(k.keys) != _ko_keys and S.game.koT < float(R.late_s):      # no event came for this one
		_thud(S, k, out)


## The K.O. thud at the fighter who fell, each layer in a group of its own.
func _thud(S: SimState, f, out: Array) -> void:
	var at: int = out.size()
	_layers(S, cfg.ko, Vector2(f.x, f.y), out)
	for i in range(at, out.size()):
		out[i].group = "ko.%d" % (i - at)
	_ko_keys = String(f.keys)
	_ko_tick = S.tick


## Whether the K.O. of the body with these keys still holds. 2v2 with hits across: he is out for the match (the view may have left his fight).
func _still_down(S: SimState, keys: String) -> bool:
	if S.stage != null and S.stage.cross:
		for f in SimStage.bodies(S):
			if String(f.keys) == keys:
				return f.out
		return false
	return S.game.ko != null and String(S.game.ko.keys) == keys


func _slot(S: SimState, slot: int) -> Vector2:
	if slot < 0 or slot >= S.fighters.size():
		return Vector2(S.fighters[0].x, S.fighters[0].y)
	return Vector2(S.fighters[slot].x, S.fighters[slot].y)


## One cue for each layer of a rule: {layers: [{sound, gain_db, pitch}], priority, cls, cap, caption}.
func _layers(S: SimState, R: Dictionary, p: Vector2, out: Array) -> void:
	for L in R.layers:
		out.append(cues.make_cue(String(L.sound), p.x, p.y, float(L.gain_db), float(L.pitch), int(R.priority), String(R.get("bus", "Sfx")), String(R.cls), int(R.cap), String(R.get("caption", "")), S))


## A beam's charge (the tell before it fires): a gather at the shooter that is cut when the charge ends. The shooter is the actor.
func _charge(S: SimState, e, out: Array) -> void:
	var a: int = int(e.actor)
	if a < 0 or a >= S.fighters.size():
		return
	var C: Dictionary = cfg.charge
	if String(e.text) == "start":
		var f = S.fighters[a]
		var c = cues.make_cue(String(C.sound), f.x, f.y, float(C.gain_db), float(C.pitch), int(C.priority), "Sfx", String(C.cls), int(C.cap), String(C.get("caption", "")), S)
		c.group = "beamcharge.%d" % a
		out.append(c)
	else:
		var stop = cues.Cue.new()
		stop.stop_group = "beamcharge.%d" % a
		stop.fade_ms = int(C.stop_ms)
		out.append(stop)


## The beam leaves the shooter.
func _fire(S: SimState, e, out: Array) -> void:
	var a: int = int(e.actor)
	if a < 0 or a >= S.fighters.size():
		return
	_layers(S, cfg.fire, _slot(S, a), out)
