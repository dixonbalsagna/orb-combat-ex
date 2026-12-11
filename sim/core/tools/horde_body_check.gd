extends SceneTree
## A Pile-On body made fresh is set up like any fighter, for every switch a body holds state for (the EP's brief, 2026-12-10, from Performance's
## find: SimHorde._bodySetups gave a refill no flee or well state, and fresh() copied a new fighter's nulls over the match's, so with Orb's trial
## switches on the well's and the flee's ticks hit a null for every refilled body, two SCRIPT ERROR families every tick).
##   godot --headless --path . --script res://sim/core/tools/horde_body_check.gd   (CI: tools/gate.mjs --verdict, so a SCRIPT ERROR line fails it; ~30 s)
## Row 1, the list: every Fighter field that sim/core/state.gd holds "while S.<name>On" is a switch with a body's state; its setup key <name>
##   (or KEY_OF's) turns it on for a match.
## Row 2, every switch: all of them on, a body made fresh (each refill, and a seat a pad takes for the first time) equals a new match's body of
##   that fighter two objects deep (position, keys, the horde's part aside), and on every tick of the run every body has each state a new match's has.
## Row 3, Orb's trial: every trial switch on as net/tools/trial.gd turns them on, and the Pile-On's kept target, a seeded run with refills: on every
##   tick every body has each state a new match's has, and a refill's wind starts full.
## On the code before the fix rows 2 and 3 fail; that tree is the negative control (docs/sim/runs/3fad50274/horde-body-setup/).

const STATE: String = "res://sim/core/state.gd"
const KEY_OF: Dictionary = {}   # a switch whose setup key isn't its S.<name>On name: name -> key (none today)
const SKIP: Array = ["x", "y", "z", "vx", "vy", "face", "keys", "hd", "out", "ai", "input"]   # (horde_check's reading 3)
const BASE: Dictionary = {"horde": true, "intro": false, "planet": 7, "touch": 2, "planetGen": 3}

var fails: int = 0
var checks: int = 0
var fields: Dictionary = {}   # field -> its switch's name (the S.<name>On it is held under)


func ok(c: bool, what: String) -> void:
	checks += 1
	if not c:
		fails += 1
		print("FAIL  " + what)
	else:
		print("ok    " + what)


## The Fighter fields state.gd holds under a switch: `var <field> = null   # ... while S.<name>On ...`.
func _list() -> Dictionary:
	var out: Dictionary = {}
	var re := RegEx.new()
	re.compile("^\\tvar (\\w+) = null\\s*#.*?while S\\.(\\w+)On\\b")
	var inFighter: bool = false
	for line in FileAccess.get_file_as_string(STATE).split("\n"):
		if line.begins_with("class "):
			inFighter = line.begins_with("class Fighter:")
			continue
		if not inFighter:
			continue
		var m := re.search(line)
		if m != null:
			out[m.get_string(1)] = m.get_string(2)
	return out


func _key(name: String) -> String:
	return String(KEY_OF.get(name, name))


## Every switch in the list on, with BASE and `more`.
func _su(more: Dictionary = {}) -> Dictionary:
	var su: Dictionary = BASE.duplicate()
	for fl in fields:
		su[_key(fields[fl])] = true
	su.merge(more, true)
	return su


func _match(su: Dictionary, two: bool = false, seed: int = 5) -> SimState:
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": not two}, su)
	return S


## Fields of a against b, walking script variables, into objects two deep; the names in skip are left out (horde_check's _diff).
func _diff(a, b, path: String, skip: Array, depth: int, out: Array) -> void:
	for p in a.get_property_list():
		if not (p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE) or skip.has(p.name):
			continue
		var va = a.get(p.name)
		var vb = b.get(p.name)
		if typeof(va) == TYPE_OBJECT and va != null and typeof(vb) == TYPE_OBJECT and vb != null:
			if depth > 0 and va.get_script() == vb.get_script():
				_diff(va, vb, path + p.name + ".", [], depth - 1, out)
			continue
		if typeof(va) != typeof(vb) or va != vb:
			out.append("%s%s: %s vs %s" % [path, p.name, str(va).left(40), str(vb).left(40)])


## The listed fields a new match's body has (not null): fd is null for a fighter whose data has no form steps.
func _held(ref) -> Array:
	var h: Array = []
	for fl in fields:
		if ref.get(fl) != null:
			h.append(fl)
	return h


## Bodies missing one of the held fields this tick, as "slot:field".
func _missing(S: SimState, held: Array) -> Array:
	var m: Array = []
	for k in range(S.fighters.size()):
		for fl in held:
			if S.fighters[k].get(fl) == null:
				m.append("%d:%s" % [k, fl])
	return m


