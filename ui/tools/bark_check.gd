extends SceneTree
## The live bark lines (ui/core/narrative_barks.gd; data/narrative/live_barks.json), off in every build until the data's switch says otherwise. Written by Narrative; kept by UI, whose code it reads (moved here from
## render/tools, 2026-12-12). With the lines switched on for the check alone, in two modes: a one-on-one, computer against computer, and a Pile-On with one player on a scripted
## pad (both said outright: with Orb's data a match that names no mode is a Pile-On). No picture, so no screen size.
##   switch    the game makes no lines while the data's switch is off and does while it is on; what it ships as today is printed;
##   data      every line in the file has an approved `source`;
##   untouched a match ends on the same gameplay hash with the lines and without them;
##   same      the same match says the same lines at the same ticks;
##   rules     every line said is a line of the file for that fighter, word for word; none twice inside its cooldown, none inside the gap after another or after the speaker's own last, no fighter over his cap a minute;
##   shown     the HUD shows them, each under the fighter who said it;
##   players   in a Pile-On only the players speak: the HUD has a place for two speakers and puts any other under the second;
##   beats     every beat in the file makes each fighter who has lines for it say one, as himself (made-up events, so the fighters not in the roster yet are read too); a fighter with none stays silent, and nobody
##             speaks after the knock-out.
## An arm with too few lines said fails: its rules would have judged nothing. And planted faults, every run: each rule must catch a log that breaks it.
##   godot --headless --path . --script res://ui/tools/bark_check.gd [-- --ticks=3600]

const APPROVED := ["orb_own_words_hw1", "claude_kept_by_orb_hw11", "ai01_gemini_rewrite_at_orb_direction_hw11", "claude_kept_by_orb_mc", "ai01_gemini_rewrite_orb_reviewed_mc"]
## [name, seed, a Pile-On or not, the lines it must say at least, or its rules judged nothing]. A Pile-On says one today, the opening blow's: no other beat reads anything that happens there (its blows all count as
## light or medium, and a felled enemy is a horde_fall, not a launch). Beats for it, when Narrative writes them, raise that number.
const ARMS: Array = [["one on one, computer against computer", 12345, false, 3], ["one on one, computer against computer", 777, false, 3], ["a Pile-On with one player", 1, true, 1]]

var fails: int = 0
var ticks: int = 3600
var texts: Dictionary = {}   # "<fighter>|<line>" -> its words


func _ok(cond: bool, what: String) -> void:
	print(("ok   " if cond else "FAIL ") + what)
	if not cond:
		fails += 1


## A player's pad for the Pile-On: at the nearest of the pack, a blow four times a second, every fifth a heavy one.
static func _pad(S: SimState, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[0]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd == null or f.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, f)
		if d < bd:
			bd = d
			best = f
	if a.out or best == null:
		return i
	var reach: float = DirHorde.lungeReach(S)
	var dx: float = SimWrap.sdx(a.x, best.x)
	if bd > reach * 0.7:
		i.mx = 1.0 if dx > 0.0 else -1.0
		i.my = clampf((best.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1500.0
	if t % 15 == 0 and bd <= reach:
		i.heavy = t % 75 == 0
		i.light = not i.heavy
	return i


## One match to its end or `ticks`: its hash, what was said, and what the HUD showed ({"shown", "wrong"}: a line it showed under a fighter who didn't say it).
func _run(seed: int, horde: bool, on: bool, hub: UiEventHub = null) -> Dictionary:
	var setup: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"} if horde else {"horde": false}, seed, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": not horde, "p2": true}, setup)
	S.out.fx.clear()
	S.out.feed.clear()
	var nb: NarrativeBarks = NarrativeBarks.make(S, setup, {"enabled": true}) if on else null
	var said: Dictionary = {}   # words -> slots that said them
	var hud := {"shown": 0, "wrong": 0}
	var seen: Dictionary = {}
	var t: int = 0
	while t < ticks and not (S.game.ko != null and S.game.koT > 3.0) and not (S.hordeOn and S.horde.over != 0):
		SimCore.step(S, [_pad(S, t), null, null, null, null] if horde else null)
		if nb != null:
			for b in nb.step(S, S.out.fx):
				said[str(b.text)] = (said.get(str(b.text), []) as Array) + [int(b.speaker)]
				if hub != null:
					hub.consume(b)
			if hub != null:
				hub.advance(1.0 / 60.0)
				for b in hub.barks:
					if not seen.has(b):
						seen[b] = true
						hud.shown += 1
						hud.wrong += 0 if (said.get(b.text, []) as Array).has(b.slot) else 1
		S.out.fx.clear()
		S.out.feed.clear()
		t += 1
	var r := {"hash": str(SimHash.stateHash(S).gameplay), "log": nb.log.duplicate(true) if nb != null else [], "ticks": t, "hud": hud, "ids": S.fighters.map(func(f): return str(f.id)), "horde": S.hordeOn}
	SimCore.dispose(S)
	return r


