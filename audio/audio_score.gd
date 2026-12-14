class_name AudioScore
extends RefCounted
## What the music should be doing, read from the match (docs/audio/music-system.md). Reads the sim's state and events, never
## writes them, draws nothing from its RNG. Created and called by AudioCues. It emits a cue only when something changes, and
## nothing at all while data/music.json is not enabled:
##   screen "fight" and the start sting on a match's first tick; intensity (0 to 1) as it changes: a beam struggle, a
##   finisher, a fighter on the brink or low, the seconds after a transformation; the end sting when the match is over; a duck
##   of the music under the biggest moments. AudioMusic plays them.
## MATCH OVER follows SimCore.ended(S), read every tick, never the "ko" event. With two PCs, a K.O. shown on the first run of a
## tick can be taken back by a late press, and one that only appears in the re-run sends no event (a re-run's are dropped). The
## state is right both ways: taken back, the word "resume" brings the music back. It is also right where a K.O. ends nothing
## (2v2 with hits across: a man out, his partner standing). A Pile-On run's end is no K.O.; it counts only with pile_on_end.

const PATH := "res://audio/data/music.json"

var cfg: Dictionary = {}
var cues                                  # AudioCues
var force: int = -1                       # a tool's switch: -1 as the data says, 0 off, 1 on
var _started: bool = false
var _over: bool = false
var _sent: float = -1.0                   # the intensity last told
var _hot_until: int = 0                   # the tick a transformation's heat ends
var _finisher_until: int = 0


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)


func reset() -> void:
	_started = false
	_over = false
	_sent = -1.0
	_hot_until = 0
	_finisher_until = 0


func on() -> bool:
	return bool(cfg.get("enabled", false)) if force < 0 else force == 1


func consume(S: SimState, events: Array, out: Array) -> void:
	if not on():
		return
	var I: Dictionary = cfg.intensity
	if not _started:
		_started = true
		out.append(_cue({"screen": "fight", "sting": "start"}))
	for e in events:
		match String(e.type):
			"finisher_start":
				_finisher_until = S.tick + int(maxf(float(e.dur), 2.0) * 60.0)
				_duck("finisher", out)
			"transform", "form_release", "tier_up":
				if S.tick >= _hot_until:
					_duck("transform", out)
				_hot_until = S.tick + int(float(I.transform_s) * 60.0)
	# read only. A Pile-On run's end is the one new sound here (the end sting on top of its run-over sound): music.json pile_on_end
	var over: bool = SimCore.ended(S) and (not S.hordeOn or bool(cfg.get("pile_on_end", false)))
	if over and not _over:
		_end(out)
	elif _over and not over:
		_resume(out)
	var want: float = 0.0 if _over else _intensity(S)
	var step: float = float(I.step)
	want = snappedf(want, step)
	if absf(want - _sent) >= step * 0.5:
		_sent = want
		out.append(_cue({"intensity": want}))


func _intensity(S: SimState) -> float:
	var I: Dictionary = cfg.intensity
	var k: float = 0.0
	if S.game.clash != null:
		k = maxf(k, float(I.struggle))
	if S.tick < _finisher_until:
		k = maxf(k, float(I.finisher))
	if S.tick < _hot_until:
		k = maxf(k, float(I.transform))
	for f in S.fighters:
		if f.brink:
			k = maxf(k, float(I.brink))
		elif SimWounds.vitality(f) < float(I.low_health_below):
			k = maxf(k, float(I.low_health))
	return clampf(k, 0.0, 1.0)


## The match is on again: the K.O. was taken back. The duck under it lets go by itself.
func _resume(out: Array) -> void:
	_over = false
	_sent = -1.0                              # tell the intensity again, whatever it is
	out.append(_cue({"resume": true}))


func _end(out: Array) -> void:
	_over = true
	out.append(_cue({"sting": "end"}))
	_duck("ko", out)


func _duck(which: String, out: Array) -> void:
	var D: Dictionary = cfg.duck[which]
	out.append(_cue({"duck_db": float(D.db), "duck_ms": int(D.ms)}))


## A music cue: no sound of its own; AudioVoices hands `music` to the player.
func _cue(m: Dictionary):
	var c = cues.Cue.new()
	c.music = m
	return c
