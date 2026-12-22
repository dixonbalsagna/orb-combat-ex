extends SceneTree
## Event-count read (QA, 2026-12-21; EP brief for Narrative's situation audit, docs/narrative/voice-lab/situations-that-happen.md section 4): seeded computer-against-computer matches as the game plays them (the hub's setup, the default planet,
## whatever the tree's data switches say), counting every event the sim sends, by name, and what the bark emitter does with the match's first landed blow.
##   bash tools/godot-run.sh --path <tree> --script res://qa/godot/cue_count.gd -- --mode=duel|horde --n=30 --seed=1 [--capsec=360] [--level=medium]
## A name is the event's type, or "cue:<kind>" for a cue. One line a match, "CUES <json>", one line at the end, "CUES_RUN <json>" (per name: total, per match, share of matches with one or more). The emitter is made with the file's switch
## forced on (data/narrative/live_barks.json `enabled` may be off on main); "FIRST <json>" says, for the match's first landed blow, whether first_blow was said, and if not, why (the emitter's own gates, read from its state before the blow).
## Read-only: it reads events and the emitter's state, never writes the sim.

var mode: String = "duel"
var n: int = 30
var seed0: int = 1
var capsec: float = 360.0
var level: String = "medium"


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="):
			mode = a.substr(7)
		elif a.begins_with("--n="):
			n = int(a.substr(4))
		elif a.begins_with("--seed="):
			seed0 = int(a.substr(7))
		elif a.begins_with("--capsec="):
			capsec = float(a.substr(9))
		elif a.begins_with("--level="):
			level = a.substr(8)
	var total: Dictionary = {}
	var with: Dictionary = {}
	var whys: Dictionary = {}
	var ran: int = 0
	var first_heard: int = 0
	for i in range(n):
		var r: Dictionary = _match(seed0 + i)
		print("CUES " + JSON.stringify(r.counts_line))
		ran += 1
		for k in r.counts:
			total[k] = int(total.get(k, 0)) + int(r.counts[k])
			with[k] = int(with.get(k, 0)) + 1
		print("FIRST " + JSON.stringify(r.first))
		if bool(r.first.get("heard", false)):
			first_heard += 1
		else:
			var w: String = str(r.first.get("why", "no landed blow"))
			whys[w] = int(whys.get(w, 0)) + 1
	var table: Dictionary = {}
	for k in total:
		table[k] = {"total": total[k], "per_match": snappedf(float(total[k]) / float(maxi(ran, 1)), 0.01), "matches_with": with[k], "share": snappedf(float(with[k]) / float(maxi(ran, 1)), 0.001)}
	print("CUES_RUN " + JSON.stringify({"mode": mode, "matches": ran, "level": level, "first_blow_heard": first_heard, "first_blow_not_heard_why": whys, "names": table, "dataHash": str(SimReplay.dataHash({}))}))
	quit()


func _match(seed_: int) -> Dictionary:
	var hub := SimInputHub.new()
	var su: Dictionary = hub.setup().duplicate()
	su["intro"] = false
	su["aiLevel"] = level
	su["horde"] = mode == "horde"
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed_, {"p1": true, "p2": true}, su)
	var nb: NarrativeBarks = NarrativeBarks.make(S, {}, {"enabled": true})
	var counts: Dictionary = {}
	var first: Dictionary = {}
	var cap: int = int(capsec * 60.0)
	var t: int = 0
	while t < cap and not (S.game.ko != null and S.game.koT > 3.0):
		SimCore.step(S)
		t += 1
		var evs: Array = S.out.fx
		for e in evs:
			var ty: String = str(e.type)
			var name: String = ("cue:" + str(e.kind)) if ty == "cue" else ty
			counts[name] = int(counts.get(name, 0)) + 1
		if nb != null:
			var pre: Dictionary = {}
			var open: bool = not nb._done_once.has("first_blow")
			if open:
				pre = {"last_any": nb._last_any, "last_slot": nb._last_slot.duplicate(), "recent": nb._recent.duplicate(true)}
			var n0: int = nb.log.size()
			nb.step(S, evs)
			if open and nb._done_once.has("first_blow"):
				first = _first(S, nb, evs, pre, n0)
		# this loop is the sim's host: it empties the tick's events, or every tick re-reads the whole match
		S.out.fx.clear()
		S.out.feed.clear()
	return {"counts": counts, "counts_line": {"seed": seed_, "ticks": t, "T": snappedf(float(S.T), 0.1), "counts": counts}, "first": first if not first.is_empty() else {"seed": seed_, "heard": false, "why": "no landed blow in the match"}}


## The first landed blow was in this tick's events: was first_blow said, and if not, which of the emitter's gates (read before the tick) stopped it.
func _first(S, nb: NarrativeBarks, evs: Array, pre: Dictionary, n0: int) -> Dictionary:
	var blow = null
	for e in evs:
		if str(e.type) == "damage" and ["light", "medium", "heavy"].has(str(e.kind)) and int(e.attacker) >= 0:
			blow = e
			break
	var out: Dictionary = {"seed": int(S.game.seed), "tick": int(S.tick), "heard": false}
	if blow == null:
		out["why"] = "first blow had no attacker"
		return out
	var slot: int = int(blow.attacker)
	out["kind"] = str(blow.kind)
	out["slot"] = slot
	var said: Array = []
	for j in range(n0, nb.log.size()):
		said.append(str(nb.log[j].beat))
	out["said_this_tick"] = said
	if said.has("first_blow"):
		out["heard"] = true
		return out
	var tps: float = float(NarrativeBarks.TICKS_PER_S)
	var tick: int = int(blow.tick) if int(blow.tick) > 0 else int(S.tick)
	var lim: Dictionary = nb._limits
	if not said.is_empty():
		out["why"] = "the tick's one bark went to another beat (" + ", ".join(said) + ")"
	elif tick - int(pre.last_any) < int(float(lim.get("global_gap_s", 3.0)) * tps):
		out["why"] = "global gap: another bark within %.0f s" % float(lim.get("global_gap_s", 3.0))
	elif tick - int(pre.last_slot.get(slot, -1000000)) < int(float(lim.get("per_fighter_gap_s", 8.0)) * tps):
		out["why"] = "the hitter had spoken within %.0f s" % float(lim.get("per_fighter_gap_s", 8.0))
	elif nb._beats.get("first_blow", {}).get("lines", {}).get(nb._ids[slot], []).is_empty():
		out["why"] = "the hitter's fighter has no first_blow line"
	else:
		out["why"] = "no gate found (the pick among this blow's beats, or the beat's chance)"
	return out