## How often a log breaks each rule.
func _broken(log: Array, lim: Dictionary) -> Dictionary:
	var gap_any: int = int(float(lim.global_gap_s) * 60.0)
	var gap_slot: int = int(float(lim.per_fighter_gap_s) * 60.0)
	var gap_line: int = int(float(lim.line_cooldown_s) * 60.0)
	var r := {"words": 0, "again": 0, "gap": 0, "own gap": 0, "cap": 0}
	var last_any: int = -1000000
	var last_slot: Dictionary = {}
	var last_line: Dictionary = {}
	var minute: Dictionary = {}
	for e in log:
		var key: String = str(e.id) + "|" + str(e.line)
		var at: int = int(e.tick)
		r.words += 1 if str(texts.get(key, "")) != str(e.text) or str(e.text) == "" else 0
		r.again += 1 if at - int(last_line.get(key, -1000000)) < gap_line else 0
		r.gap += 1 if at - last_any < gap_any else 0
		r["own gap"] += 1 if at - int(last_slot.get(e.slot, -1000000)) < gap_slot else 0
		var m: Array = (minute.get(e.slot, []) as Array).filter(func(x): return at - int(x) < 3600) + [at]
		r.cap += 1 if m.size() > int(lim.max_per_fighter_per_minute) else 0
		minute[e.slot] = m
		last_line[key] = at
		last_any = at
		last_slot[e.slot] = at
	return r