## A scripted pad: moves, taps light, sometimes heavy, sometimes dodges; the same every run (horde_check's).
func _pad(t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mx = 1.0 if (t / 90) % 2 == 0 else -1.0
	i.light = t % 17 == 0
	i.heavy = t % 61 == 0
	i.dodge = t % 97 == 0
	return i


## A run where every place in the fight falls `after` ticks after it came in (horde_check's _scripted, cut down): each refill, made again in place at
## once, against ref; every tick, every body against the held fields. `joinAt` >= 0: seat 1's pad joins on that tick (its first body is made fresh).
func _run(S: SimState, ticks: int, after: int, ref, held: Array, seatRef = null, joinAt: int = -1) -> Dictionary:
	var r := {"refills": 0, "diffs": [], "missTicks": 0, "miss": [], "joined": false, "seatDiffs": [], "fullWind": 0, "endT": -1}
	var since: Array = [0, 0, 0, 0, 0]
	for t in range(ticks):
		var outs: Array = []
		for f in S.fighters:
			outs.append(f.out)
		if t == joinAt:
			SimCore.toggleAI(S, 1)   # a pad takes seat 1
		SimCore.step(S, [_pad(t), null, null, null, null])
		S.out.fx.clear()
		S.out.feed.clear()
		var m: Array = _missing(S, held)
		if not m.is_empty():
			r.missTicks += 1
			if r.miss.size() < 6:
				r.miss.append("tick %d: %s" % [t, ", ".join(m)])
		if t == joinAt and seatRef != null and outs[1] and not S.fighters[1].out:
			r.joined = true
			var P = S.fighters[1]
			SimHorde.fresh(S, 1, String(P.id), P.x, P.y)   # (again, in place: compared at once, before any of the sim's tick has run on it)
			_diff(P, seatRef, "", SKIP, 2, r.seatDiffs)
		for k in range(2, 5):
			var f = S.fighters[k]
			if f.out:
				continue
			if outs[k]:   # came in this tick
				r.refills += 1
				if f.fle != null and f.fle.wind == SimFlee.windMax:
					r.fullWind += 1
				if ref != null and r.diffs.size() < 12:
					SimHorde.fresh(S, k, String(SimHorde.packCfg(f.hd.kind).fighter), f.x, f.y)
					var d: Array = []
					_diff(f, ref, "", SKIP, 2, d)
					if not d.is_empty():
						r.diffs.append("refill %d: %s" % [r.refills, ", ".join(d.slice(0, 6))])
				since[k] = 0
			else:
				since[k] += 1
				if since[k] >= after and f.hd.phase != 6:
					DirHorde.fell(S, k, 1)
		if SimCore.ended(S):
			r.endT = t
			break
	return r


func _row1() -> void:
	print("-- row 1: the switches a body holds state for (sim/core/state.gd's Fighter)")
	fields = _list()
	print("  fields: %s" % JSON.stringify(fields))
	ok(fields.has("wel") and fields.has("fle") and fields.size() >= 6, "the list reads state.gd: the well's and the flee's among %d fields" % fields.size())
	var S := _match(_su())
	var off: Array = []
	for fl in fields:
		var nm: String = String(fields[fl]) + "On"
		if S.get(nm) != true:
			off.append("%s (S.%s by setup key %s)" % [fl, nm, _key(fields[fl])])
	ok(off.is_empty(), "each switch's setup key turns it on for the match: %s" % ("all %d" % fields.size() if off.is_empty() else "NOT " + ", ".join(off) + "; name its key in KEY_OF"))
	var lacking: Array = []
	for fl in fields:
		if fl != "fd" and S.fighters[2].get(fl) == null:
			lacking.append(fl)
	ok(lacking.is_empty(), "a new match's place has every listed state with them on, fd aside (data): %s" % ("yes" if lacking.is_empty() else "NOT " + ", ".join(lacking)))


func _row2() -> void:
	print("-- row 2: every switch on; a body made fresh against a new match's")
	var ref = _match(_su()).fighters[2]   # a new match's place: the same fighter as every refill (horde.json's pack is one fighter)
	var seatRef = _match(_su(), true).fighters[1]   # a new match's seat 1 with a pad on it
	var held: Array = _held(ref)
	print("  held by a new match's place: %s" % ", ".join(held))
	var S := _match(_su())
	var r: Dictionary = _run(S, 2400, 30, ref, held, seatRef, 40)
	for d in r.diffs:
		print("  " + d)
	ok(r.refills >= 40, "40 refills or more (%d)" % r.refills)
	ok(r.diffs.is_empty(), "every refill made fresh equals a new match's place (%d compared)" % mini(r.refills, 12))
	if not r.seatDiffs.is_empty():
		print("  seat: " + ", ".join(r.seatDiffs.slice(0, 8)))
	ok(r.joined and r.seatDiffs.is_empty(), "seat 1's first body, a pad joining at tick 40, equals a new match's seat (joined %s, %d fields differ)" % [r.joined, r.seatDiffs.size()])
	for m in r.miss:
		print("  " + m)
	ok(r.missTicks == 0, "every tick, every body has each state a new match's place has (%d ticks short)" % r.missTicks)


func _row3() -> void:
	print("-- row 3: Orb's trial switches (net/tools/trial.gd) and the kept target, in a Pile-On")
	var why: String = NetTrial.apply(true)
	ok(why == "", "the trial switches on: %s" % ("every row" if why == "" else why))
	var tc: Dictionary = DirInterrupt.data().target
	var was = tc.get("enabled", false)
	tc.enabled = true
	print("  " + NetTrial.line())
	var su: Dictionary = BASE.duplicate()
	su.merge(NetTrial.SETUP, true)
	var ref = _match(su).fighters[2]
	var held: Array = _held(ref)
	print("  held by a new match's place: %s" % ", ".join(held))
	ok(held.has("wel") and held.has("fle"), "a trial match's place holds the well's and the flee's state")
	var S := _match(su, false, 11)
	var r: Dictionary = _run(S, 3600, 45, null, held)
	for m in r.miss:
		print("  " + m)
	ok(r.refills >= 40, "40 refills or more (%d)" % r.refills)
	ok(r.missTicks == 0, "every tick, every body has each state a new match's place has (%d ticks short)" % r.missTicks)
	ok(r.fullWind == r.refills, "every refill's wind starts full (%d of %d)" % [r.fullWind, r.refills])
	tc.enabled = was
	NetTrial.apply(false)


func _init() -> void:
	_row1()
	_row2()
	_row3()
	print("horde body: %d checks run" % checks)
	print("HORDE BODY: %d check(s) failed" % fails)   # (the line tools/gate.mjs --verdict reads)
	quit(1 if fails > 0 else 0)
