extends SceneTree
## throw-wide at a REAL struggle's end (docs/camera/pending/throw-wide): two beams, the real director, the launch shot allowed, played until the two are
## together again. Ten seeds, either one winning, the loser level with the winner, over him or under him; against the computer, two people, a demo and both
## seats of a network match. (throw_wide_check.gd poses its bodies, so the launch shot never came: QA found nine real throws of ten without the move.)
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/throw_real_check.gd -- [--old] [--want=<tag>,<tag>] [--trace]
## --old asks the same with the switch off: it must fail. In Orb's state only (node tools/orb-state.mjs .): the struggle's own view is a trial switch too.
const VW := 1280.0
const VH := 720.0
const JOLT := 0.094     # the most a picture's pace may change in a tick, widths (the EP's line for a throw)
const DROP_DOWN := 150.0   # ... and for a body that lies on the ground, where nothing else moves it that far
const DROP := 200.0     # the simulation sometimes puts a landed body this much lower or more in one tick: no picture can follow that without a jump, so ...
const RUSH := 60.0      # units a tick: closing faster than this with nobody flying, somebody is rushing back in: the ordinary camera's, as it is without the move ...
const RUSH_JOLT := 0.34   # ... so from there on the pace is printed, and asked only not to pass what the switched-off picture does at its worst (0.332, a network seat)
const DROP_FOR := 4     # ... this many ticks from it on aren't asked, and are printed
const BIG := 43.0       # px at 720p: nobody is drawn smaller than this, or than he was at the release where the struggle was further out already (the EP, 26 December)
const BETWEEN := 0.1     # the most a fighter's place in the picture may move in half a tick, widths (a thrown one crosses 0.05 on his own)
const LIES := 37.0      # units: half a body, laid out flat
const STANDS := 12.0    # ... and half its width, standing
const DOOR := 12.0      # px: while the door between the two halves shuts, a body this near its line stands in the doorway, part of him in each half (printed, not asked)
# where the struggle starts: how far apart, how much higher the loser stands, the winner's tier and the loser's, how high over the ground. The last eight are QA's
# own starts (docs/qa/pending/look-smoke, rows s20 and s20b), which found what the first three could not.
const FORMS := {
	"flat": [1500.0, 0.0, 4.0, 1.0, 500.0], "up": [1500.0, 900.0, 4.0, 1.0, 500.0], "down": [1500.0, -900.0, 4.0, 1.0, 500.0],
	"touch": [3.0, 19.0, 4.0, 1.0, 420.0], "arm": [58.0, 0.0, 4.0, 1.0, 400.0], "arms": [114.0, -31.0, 4.0, 1.0, 380.0],
	"near": [58.0, 0.0, 4.0, 2.0, 400.0], "mid": [460.0, 45.0, 3.0, 1.0, 400.0], "slope": [546.0, 349.0, 3.0, 1.0, 400.0], "wide": [1940.0, -113.0, 4.0, 1.0, 400.0],
	"over3": [600.0, 1200.0, 3.0, 1.0, 400.0], "over4": [600.0, 1200.0, 4.0, 1.0, 400.0], "under3": [600.0, -1200.0, 3.0, 1.0, 400.0], "under4": [600.0, -1200.0, 4.0, 1.0, 400.0]}
var on := true
var trace := false
var door := true
var focus := -99
var whole := -1.0   # --whole=<widths>: SplitRig.throw_whole, instead of the data's (0: off)
var soon := -1.0   # --soon=<ticks>: SplitRig.throw_soon, instead of the camera's own (0: off, the control for throw-soon)
var freeze := -1   # --freeze=<ticks>: how long the blow that ends a struggle holds the thrown one (beamStruggle.burst.run.freezeTicks), instead of the data's
var want: PackedStringArray = []
## A half's own fighter goes up or down in it by at most this share of its height in a tick, from the parting to the joining: 0.045 of the width, what the camera's own rule allows a picture (CamParams.TRAVEL_MAX),
## set on 30 December before the count. The step is taken apart on the tick itself: what the picture did (where the place they stood on goes in it) and what they did (from there to where they are now).
## The row is about the picture's own: the step is over the line, the picture's part of it alone is too, and it's larger than theirs alone, so the picture didn't merely follow them.
## The rest is told beside it: theirs (a rush, a hit, a landing takes them that far on its own) and together (neither alone is over). Asked where join-own is on; told elsewhere. --join=on|off: it, whatever the data says, and the row is asked either way (off must fail it).
const HALF_STEP := 0.08
## Of the picture's own, one that builds up or dies away is EASED and told, not asked: its part changes by at most HALF_STEP from the tick before (a picture that was still counts as 0), and it's over
## the line for at most HALF_FOR ticks running once they themselves have stopped (their part is under it). A picture that catches up with a rush has to land; what it may not do is start or stop at once. (Set after the first sorting had been seen: 30 December.)
const HALF_FOR := 3
var join := ""
var halves_seen := 0   # throws with two halves
var steps: Array = []   # every one over the line: [share of the height, throw, player, tick, how far the split was open, whose, the picture's part, theirs, what was going on]
var rows := 0
var meet_most := 0.0   # how far apart the halves' pictures are while the split is nearly shut, the worst of all throws, of the width
var meet_at := ""
var failed := 0
## Faults that are known and wait for their mend (the EP, 31 December). The bars stay where they are: a throw on this list that is as it's written here is printed as KNOWN FAULT and doesn't make the run red.
## Anything else does: another throw over a bar, a listed one on other or more ticks or more than WORSE above its number, and a listed one that's cured, until it's taken off.
## The list counts only with the switches it was read with (_listed). --no-known: without it, and then both rows are red.
## whole: the ticks somebody isn't whole on, those with a picture between two ticks as well, and how far past the edge (of the height). half: the ticks over the halves' line, and the most.
const KNOWN_WHOLE := {"solo2-won-mid": [[12], [12, 13], 19.0 / 720.0]}
const KNOWN_HALF := {"solo7-lost-over4": [[17, 18, 19], 0.094], "solo1-lost-over4": [[17, 18, 19], 0.094]}
const WORSE := 0.005
var known := true
var played: Dictionary = {}   # the throws that were asked


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


