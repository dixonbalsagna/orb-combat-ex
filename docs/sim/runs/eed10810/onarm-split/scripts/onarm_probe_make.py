"""onarm_probe_make.py <wave_read.gd> <out onarm_probe.gd>: the on-arm pre-brink split probe (docs/sim/onarm-prebrink-split-plan.md), built from
QA's wave_read.gd by adding two ledgers and nothing else, so every match plays as QA's read plays it. Scratch only (Simulation).

Added to each WAVE line, as "split":
  first: the match's first brink entry (either fighter), s; brink: each fighter's first brink entry, s (-1 none)
  pre: seconds by bucket from the start to the first brink; all: the same over the whole match
       buckets, the first that holds each tick: struggle (wave_read's open struggle), beam (a beam in S.beams), grab (wave_read's open grab),
       back (a fighter's back turned, the turned_back cue), running (wave_read's open running spell), exchange (S.dirS.ex), apart
  wear: per fighter, from the start to his own first brink: kind[/mode] -> [damage, wear] (each tick's wear rise split over that tick's
        damage events on him by amount); unknown: a wear rise with no damage event; fade: wear fallen (recovery)
"""
import sys

src, out = sys.argv[1], sys.argv[2]
t = open(src, encoding="utf-8", newline="").read()


def put(anchor, new, before=False):
    global t
    n = t.count(anchor)
    assert n == 1, (n, anchor[:70])
    t = t.replace(anchor, (new + anchor) if before else (anchor + new))


put("func _init() -> void:\n",
    "## The on-arm split probe's state (Simulation, scratch).\n"
    "const P_BUCKETS: Array = [\"struggle\", \"beam\", \"grab\", \"back\", \"running\", \"exchange\", \"apart\"]\n"
    "var _ps: Dictionary = {}\n"
    "var _turnNow: Array = [false, false]\n\n\n", before=True)
put("\t_chain = {}\n",
    "\t_ps = {\"first\": -1.0, \"brink\": [-1.0, -1.0], \"pre\": {}, \"all\": {}, \"wear\": [{}, {}], \"unknown\": [0.0, 0.0], \"fade\": [0.0, 0.0]}\n"
    "\t_turnNow = [false, false]\n")
put("\t\tif script_mode == \"\":\n\t\t\tSimCore.step(S)\n",
    "\t\tvar _w0: Array = [_wsum(S.fighters[0]), _wsum(S.fighters[1])]\n", before=True)
put("\t\t_feed(S, t)\n", "\t\t_probeTick(S, _w0)\n")
put("\tprint(\"WAVE \" + JSON.stringify(r))\n", "\tr[\"split\"] = _ps\n", before=True)

t += '''

## ===================================================================== the on-arm split probe (Simulation, scratch)
func _wsum(f) -> float:
	var s: float = 0.0
	for v in f.wear:
		s += float(v)
	return s


## After the tick and wave_read's own _feed: this tick's damage by victim and kind, the brink entries, the turned backs; then the two ledgers.
func _probeTick(S, w0: Array) -> void:
	var dt: float = SimConst.DT
	var dmg: Array = [{}, {}]
	var dsum: Array = [0.0, 0.0]
	for e in S.out.fx:
		var type: String = e.type
		if type == "damage":
			var v: int = int(e.victim)
			if v < 0 or v > 1:
				continue
			var key: String = str(e.kind) + ("/" + str(e.mode) if str(e.mode) != "" else "")
			dmg[v][key] = float(dmg[v].get(key, 0.0)) + float(e.amount)
			dsum[v] += float(e.amount)
		elif type == "brink_enter":
			var a: int = int(e.actor)
			if a >= 0 and a <= 1 and float(_ps.brink[a]) < 0.0:
				_ps.brink[a] = float(S.T)
		elif type == "cue" and str(e.kind) == "turned_back":
			var w: int = int(e.actor)
			if w >= 0 and w <= 1:
				_turnNow[w] = str(e.text) == "on"
	var pre: bool = float(_ps.first) < 0.0   # this tick is before the match's first brink (the entry's own tick counts as before)
	for i in range(2):
		var b: float = float(_ps.brink[i])
		if b >= 0.0 and b < float(S.T):
			continue   # his ledger stopped at his first brink
		var d: float = _wsum(S.fighters[i]) - float(w0[i])
		if d > 0.0 and float(dsum[i]) > 0.0:
			for k in dmg[i]:
				var share: float = float(dmg[i][k]) / float(dsum[i])
				var cur: Array = _ps.wear[i].get(k, [0.0, 0.0])
				_ps.wear[i][k] = [float(cur[0]) + float(dmg[i][k]), float(cur[1]) + d * share]
		elif d > 0.0:
			_ps.unknown[i] = float(_ps.unknown[i]) + d
		elif d < 0.0:
			_ps.fade[i] = float(_ps.fade[i]) - d
	var bucket: String = "apart"
	if not _struggle.is_empty():
		bucket = "struggle"
	elif not S.beams.is_empty():
		bucket = "beam"
	elif not _grab.is_empty():
		bucket = "grab"
	elif _turnNow[0] or _turnNow[1]:
		bucket = "back"
	elif _spell[0] != null or _spell[1] != null:
		bucket = "running"
	elif S.dirS.ex != null:
		bucket = "exchange"
	_ps.all[bucket] = float(_ps.all.get(bucket, 0.0)) + dt
	if pre:
		_ps.pre[bucket] = float(_ps.pre.get(bucket, 0.0)) + dt
	if float(_ps.first) < 0.0 and (float(_ps.brink[0]) >= 0.0 or float(_ps.brink[1]) >= 0.0):
		_ps.first = float(S.T)
'''
open(out, "w", encoding="utf-8", newline="").write(t)
print("ok")