static func _sum(d: Dictionary) -> int:
	return d.values().reduce(func(a, b): return a + b, 0)


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--ticks="):
			ticks = int(a.substr(8))
	var d: Dictionary = NarrativeBarks._load()
	if d.is_empty() or not d.has("beats") or not d.has("limits"):
		_ok(false, "data: live_barks.json reads")
		_end()
		return
	# the switch
	var S0 := SimCore.createSim()
	SimCore.newMatch(S0, 1, {}, {"horde": false})
	var live: bool = bool(d.get("enabled", false))
	print("the lines ship switched %s" % ("ON" if live else "off"))
	_ok((NarrativeBarks.make(S0, {}) != null) == live and NarrativeBarks.make(S0, {}, {"enabled": false}) == null and NarrativeBarks.make(S0, {}, {"enabled": true}) != null, "switch: the game makes the lines exactly when the data's switch is on")
	SimCore.dispose(S0)
	# the data
	var bad: Array = []
	for bk in d.beats:
		for fid in d.beats[bk].lines:
			for l in d.beats[bk].lines[fid]:
				texts[str(fid) + "|" + str(l.id)] = str(l.text)
				if not APPROVED.has(str(l.get("source", ""))):
					bad.append("%s %s %s (%s)" % [bk, fid, l.get("id", "?"), l.get("source", "none")])
	_ok(texts.size() > 0 and bad.is_empty(), "data: each of %d lines has an approved source (%d don't%s)" % [texts.size(), bad.size(), ": " + ", ".join(bad.slice(0, 5)) if not bad.is_empty() else ""])
	# the matches
	var some: Array = []
	for arm in ARMS:
		var name: String = "%s, seed %d" % [arm[0], arm[1]]
		var hub := UiEventHub.new()
		hub.setup_fighters(["protagonist", "anti_hero"], ["ONE", "TWO"])
		var off: Dictionary = _run(arm[1], arm[2], false)
		var on: Dictionary = _run(arm[1], arm[2], true, hub)
		var again: Dictionary = _run(arm[1], arm[2], true)
		var log: Array = on.log
		if log.size() > some.size():
			some = log
		print("%s: %s, %d ticks" % [name, ", ".join(PackedStringArray(on.ids)), on.ticks])
		for e in log:
			print("    t %5d (%5.1f s) slot %d %-12s %-18s %s" % [e.tick, float(e.tick) / 60.0, e.slot, e.id, e.beat, e.text])
		_ok(on.horde == arm[2] and log.size() >= int(arm[3]), "%s: %d lines said (%d at least, or the rows below judge nothing)" % [name, log.size(), arm[3]])
		_ok(off.hash == on.hash and off.ticks == on.ticks, "%s, untouched: the match ends on the same hash with the lines and without" % name)
		_ok(JSON.stringify(log) == JSON.stringify(again.log), "%s, same: played again it says the same lines at the same ticks" % name)
		var br: Dictionary = _broken(log, d.limits)
		_ok(_sum(br) == 0, "%s, rules: words %d, again too soon %d, inside the gap %d, inside his own %d, over the cap %d" % [name, br.words, br.again, br.gap, br["own gap"], br.cap])
		_ok(on.hud.shown > 0 and on.hud.wrong == 0, "%s, shown: the HUD showed %d of the %d lines, %d under a fighter who didn't say it" % [name, on.hud.shown, log.size(), on.hud.wrong])
		if arm[2]:
			var others: int = log.filter(func(e): return int(e.slot) >= SimHorde.seats).size()
			_ok(others == 0, "%s, players: %d lines from the pack" % [name, others])
	_planted(some, d.limits)
	_beats(d)
	_end()


## Each rule against a log that breaks it: a real one with one thing changed.
func _planted(log: Array, lim: Dictionary) -> void:
	if log.is_empty():
		_ok(false, "planted: no log to break")
		return
	var gap: int = int(float(lim.per_fighter_gap_s) * 60.0)
	var e: Dictionary = log[0]
	var words: Dictionary = e.duplicate()
	words.text = str(e.text) + "!"
	var later: Dictionary = e.duplicate()
	later.tick = int(e.tick) + gap
	var close: Dictionary = e.duplicate()
	close.tick = int(e.tick) + 1
	close.slot = int(e.slot) + 1
	var own: Dictionary = e.duplicate()
	own.tick = int(e.tick) + gap - 1
	var many: Array = []
	for k in range(int(lim.max_per_fighter_per_minute) + 1):
		var m: Dictionary = e.duplicate()
		m.tick = int(e.tick) + k * gap
		many.append(m)
	var got: Array = [_broken([words], lim).words, _broken([e, later], lim).again, _broken([e, close], lim).gap, _broken([e, own], lim)["own gap"], _broken(many, lim).cap]
	_ok(got.min() > 0, "planted: a changed word, a line again too soon, one inside the gap, one inside the speaker's own and one over the cap are each caught (%s)" % str(got))


