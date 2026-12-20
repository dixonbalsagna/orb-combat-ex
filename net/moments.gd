class_name NetMoments
extends RefCounted
## The partner inset's moments on confirmed ticks (Game Design's rulings-2026-12-20 section 8: online it opens only on what both machines agree
## happened; Camera's docs/camera/partner-inset-plan.md; docs/net/confirmed-moments.md). In a network match each tick runs first on a guess at the
## other PC's input, and the game draws that first run's events; a late input can run the tick again, and the guess's events are then dropped.
## So the inset reads this record instead: NetLan sets keep as its session's keepFn, the session keeps it after every run of a tick (a re-run's
## replaces the run before's), and hands it over once the tick is final (NetSession.takeKept, NetLan.moments, the sim host's net_moments).
## keep reads the state and writes nothing in it; nothing here is hashed, sent or saved.

## The cue kinds kept (SimFx.cue's name: the event's kind), and the other event types kept whole. Camera's first list (2026-12-20): a seat
## down, a wind-up and whom it's at, a body broken (and how hard), a slam, a body felled, a transformation, and the beam struggle's end (its
## start is the record's clash). The render side may set its own lists before a match (static, not the sim's): the next match keeps those.
static var cues: Array = ["horde_down", "horde_wind", "horde_break", "horde_slam", "horde_fall", "beam_clash_end"]
static var types: Array = ["tier_up"]


## Tick t's record, read after the step: {"t": S.tick (the stamp its events carry; the state after that many ticks), "fights": one per fight,
## the match's own first (two rings or two fights: each, in its own index)}. A fight's: {"fight": i, "cues": the kept events as dictionaries
## (type, tick and the fields the digest reads of that type: SimHash.FX_FIELDS; a cue's are actor, kind, text, source), "seats": per seat
## (a Pile-On's SimHorde.seats, else the pair) [stage (DirHorde.stage: 0 over half, 1, 2, 3 on its last legs), worn (hd.worn, -1 off a horde
## match), hp, maxhp], "clash": [A's slot, D's slot, the meeting point mid] while a beam struggle or clash is on, else [], "slams": the
## slammed body's slot -> its juggle's sends (catches included) on the slam's tick}.
static func keep(S: SimState, _t: int) -> Dictionary:
	var fights: Array = []
	var n: int = 1 if S.stage == null else S.stage.fights.size()
	var cur: int = 0 if S.stage == null else S.stage.cur
	for i in range(n):
		if i == cur:
			fights.append(_fight(S, i, S.fighters, S.game, S.out))
		else:
			var r = S.stage.fights[i]
			fights.append(_fight(S, i, r.fighters, r.game, r.out))
	return {"t": S.tick, "fights": fights}


static func _fight(S: SimState, i: int, fighters: Array, game, out) -> Dictionary:
	var kept: Array = []
	var slams: Dictionary = {}
	for e in out.fx:
		if e.tick != S.tick:
			continue   # an earlier tick's, still in the list the game drains once a frame (a frame of two ticks, or one the game hasn't drawn): kept in its own tick's record
		var isCue: bool = e.type == "cue"
		if not ((isCue and cues.has(e.kind)) or (not isCue and types.has(e.type))):
			continue
		var d: Dictionary = {"type": e.type, "tick": e.tick}
		for f in SimHash.FX_FIELDS.get(e.type, []):
			d[f] = e.get(f)
		kept.append(d)
		if isCue and e.kind == "horde_slam":
			var a: int = int(e.actor)
			if a >= 0 and a < fighters.size():
				slams[a] = fighters[a].jug.sends if fighters[a].jug != null else -1
	var seats: Array = []
	for k in range(mini(SimHorde.seats if S.hordeOn else 2, fighters.size())):
		var P = fighters[k]
		seats.append([DirHorde.stage(P), int(P.hd.worn) if P.hd != null else -1, P.hp, P.maxhp])
	var clash: Array = []
	var c = game.clash if game != null else null
	if c != null:
		clash = [fighters.find(c.A), fighters.find(c.D), c.mid]
	return {"fight": i, "cues": kept, "seats": seats, "clash": clash, "slams": slams}


## A record as one string, to compare two runs' records (the check's); its order is the record's own.
static func digest(rec: Dictionary) -> String:
	return JSON.stringify(rec, "", false, true)