func _rig(S: SimState, red: bool, human: int, seat: int) -> SplitRig:
	var r := SplitRig.new()   # (as main.gd sets it)
	r.swing_view = CamPlaces.piece("swingView")
	r.peak_launch = CamPlaces.piece("peakLaunch")
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = red
	r.test_human_slot = human
	r.net_seat = seat
	r.throw_wide = on
	if whole >= 0.0:
		r.throw_whole = whole
	if soon >= 0.0:
		r.throw_soon = soon
	if join != "":
		r.join_own = join == "on"
	r.door_ease = door
	r.reset(S, VW, VH)
	return r


func _init() -> void:
	for a in OS.get_cmdline_user_args():
		on = on and a != "--old"
		trace = trace or a == "--trace"
		known = known and a != "--no-known"
		door = door and a != "--no-door-ease"   # the rows below fail without the ease in the door (SplitRig.door_ease)
		if a.begins_with("--focus="):
			focus = int(a.substr(8))
		if a.begins_with("--whole="):
			whole = float(a.substr(8))
		if a.begins_with("--soon="):
			soon = float(a.substr(7))
		if a.begins_with("--freeze="):
			freeze = int(a.substr(9))
			DirInterrupt.data().beamStruggle.burst.run.freezeTicks = freeze
		if a.begins_with("--join="):
			join = a.substr(7)
			if not join in ["on", "off"]:
				print("throw_real_check: FAILED to start: --join=on or --join=off")
				quit(2)
				return
		if a.begins_with("--want="):
			want = a.substr(7).split(",")
	if not CamPlaces.piece("throwWide"):
		print("throw_real_check: FAILED to start: it needs Orb's state (node tools/orb-state.mjs .): the move is built on switches that are off in this data")
		quit(2)
		return
	print("throw_real_check: struggle burst %s, the blow holds him %s ticks, throw-whole %.3f, throw-soon %.1f ticks" % [str(DirInterrupt.data().beamStruggle.burst.enabled), str(DirInterrupt.data().beamStruggle.burst.run.freezeTicks), whole if whole >= 0.0 else SplitRig.new().throw_whole, soon if soon >= 0.0 else SplitRig.new().throw_soon])
	var unlike: String = _listed()
	print("KNOWN FAULTS: %d on the list; %s" % [KNOWN_WHOLE.size() + KNOWN_HALF.size(), "it counts in this run" if unlike == "" else "it does NOT count in this run (%s)" % unlike])
	known = unlike == ""
	var forms := ["flat", "up", "down"]
	var thrown := {}
	for sd in range(1, 11):
		for w in [0, 1]:
			thrown[_one("solo", sd, w, forms[(sd + w) % 3])] = true
	for sd in range(1, 4):
		for w in [0, 1]:
			for mode in ["solo", "two", "demo", "seat0", "seat1"]:
				_one(mode, sd, w, forms[(sd + w + (1 if mode == "solo" else 0)) % 3])
	var qa := ["near", "mid", "slope", "wide", "over3", "over4", "under3", "under4"]
	for k in range(qa.size()):
		for w in [0, 1]:
			for j in range(2):
				_one("solo", 1 + (k + 3 * j + w) % 9, w, qa[k])
	for sd in [4, 15]:   # (they have changed sides as the two halves become one)
		_one("solo", sd, 1, "near" if sd == 4 else "mid")
	for form in ["touch", "arm", "arms"]:   # (thrown from close up he is at the edge five ticks after he leaves)
		for sd in range(1, 9):
			_one("solo", sd, sd % 2, form)
	if want.is_empty():   # (each mode is asked with the loser level, over and under)
		if known:
			for tag in KNOWN_WHOLE:
				if not played.has(tag):
					ok(false, "the known fault %s, somebody not whole: that throw isn't played any more, so nothing was asked" % tag)
		ok(thrown.has(0) and thrown.has(1), "either one was thrown, by real struggles won by either")
	steps.sort_custom(func(p, q): return p[0] > q[0])
	for q in steps:
		print("  HALF STEP, %s: %.3f of the height, %.0f px: %s, player %d, tick %d, the split %.2f open; the picture's part %+.3f, theirs %+.3f; %s" % [q[5], q[0], q[0] * VH, q[1], q[2], q[3], q[4], q[6], q[7], q[8]])
	for whose in ["THE PICTURE", "EASED", "THE FIGHTER", "TOGETHER"]:
		var of: Array = steps.filter(func(q): return q[5] == whose)
		var in_: Dictionary = {}
		for q in of:
			in_[q[1]] = true
		print("HALF STEPS, %s: %d ticks in %d of %d throws, the most %.3f" % [whose, of.size(), in_.size(), halves_seen, of[0][0] if not of.is_empty() else 0.0])
	var over: Array = steps.filter(func(q): return q[5] == "THE PICTURE")
	var in_throws: Dictionary = {}
	for q in over:
		in_throws[q[1]] = true
	var asked: bool = join != "" or SplitRig.new().join_own
	var said: String = "in %d of %d throws with two halves, the picture starts or stops moving a half's own fighter up or down in it by more than %.2f of the height at once, or moves them so for over three ticks (none may; the most %.3f, %s); join-own %s" % [in_throws.size(), halves_seen, HALF_STEP, over[0][0] if not over.is_empty() else 0.0, over[0][1] if not over.is_empty() else "none", join if join != "" else ("on" if asked else "off")]
	if asked:
		ok(halves_seen >= (1 if not want.is_empty() else 30) and over.all(func(q): return known and KNOWN_HALF.has(q[1])), said + ("; the listed ones are asked below" if known else ""))
		if known:
			for tag in KNOWN_HALF:
				_known_half(tag, over.filter(func(q): return q[1] == tag))
	else:
		print("HALF STEPS (told, join-own is off): %s" % said)
	print("throw_real_check: the halves' pictures at most %.4f of the width apart while nearly shut (%s)" % [meet_most, meet_at])
	print("throw_real_check: %s" % (("%d checks passed" % rows + (", with %d KNOWN FAULTS on the list" % (KNOWN_WHOLE.size() + KNOWN_HALF.size()) if known else "")) if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


## "" if the list of known faults counts in this run, or why it doesn't: it was read in Orb's state, whole, with no switch of this check's own.
func _listed() -> String:
	if not known:
		return "--no-known"
	if not want.is_empty() or not on or not door or whole >= 0.0 or soon >= 0.0 or freeze >= 0 or join != "":
		return "a switch of this check is given"
	var r := SplitRig.new()
	var b: Dictionary = DirInterrupt.data().beamStruggle.burst
	if not r.join_own or absf(r.throw_whole - 0.07) > 0.0001 or absf(r.throw_soon - 1.0) > 0.0001 or not bool(b.enabled) or absf(float(b.run.freezeTicks) - 4.0) > 0.0001:
		return "another state: join-own %s, throw-whole %.3f, throw-soon %.1f, burst %s, held %s ticks" % [r.join_own, r.throw_whole, r.throw_soon, b.enabled, b.run.freezeTicks]
	return ""


## Prints a listed fault, and asks that it's neither worse nor another nor cured.
func _known_row(what: String, now: String, then: String, cured: bool, same: bool) -> void:
	print("KNOWN FAULT %s: %s (on the list: %s)" % [what, now, then])
	ok(same and not cured, "the known fault %s %s" % [what, "is cured: take it off the list" if cured else ("is as listed, no worse" if same else "is worse than listed, or another one")])


func _known_half(tag: String, over: Array) -> void:
	var was: Array = KNOWN_HALF[tag]
	if not played.has(tag):
		ok(false, "the known fault %s, the halves' row: that throw isn't played any more, so nothing was asked" % tag)
		return
	var at: Array = over.map(func(q): return int(q[3]))
	at.sort()
	var most: float = 0.0
	for q in over:
		most = maxf(most, float(q[0]))
	_known_row("%s, the halves' row" % tag, "%.3f of the height on ticks %s" % [most, at], "%.3f on %s" % [was[1], was[0]], over.is_empty(), at.all(func(u): return was[0].has(u)) and most <= float(was[1]) + WORSE)


func _one(mode: String, sd: int, win: int, form: String) -> int:
	var tag := "%s%d-%s-%s" % [mode, sd, "won" if win == 0 else "lost", form]
	if not want.is_empty() and not want.has(tag):
		return -1
	var two: bool = mode == "two"
	DirAI.level = "easy" if win == 0 else "hard"
	var S := SimCore.createSim()
	SimCore.newMatch(S, sd, {"p1": false, "p2": not two}, {"horde": false, "intro": false, "v2": [true, true], "planet": 7, "touch": 3, "planetGen": 3, "planetSize": "medium"})
	var A = S.fighters[0]
	var D = S.fighters[1]
	for f in S.fighters:
		f.hp = 100000.0
		f.ki = 100.0
	var how_far: Array = FORMS[form]
	A.tier = float(how_far[2] if win == 0 else how_far[3])
	D.tier = float(how_far[2] if win == 1 else how_far[3])
	var xa: float = SimWrap.wrap(3100.0 * float(sd) + 700.0)
	var xd: float = SimWrap.wrap(xa + float(how_far[0]) * (1.0 if sd % 2 == 0 else -1.0))
	var top: float = maxf(WorldTerrain.groundY(S, xa), WorldTerrain.groundY(S, xd)) + float(how_far[4])
	var high: int = (1 - win) if float(how_far[1]) >= 0.0 else win   # who stands higher
	var none := SimIntent.new()
	var red: bool = sd % 3 != 0
	for f in S.fighters:
		f.x = xa if f == A else xd
		f.y = top
	var r: SplitRig = _rig(S, red, {"solo": 0, "two": -2, "demo": -1, "seat0": 0, "seat1": 1}[mode], {"seat0": 0, "seat1": 1}.get(mode, -1))
	for k in range(30):
		SimCore.step(S, [none, none if two else null])
		r.step(S, VW, VH, S.out.fx.duplicate())
		S.out.fx.clear()
		S.out.feed.clear()
	for k in range(2):
		var f = S.fighters[k]
		f.x = xa if k == 0 else xd
		f.y = top + (absf(float(how_far[1])) if k == high else 0.0)
		f.vx = 0.0
		f.vy = 0.0
		f.state = "locked"
	var ex = DirExchange.newEx(A, D, "sig")
	DirExchange.install(S, ex)
	DirBeamSpace.meetMid = 0.5
	DirBeam.startClash(S, ex, "", 0.0)
	DirBeamSpace.meetMid = -1.0
	var toward: int = SimStrikeRead.RIGHT if SimWrap.sdx(xa, xd) >= 0.0 else SimStrikeRead.LEFT
	var flick := {}
	var rel := -1
	var n := {"out": [0.0, "", -1, 0], "off": [], "meet": 0.0, "meet_u": -1, "wide": false, "excused": 0, "door": 0, "push": 0, "side": 0, "next": -1, "shot": "", "cuts": 0, "jolt": 0.0, "at": -1, "zin": 0.0, "split": -1, "far": Vector2.ZERO, "small": 9999.0, "under": 0.0, "back": -1, "opens": 0, "part": [], "hop": 0.0, "hop_at": -1}
	var loser := -1
	var was: Array = []
	var pace := Vector2.ZERO
	var zlow := 9.0
	var y := [0.0, 0.0]
	var dropped := -99
	var sep0 := 0.0
	var half_y: Array = [NAN, NAN]   # where each half had its own fighter up and down last tick, a share of its height
	var half_at: Array = [Vector3.ZERO, Vector3.ZERO]   # ... where they stood, how they were, and where the half's focus was
	var half_was: Array = ["", ""]
	var half_f: Array = [0.0, 0.0]
	var half_v: Array = [0.0, 0.0]   # units up or down the tick before
	var halved := false
	var half_pic: Array = [0.0, 0.0]   # the picture's part the tick before, and for how many ticks it's been over the line with them under it
	var half_run: Array = [0, 0]
	var gap0 := 0.0
	var rushed := false
	var late := 0.0
	var stood: Array = []             # where the two were last tick
	var drawn: Array = [null, null]   # ... and where each was in the last picture, in every half that had him
	var px0 := [0.0, 0.0]   # how tall each is drawn at the release
	for t in range(1200):
		var i0 := SimIntent.new()
		var i1 := SimIntent.new()
		if rel < 0:
			var me: SimIntent = i0 if win == 0 else i1
			me.rsDir = toward if win == 0 else (SimStrikeRead.LEFT if toward == SimStrikeRead.RIGHT else SimStrikeRead.RIGHT)
			me.rsHeld = true
			me.rsStart = t == 0 or flick.has(t)
		SimCore.step(S, [i0, i1 if two else null])
		for ev in S.out.fx:
			if ev.type == "cue" and String(ev.kind) == "beam_pulse":
				flick[t + 3] = true
		r.step(S, VW, VH, S.out.fx.duplicate())
		S.out.fx.clear()
		S.out.feed.clear()
		if rel < 0:
			if S.game.clash != null:
				var f0: SplitFrame = r.current()
				for k in range(2):
					var seen0 := false
					for i in range(2):
						var c0 := 0
						for lift in [2.0, 73.0]:
							c0 += int(f0.shows(i) and DrawnPlace.shown(f0, i, DrawnPlace.at(f0, i, S.fighters[k].x, S.fighters[k].y, float(S.fighters[k].z), lift)))
						seen0 = seen0 or c0 == 2
						if c0 == 2:
							px0[k] = f0.apparent_height(i, S.fighters[k].x, S.fighters[k].y, S.fighters[k].z)
					if not seen0 and t > 60:
						# the close-up on the loser may have the winner off its side, his beam coming in from there (the EP, 26 December); nobody is off its top or bottom
						var chest: Vector2 = DrawnPlace.at(f0, 0, S.fighters[k].x, S.fighters[k].y, float(S.fighters[k].z), 38.0)
						var tall0: bool = DrawnPlace.at(f0, 0, S.fighters[k].x, S.fighters[k].y, float(S.fighters[k].z), 73.0).y >= 0.0 and DrawnPlace.at(f0, 0, S.fighters[k].x, S.fighters[k].y, float(S.fighters[k].z), 2.0).y <= VH
						if k == r._brink_win and tall0 and f0.sep <= 0.001 and absf(chest.x - VW * 0.5) > VW * 0.4:
							n.side += 1
						else:
							n.push += 1
				continue
			rel = t
		var u: int = t - rel
		var fr: SplitFrame = r.current()
		for k in range(2):
			if u > 0 and absf(S.fighters[k].y - y[k]) > (DROP_DOWN if S.fighters[k].state == "down" else DROP):
				dropped = u
			y[k] = S.fighters[k].y
			if loser < 0 and S.fighters[k].state == "launched":
				loser = k
		n.cuts += int(fr.cut and r.cut_why != "side_swap")   # (that one changes nothing on the screen: no divider is shown)
		if trace and fr.cut:
			print("    CUT at %d: %s" % [u, r.cut_why])
		if n.shot == "" and r.solo_kind in ["launch", "hold"]:
			n.shot = "%s at %d" % [r.solo_kind, u]
		if fr.sep > 0.001 and sep0 <= 0.001:
			n.opens += 1
			if n.split < 0:
				n.split = u
		n.far = Vector2(maxf(n.far.x, absf(SimWrap.sdx(A.x, D.x))), maxf(n.far.y, absf(D.y - A.y)))
		# the pictures between two ticks, as the game draws them (SplitRig.frame): a half that wasn't drawn last tick goes on from where it stood unseen
		if not stood.is_empty() and u > 0:
			for al in [0.02, 0.5, 1.0]:
				var g: SplitFrame = r.frame(al)
				for k in range(2):
					if r.net_seat >= 0 and k != r.net_seat and (g.sep > 0.001 or g.e > 0.001):
						drawn[k] = null
						continue
					var f = S.fighters[k]
					var at := Vector3(SimWrap.wrap(stood[k].x + SimWrap.sdx(stood[k].x, f.x) * al), lerpf(stood[k].y, f.y, al), lerpf(stood[k].z, float(f.z), al))
					var here: Array = []
					if not _whole(g, at, f.state in ["launched", "down"], here) and u - dropped >= DROP_FOR and not n.part.has(u):
						n.part.append(u)
					if al == 1.0:
						var past: Array = _past(g, at, f.state in ["launched", "down"])
						if float(past[0]) > float(n.out[0]) and u - dropped >= DROP_FOR:
							n.out = [past[0], past[1], u, k + 1]
					var least := 9.0
					for p0 in (drawn[k] if drawn[k] != null else []):
						for p1 in here:
							least = minf(least, (p1 - p0).length() / VW)
					if least < 9.0 and least > n.hop and u - dropped >= DROP_FOR and not (r.net_seat >= 0 and u > 30 and loser != k):   # (a network seat whose own fighter rushes back in: RUSH_JOLT's)
						n.hop = least
						n.hop_at = u
					drawn[k] = here if not here.is_empty() else null
		stood = [Vector3(A.x, A.y, float(A.z)), Vector3(D.x, D.y, float(D.z))]
		# who is whole in what the player sees: feet, chest and head, and both ends of the body across, where they are drawn
		var seat: int = r.net_seat
		var lost := false
		var door := false
		for k in range(2):
			if seat >= 0 and k != seat and (fr.sep > 0.001 or fr.e > 0.001):
				continue   # (a network match: once they part, each PC shows its own player alone, by rule)
			var f = S.fighters[k]
			var most := 0
			var lies: float = LIES if f.state in ["launched", "down"] else STANDS   # (a thrown body flies head first, a lying one is as long: his ends are across from his middle)
			var pts := [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-lies, CamParams.CHEST], [lies, CamParams.CHEST]]
			var some := [false, false, false, false, false]
			for i in range(2):
				if not fr.shows(i):
					continue
				var c := 0
				for h in range(5):
					var at: Vector2 = DrawnPlace.at(fr, i, f.x + pts[h][0], f.y, float(f.z), pts[h][1])
					var seen: bool = DrawnPlace.shown(fr, i, at)
					if r._slam_slot >= 0 and fr.sep > 0.001 and fr.sep < 0.999 and not seen and absf((at - fr.c).dot(fr.n)) <= DOOR and Rect2(0.0, 0.0, VW, VH).has_point(at):
						seen = true
						door = true
					c += int(seen)
					some[h] = some[h] or seen
				if c == 5:
					var tall: float = fr.apparent_height(i, f.x, f.y, f.z)
					if u == 0:
						px0[k] = tall if px0[k] <= 0.0 else minf(px0[k], tall)   # (the last tick of the push, or this one: the zoom is still moving)
					n.small = minf(n.small, tall)
					n.under = maxf(n.under, minf(px0[k], BIG) - tall)
				most = maxi(most, c)
			if r._slam_slot >= 0 and some == [true, true, true, true, true]:
				most = 5   # (the door between the two pictures is shutting over him: part of him in each, for a tick)
			lost = lost or most < 5
		var free: bool = u - dropped < DROP_FOR
		var gap: float = absf(SimWrap.sdx(A.x, D.x))
		rushed = rushed or (u > 30 and gap0 - gap > RUSH and A.state != "launched" and D.state != "launched")
		gap0 = gap
		n.door += int(door and not lost)
		if lost:
			if free:
				n.excused += 1
			else:
				n.off.append(u)
		if trace and focus >= 0 and u >= focus and u < focus + 40:   # what each half's focus did, and by which of the rig's ways: the counts are since the match began
			for i in range(2):
				var g0 = S.fighters[i]
				print("  FOLLOW +%d p%d %s%s y %.0f, focus y %.0f (moved %+.0f), %.0f units short of them = %.3f widths, drawn y %.0f; hold %d, wait %d, pin %s, stage %s, whip %d, onset %d; whips %d, bound %d, safety %d, rush cuts %d, hold cuts %d, limited %d; door %d, stiff %.2f, sep %.2f, e %.2f, pane_k %.2f, zoom %.3f, lead %.0f" % [
					u, i + 1, g0.state, " in a rush" if g0.rush != null else "", g0.y, r._fy[i], float(r._fy[i]) - half_f[i], g0.y + CamParams.CHEST - r._fy[i], Vector2(SimWrap.sdx(r._fx[i], g0.x), g0.y + CamParams.CHEST - r._fy[i]).length() * r._zo[i] / VW, fr.cam_y[i],
					int(r._lh[i]), int(r._rush_wait[i]), str(r._rush_pin[i]), str(r._stg_on[i]), int(r._wp_t[i]), int(r._onset[i]), r.whips, r.lag_whips, r.lag_cuts, r.rush_cuts, r.launch_hold_cuts, r.scroll_caps, r._slam_slot, r._stiff_w, r.sep, r.e, r._pane_k(i), r._zo[i], r._vly[i]])
		# how far a half's own fighter goes up or down in it in this tick
		for i in range(2):
			var g_ = S.fighters[i]
			var tall_: float = NAN
			var how_: String = "%s%s" % [g_.state, " in a rush" if g_.rush != null else ""]
			var up_: float = float(g_.y) - float(half_at[i].y)
			var pic_: float = 0.0   # the picture's part
			if fr.sep > 0.001 and fr.shows(i):
				halved = true
				tall_ = DrawnPlace.at(fr, i, g_.x, g_.y, float(g_.z), CamParams.CHEST).y / VH
				if not is_nan(half_y[i]) and not fr.cut:
					pic_ = DrawnPlace.at(fr, i, half_at[i].x, half_at[i].y, half_at[i].z, CamParams.CHEST).y / VH - half_y[i]   # where the place they stood on goes in this tick's picture
				half_run[i] = half_run[i] + 1 if absf(pic_) > HALF_STEP and absf(tall_ - half_y[i] - pic_) <= HALF_STEP else 0
				if not is_nan(half_y[i]) and not fr.cut and not free and absf(tall_ - half_y[i]) > HALF_STEP:
					var all_: float = tall_ - half_y[i]
					var own_: float = all_ - pic_
					var whose_: String = "THE PICTURE" if absf(pic_) > HALF_STEP and absf(all_) > absf(own_) else ("THE FIGHTER" if absf(own_) > HALF_STEP else "TOGETHER")
					if whose_ == "THE PICTURE" and absf(pic_ - half_pic[i]) <= HALF_STEP and half_run[i] <= HALF_FOR:
						whose_ = "EASED"
					steps.append([absf(all_), tag, i + 1, u, fr.sep, whose_, pic_, own_, "%+.3f the tick before, over the line for %d; %s, then %s; %+.0f across and %+.0f up this tick, %+.0f up the one before; the half's focus %+.0f up; hold %d, whip %d, onset %d" % [half_pic[i], half_run[i], half_was[i], how_, SimWrap.sdx(half_at[i].x, g_.x), up_, half_v[i], float(r._fy[i]) - half_f[i], int(r._lh[i]), int(r._wp_t[i]), int(r._onset[i])]])
			if is_nan(tall_):
				half_run[i] = 0
			half_pic[i] = pic_
			half_y[i] = tall_
			half_at[i] = Vector3(g_.x, g_.y, float(g_.z))
			half_was[i] = how_
			half_v[i] = up_
			half_f[i] = float(r._fy[i])
		# the picture's pace, a pane at a time; at the join the one view may be either half's (the door that shuts hands it over)
		var now: Array = []
		for i in range(2):
			now.append(Vector3(fr.cam_x[i], fr.cam_y[i], fr.cam_z[i]) if fr.shows(i) else null)
		var came := [0, 1]   # which half's camera each goes on from
		if not was.is_empty() and not fr.cut and u > 1:
			for i in range(2):
				if now[i] == null:
					continue
				var least := 9.0
				for j in ([i] if fr.sep > 0.001 else [0, 1]):
					if was[j] != null and was[j][1] != null:
						var st := Vector2(SimWrap.sdx(was[j][0].x, now[i].x), now[i].y - was[j][0].y) * float(now[i].z) / VW
						if (st - was[j][1]).length() < least:
							least = (st - was[j][1]).length()
							came[i] = j
				if rushed and least < 9.0:
					late = maxf(late, least)
				elif least < 9.0 and least > n.jolt and not free:
					n.jolt = least
					n.at = u
		var next: Array = []
		for i in range(2):
			if now[i] == null:
				next.append(null)
				continue
			var from = null
			if not was.is_empty():
				from = was[came[i]][0] if was[came[i]] != null else null
			next.append([now[i], Vector2(SimWrap.sdx(from.x, now[i].x), now[i].y - from.y) * float(now[i].z) / VW if from != null and not fr.cut else null])
		was = next
		if n.split < 0 and u < 60:
			zlow = minf(zlow, fr.cam_z[0])
			n.zin = maxf(n.zin, fr.cam_z[0] / zlow - 1.0)
		n.wide = n.wide or fr.sep > 0.5
		if n.wide and fr.sep > 0.001 and fr.sep <= 0.04 and fr.shows(0) and fr.shows(1):   # (nearly shut again: what's either side of the divider should be one picture)
			var apart: float = Vector2(SimWrap.sdx(fr.cam_x[0], fr.cam_x[1]), fr.cam_y[1] - fr.cam_y[0]).length() * fr.cam_z[0] / VW
			if apart > float(n.meet):
				n.meet = apart
				n.meet_u = u
		sep0 = fr.sep
		if trace and (u < 26 or focus >= 0 and u >= focus and u < focus + 40):
			var ln := "  @%d %s/%s gap %.0f dy %.0f sep %.2f e %.2f want %s move %s far %s slot %d by %.3f,%.3f why %s" % [u, A.state, D.state, SimWrap.sdx(A.x, D.x), D.y - A.y, fr.sep, fr.e, r.split_wanted, r._tw_t >= 0.0, r._tw_far, r._tw_slot, r._tw_by[0], r._tw_by[1], str(r._mode_reasons.slice(-1))]
			for i in range(2):
				if fr.shows(i):
					var pa: Vector2 = DrawnPlace.at(fr, i, S.fighters[0].x, S.fighters[0].y, float(S.fighters[0].z), 38.0)
					var pd: Vector2 = DrawnPlace.at(fr, i, S.fighters[1].x, S.fighters[1].y, float(S.fighters[1].z), 38.0)
					ln += " | %d z %.3f p1 %.2f,%.2f p2 %.2f,%.2f" % [i, fr.cam_z[i], pa.x / VW, pa.y / VH, pd.x / VW, pd.y / VH]
			print(ln)
		if trace and (u < 45 and u % 3 == 0 or u % 10 == 0 or lost or focus >= 0 and u >= focus and u < focus + 100 and u % 3 == 0):
			print("  cam %s | %s | c %.2f slam %d e_slot %d drop %d" % [str(Vector3(SimWrap.sdx(A.x, fr.cam_x[0]), fr.cam_y[0], fr.cam_z[0])), str(Vector3(SimWrap.sdx(A.x, fr.cam_x[1]), fr.cam_y[1], fr.cam_z[1])), fr.c.x / VW, r._slam_slot, r.e_slot, u - dropped])
			print("  +%d %s/%s gap %.0f dy %.0f lost %s sep %.2f e %.2f solo '%s' move %s z %.3f %.3f active %s want %s tw %.2f slot %d far %s mz %.3f" % [u, A.state, D.state, absf(SimWrap.sdx(A.x, D.x)), D.y - A.y, lost, fr.sep, fr.e, r.solo_kind, r._tw_t >= 0.0, fr.cam_z[0], fr.cam_z[1], str(fr.active), r.split_wanted, r._tw_t, r._tw_slot, r._tw_far, r._mz])
		var calm: bool = not (A.state in ["launched", "down"]) and not (D.state in ["launched", "down"])
		if u > 60 and calm and fr.sep <= 0.001 and fr.e <= 0.001 and absf(SimWrap.sdx(A.x, D.x)) < 1500.0:
			n.back = u if n.back < 0 else n.back
		if n.back >= 0 and n.opens > 1 and u - dropped <= 60:
			n.opens -= 1   # the simulation dropped one of them far below the other as they met
			n.excused += 1
			break
		if n.back >= 0 and u - n.back >= 60:   # (a second more: whatever held them lets go in it)
			break
		var wide: float = maxf(absf(SimWrap.sdx(A.x, D.x)) / VW / 0.92, absf(D.y - A.y) / VH / 0.72) * BIG / 73.0
		if n.back >= 0 and fr.sep > 0.001 and _hurt(A, D) and wide > 1.0:
			n.opens -= 1   # the next blow, landed since they met, throws them further apart than one view holds at BIG: a new throw's split, not this one's
			n.next = u
			break
		if u > 760:
			break
	halves_seen += int(halved)
	SimCore.dispose(S)
	var how: String = "%s, Reduce flashing %s: %s" % [tag, "on" if red else "off", "nobody thrown" if loser < 0 else "player %d thrown, %.0f across and %.0f up and down at the most" % [loser + 1, n.far.x, n.far.y]]
	played[tag] = true
	var listed: bool = known and KNOWN_WHOLE.has(tag)
	if listed:
		var kept: Array = KNOWN_WHOLE[tag]
		_known_row("%s, somebody not whole" % tag, "on ticks %s, between two at %s, %.0f px past the edge" % [n.off, n.part, n.out[0]], "%s, %s, %.0f px" % [kept[0], kept[1], float(kept[2]) * VH], n.off.is_empty() and n.part.is_empty(),
			n.off.all(func(u): return kept[0].has(u)) and n.part.all(func(u): return kept[1].has(u)) and float(n.out[0]) / VH <= float(kept[2]) + WORSE)
	ok(loser == 1 - win and (listed or n.off.is_empty() and n.part.is_empty()) and n.push == 0, "%s; somebody not whole on %d ticks%s%s" % [how, n.off.size(), ("" if n.off.is_empty() else " (%s)" % str(n.off).left(60)) + ("" if n.part.is_empty() else ", between two ticks at %s" % str(n.part).left(60)), "" if n.excused == 0 else "; %d more as the simulation dropped a body" % n.excused] + ("" if n.next < 0 else "; the next blow parts them at %d" % n.next) + ("" if n.side == 0 else "; the winner past the side in the close-up on %d" % n.side) + ("" if n.push == 0 else "; NOT WHOLE during the push on %d (from its second second on)" % n.push) + ("" if n.door == 0 else "; in the closing doorway on %d" % n.door))
	if float(n.out[0]) > 0.0:
		print("  OUT %s: at most %.0f px of player %d past %s, at tick %d (at 1280x720)" % [tag, n.out[0], n.out[3], n.out[1], n.out[2]])
	print("  MEET %.4f of the width between the halves' pictures while nearly shut (tick %d)" % [n.meet, n.meet_u])
	if float(n.meet) > meet_most:
		meet_most = n.meet
		meet_at = "%s, player %d" % [form, win]
	ok(n.opens <= 1 and n.shot == "" and n.cuts == 0 and n.jolt <= JOLT and n.hop <= BETWEEN and late <= RUSH_JOLT and n.zin <= 0.02 and n.under <= 1.0, "... no shot of the thrown one (%s), %d cuts, pace changes by %.3f at the most (tick %d; %.3f as somebody rushes back in), a fighter moves by %.3f in half a tick (at %d), closer by %.0f%% before the split; split at %d, %d opening(s), %.0f px at the release and %.0f at the smallest (at most %.1f under his own size at the release), together at %d" % ["none" if n.shot == "" else n.shot, n.cuts, n.jolt, n.at, late, n.hop, n.hop_at, n.zin * 100.0, n.split, n.opens, minf(px0[0], px0[1]), n.small, n.under, n.back])
	return loser


## Whether a body at `at` is whole in picture g, in one half or across the line between them; `here` gets the place of his middle in each half that shows it.
func _whole(g: SplitFrame, at: Vector3, flat: bool, here: Array) -> bool:
	var half: float = LIES if flat else STANDS
	var any := [false, false, false, false, false]
	var one := false
	for i in range(2):
		if not g.shows(i):
			continue
		var all := true
		for h in range(5):
			var p: Array = [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]][h]
			var q: Vector2 = DrawnPlace.at(g, i, at.x + p[0], at.y, at.z, p[1])
			var seen: bool = DrawnPlace.shown(g, i, q)
			if h == 1 and seen:
				here.append(q)
			if g.sep > 0.0 and g.sep < 0.999 and absf((q - g.c).dot(g.n)) <= DOOR and Rect2(0.0, 0.0, VW, VH).has_point(q):
				seen = true
			all = all and seen
			any[h] = any[h] or seen
		one = one or all
	return one or (g.sep < 0.999 and not any.has(false))


## How far a body at `at` is past the edge of the picture g, or past the line between the halves, in the half that has most of them: [px, which].
func _past(g: SplitFrame, at: Vector3, flat: bool) -> Array:
	var half: float = LIES if flat else STANDS
	var here: Array = []
	if _whole(g, at, flat, here):
		return [0.0, ""]
	var best: Array = [1.0e9, "everything"]
	for i in range(2):
		if not g.shows(i):
			continue
		var most: Array = [0.0, ""]
		for p in [[0.0, 2.0], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]]:
			var q: Vector2 = DrawnPlace.at(g, i, at.x + p[0], at.y, at.z, p[1])
			var x: float = maxf(-q.x, q.x - VW)
			var y: float = maxf(-q.y, q.y - VH)
			var l: float = (q - g.c).dot(g.n) * (1.0 if i == 0 else -1.0) if g.shows(1 - i) else 0.0
			for w in [[x, "the side"], [y, "the top or bottom"], [l, "the line between the halves"]]:
				if float(w[0]) > float(most[0]):
					most = w
		if float(most[0]) < float(best[0]):
			best = most
	return best


func _hurt(A, D) -> bool:
	return A.state in ["launched", "down"] or D.state in ["launched", "down"]