## Every beat by a made-up event: one fresh set of lines a case, the beat's chance at 1.
func _beats(d: Dictionary) -> void:
	var S := SimCore.createSim()
	SimCore.newMatch(S, 4242, {}, {"horde": false})
	var cases: int = 0
	var bad: Array = []
	for bk in d.beats:
		for fid in d.beats[bk].lines:
			if (d.beats[bk].lines[fid] as Array).is_empty():
				continue
			cases += 1
			var nb := NarrativeBarks.make(S, {}, {"enabled": true})
			nb._ids = [fid, "RIVAL" if fid != "RIVAL" else "PROTAGONIST"]
			nb._beats[bk].chance = 1.0
			var e = _event(bk, nb)
			if e == null:
				bad.append("%s has no event here: add it to _event" % bk)
				break
			var got: Array = []
			S.tick = 10000
			for k in range(40):   # (two could speak at some events, and the match's own hash picks: a few ticks until it is him)
				S.tick += 700
				e.tick = S.tick
				if bk == "after_chain":
					nb._chain_at[0] = S.tick - 10
				got = nb.step(S, [e])
				if not got.is_empty():
					break
			if got.is_empty() or int(got[0].speaker) != 0 or not (d.beats[bk].lines[fid] as Array).any(func(l): return str(l.text) == str(got[0].text)):
				bad.append("%s %s: %s" % [bk, fid, "nothing" if got.is_empty() else str(got[0].text)])
	_ok(cases > 0 and bad.is_empty(), "beats: each of %d beats makes every fighter with lines for it say one of his own, as himself (%d cases; %d don't%s)" % [d.beats.size(), cases, bad.size(), ": " + ", ".join(bad.slice(0, 5)) if not bad.is_empty() else ""])
	var mute := NarrativeBarks.make(S, {}, {"enabled": true})
	mute._ids = ["REFERENCE", "REFERENCE"]
	var blow = _event("heavy_landed", mute)
	blow.tick = 500
	_ok(mute.step(S, [blow]).is_empty(), "beats: a fighter with no lines (REFERENCE, who plays the pack) says nothing")
	var last := NarrativeBarks.make(S, {}, {"enabled": true})
	last._ids = ["PROTAGONIST", "RIVAL"]
	last._beats["guard_caught"].chance = 1.0
	var ko := SimState.FxEvent.new()
	ko.type = "ko"
	ko.tick = 900
	last.step(S, [ko])
	var after = _event("guard_caught", last)
	after.tick = 5000
	_ok(last.step(S, [after]).is_empty(), "beats: after the knock-out nobody speaks")
	SimCore.dispose(S)


## The event that starts a beat with fighter 0 as its speaker (and what the reader must remember for it), or null for a beat not known here.
static func _event(bk: String, nb: NarrativeBarks):
	var e := SimState.FxEvent.new()
	if bk != "first_blow":
		nb._done_once["first_blow"] = true
	match bk:
		"first_blow", "after_chain", "low_health_swing":
			e.type = "damage"; e.kind = "light"; e.attacker = 0.0; e.victim = 1.0 if bk == "first_blow" else -1.0
			if bk == "low_health_swing":
				nb._core_stage[0] = 2
		"heavy_landed":
			e.type = "damage"; e.kind = "heavy"; e.attacker = 0.0; e.victim = -1.0
		"heavy_taken":
			e.type = "damage"; e.kind = "heavy"; e.attacker = -1.0; e.victim = 0.0
		"guard_caught":
			e.type = "cue"; e.kind = "perfect_block"; e.actor = 0.0
		"missed":
			e.type = "cue"; e.kind = "miss"; e.actor = 0.0
		"launch_given":
			e.type = "launch"; e.actor = 1.0; e.target = 0.0   # (actor is the body sent, target the launcher)
		"stuck":
			e.type = "lodge"; e.actor = 0.0
		"flurry_taken":
			e.type = "cue"; e.kind = "stagger"; e.text = "flurry"; e.actor = 0.0
		"taunt_start":
			e.type = "cue"; e.kind = "taunt_start"; e.actor = 0.0
		"last_stand_ready":
			e.type = "last_stand_ready"; e.actor = 0.0
		"absorb_signature":
			e.type = "beam_outcome"; e.kind = "HIT"; e.actor = 1.0; e.target = 0.0
		"finisher_landed", "finisher_survived":
			e.type = "cue"; e.kind = "last_look"; e.source = bk; e.actor = 0.0
		"exchange_break":
			e.type = "cue"; e.kind = "brawl_end"; e.text = "idle"; e.amount = 600.0; e.actor = 0.0; e.target = -1.0
		_:
			return null
	return e


func _end() -> void:
	print("BARK CHECK: %d check(s) failed" % fails)
	quit(0 if fails == 0 else 1)
