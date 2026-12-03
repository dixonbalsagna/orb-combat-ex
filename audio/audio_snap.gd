class_name AudioSnap
extends RefCounted
## The sounds of the gravity well's snap (docs/audio/snap-sounds.md; Encounter's DirBands). Reads the sim, never writes it:
## it reads f.act.dirI directly, because DirInterrupt.gi and what is built on it (DirBands.pending, taunting) may size that
## array, which is hashed. Created and called by AudioCues; numbers in data/snap_cues.json. With the well off the sim sends
## none of these, so it does nothing.
##
##   * the dart: a snap has no cue of its own. It is a lunge (cue lunge_light or lunge_heavy) whose approach carries the
##     SNAP bit. The push-off sounds when the crouch ends and the rush starts, not at the press;
##   * the miss (cue snap_miss, text commit, escape or drift): the overshoot's brake;
##   * the held-away charge (cue charge_in_place, text the weight): a low pulsing loop that rises while it is held, until the
##     fighter flies in, lets go (cue charge_feint) or something else takes over.

const PATH := "res://audio/data/snap_cues.json"
const BANDS_PATH := "res://sim/director/bands.gd"

var cfg: Dictionary = {}
var cues                                   # AudioCues
var snap_bit: int = 0                      # DirBands.SNAP, read from the script: 0 in a build whose director has no snap
var _darts: Dictionary = {}                # slot -> {since, weight}: a snap still in its crouch
var _holds: Dictionary = {}                # slot -> {since, sent, weight}: a held charge sounding


func _init(p_cues) -> void:
	cues = p_cues
	cfg = AudioBank.load_json(PATH)
	var bands: GDScript = load(BANDS_PATH) as GDScript
	if bands != null:
		snap_bit = int(bands.get_script_constant_map().get("SNAP", 0))


func reset() -> void:
	_darts.clear()
	_holds.clear()


func enabled() -> bool:
	return bool(cfg.get("enabled", false))


static func _di(f, k: int) -> int:
	return f.act.dirI[k] if k < f.act.dirI.size() else 0


func on_cue(S: SimState, e, out: Array) -> void:
	if not enabled():
		return
	var kind: String = String(e.kind)
	if not (kind in ["lunge_light", "lunge_heavy", "snap_miss", "charge_in_place", "charge_feint", "charge_light", "charge_heavy"]):
		return
	var a: int = int(e.actor)
	if a < 0 or a >= S.fighters.size():
		return
	match kind:
		"lunge_light", "lunge_heavy":
			_end_hold(a, out)
			if snap_bit != 0 and (_di(S.fighters[a], DirInterrupt.APPR_REQ) & snap_bit) != 0:
				_darts[a] = {"since": S.tick, "weight": "heavy" if kind == "lunge_heavy" else "light"}
		"snap_miss":
			_darts.erase(a)
			_miss(S, a, String(e.text), out)
		"charge_in_place":
			_end_hold(a, out)
			var st: Dictionary = {"since": S.tick, "sent": S.tick, "weight": "heavy" if String(e.text) == "heavy" else "light"}
			_holds[a] = st
			out.append(_hold_cue(S, a, st, false))
		"charge_feint", "charge_light", "charge_heavy":
			_end_hold(a, out)


## Once a tick after the events: let off a dart whose crouch has ended, and keep or end the held charges.
func after(S: SimState, out: Array) -> void:
	if not enabled():
		return
	for a in _darts.keys():
		var d: Dictionary = _darts[a]
		var f = S.fighters[a] if a < S.fighters.size() else null
		if f == null or _di(f, DirInterrupt.APPR_LEFT) <= 0 or S.tick - int(d.since) > int(cfg.go.max_wait_ticks):
			_darts.erase(a)        # dropped in its crouch: no dart, no sound
		elif _di(f, DirInterrupt.APPR_WIND) <= 0 and f.rush != null:
			_go(S, a, String(d.weight), out)
			_darts.erase(a)
	var H: Dictionary = cfg.hold
	for a in _holds.keys():
		var st: Dictionary = _holds[a]
		if a >= S.fighters.size() or _hold_over(S, S.fighters[a]):
			_end_hold(a, out)
		elif S.tick - int(st.sent) >= int(H.update_every):
			st.sent = S.tick
			out.append(_hold_cue(S, a, st, true))


## The director's own ends of a held charge (DirBands._holdTick), read without calling it: it flies (an approach), it is
## let go (its own cue), or the fighter is taken by something else.
func _hold_over(S: SimState, f) -> bool:
	return S.game.ko != null or DirBrawl.exOf(S) != null or f.state != "free" or f.stunTicks > 0 \
		or _di(f, DirInterrupt.APPR_LEFT) > 0 or _di(f, DirInterrupt.TAUNT_AGE) > 0


func _go(S: SimState, a: int, weight: String, out: Array) -> void:
	var G: Dictionary = cfg.go
	var f = S.fighters[a]
	var w: Dictionary = G[weight]
	out.append(cues.make_cue(String(G.sound), f.x, f.y, float(w.gain_db), float(w.pitch), int(G.priority), "Sfx", String(G.cls), int(G.cap), "", S))


func _miss(S: SimState, a: int, why: String, out: Array) -> void:
	var M: Dictionary = cfg.miss
	var t: Dictionary = M.get(why, M.drift)
	var f = S.fighters[a]
	out.append(cues.make_cue(String(M.sound), f.x, f.y, float(t.gain_db), float(t.pitch), int(M.priority), "Sfx", String(M.cls), int(M.cap), "", S))


## The loop's cue: the first one starts it, the rest move it (level and pitch rise over full_ticks; a heavy one sits lower).
func _hold_cue(S: SimState, a: int, st: Dictionary, update: bool):
	var H: Dictionary = cfg.hold
	var f = S.fighters[a]
	var u: float = clampf(float(S.tick - int(st.since)) / maxf(float(H.full_ticks), 1.0), 0.0, 1.0)
	var heavy: bool = String(st.weight) == "heavy"
	var c = cues.Cue.new()
	c.sound = String(H.sound)
	c.group = "snaphold.%d" % a
	c.x = f.x
	c.y = f.y
	c.gain_db = lerpf(float(H.gain_db), float(H.gain_db_full), u) + (float(H.heavy_db) if heavy else 0.0)
	c.pitch = lerpf(float(H.pitch_start), float(H.pitch_full), u) * (float(H.heavy_pitch) if heavy else 1.0)
	c.priority = int(H.priority)
	c.bus = "Sfx"
	c.cls = String(H.cls)
	c.muffled = cues._muffled(S, f.x, f.y)
	c.loop = true
	c.ttl_ms = int(H.ttl_ms)
	c.update = update
	c.ramp_ms = int(H.ramp_ms)
	return c


func _end_hold(a: int, out: Array) -> void:
	if not _holds.has(a):
		return
	_holds.erase(a)
	var s = cues.Cue.new()
	s.stop_group = "snaphold.%d" % a
	s.fade_ms = int(cfg.hold.fade_ms)
	out.append(s)
