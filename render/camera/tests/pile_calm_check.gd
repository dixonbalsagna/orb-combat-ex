extends SceneTree
## pile-on-calm (docs/camera/pile-on-camera.md fix 1): the one view of a one-player Pile-On with the switch on (SplitRig.pile_calm,
## data/camera/swing.json pieces.pileOnCalm), read against the stand-in's pass lines (docs/ep/proposals/pile-on-feel.md section 1, as
## the plan's review took them). Simulation's gate setup and the gates' own pad on seat 0 (as horde_view_read.gd drives it), seat 1 away,
## Reduce flashing on; seeds 1000 to 1002, 2400 ticks each; then a calmer stand-and-fight player; then the kept target on. Rows:
##   inert     a 1v1 is the same picture with the switch on as off, every tick; so is a Pile-On with two players once calm-two is off
##   two       calm-two (docs/camera/pile-on-two-players-plan.md, step 1): two players, the calm shared view beside the ordinary camera on the same
##             matches. Together (the gates' pads): neither player ever off the picture, the drift turning at most a quarter as often, half the
##             travel or less, the split opening no more often, nothing violent when both did nothing, no blow from an enemy never in a picture
##             (counted over both two-player scenes, at least TWO_BLOWS: since the calmer pack of 2026-12-15 the pads together draw about 5 blows a match on main's data, 1 or 2 at refill 30).
##             And where the fight stands while one view holds them (Rendering's lines, docs/rendering/runs/fac7f3815/calm-two): their middle in an outer
##             third at most TWO_EDGE of the time and never nearer the edge than TWO_NEAR, an enemy in the fight under the interface no more than with
##             the ordinary camera and 1 in 100, or TWO_FOE if that is more,
##             and the fighters never under TWO_SMALL of the height for longer than TWO_EASE ticks while they're within 6 body heights.
##             The size (the sim held): the two part and come back, from 10 to 26 body heights; 2 s later the fighters are the size they were (within 8 in 100); and never under TWO_SMALL with one up to 6 over the other.
##             Split up on purpose (10 to 40 body heights apart and back, _roam; calm-panes, step 4): neither player ever off the picture either,
##             half the turns or less, nothing violent when both did nothing, at most SPLIT_HARD of the hard starts while the split is open, and the split opening at most a quarter more often (over wider reads it's level: where it opens more here, the ordinary
##             camera lost a player instead). The line: the split opening on two who stand on one side of it, no start over OPEN_JUMP. A cut: in the middle of an opening and of a closing,
##             no picture goes faster than CUT_AFTER straight after. High up (50, 100 and 150 body heights): neither player ever drawn off his picture,
##             on the planet's curve (docs/camera/curve.md), as every "off the picture" here is read. Bolting apart just after they flew past each other,
##             and as one's climb has the low angle: the same, and no start over OPEN_JUMP. Standing apart: the sim held, the two put 10 to 30 body heights apart
##             (coming from split and from together), the split settles: at most one change, and none after 3 s
##   off       never off the picture, and in the middle 70% by 75% at least 98% of the time (each gate seed: 97%, the EP's line of 2026-12-17, _rows)
##   focus     changes of the focus you didn't cause that move the picture (the new focus outside his keep box, the old one still in the fight)
##             at most 6 a minute, never two inside 2 s (a hand-off after a knock-out, or to a target you took, is earned: counted apart)
##   drift     the picture's sideways drift (smoothed a quarter second) turns at most 4 times in any 10 s, not counting a turn within half a
##             second of the fighter turning round
##   zoom      the fighter's drawn size changes at most a fifth in any second, and the zoom turns at most twice in any 10 s. A second in which
##             the zoom gave way (a tick faster than its own top speed, POC_ZOOM_VMAX: only the keep does that, up to POC_GIVE times as fast while
##             a kept body is at the picture's edge) is counted apart and shown, not held to the fifth (2026-12-15: far-flat-out brings pack
##             bodies back to the edge fast; in Orb's state one such second widened the picture 21%)
##   cuts      none
##   wind-up   the calm picture never moves for a wind-up (gate 1000 to 1002 and 1011, which has some begun outside it
##             on main's data; until 2026-12-12 it did move for one of those)
##   blows     why it needn't: over the same runs no enemy blow at the player came from an enemy that was never in the picture first
##   still     after 5 s with the fighter in his still box and the focus in his keep box, the picture doesn't pan
##             (whole-body: his box in force can move, as the ground under him comes into view. So past 5 s in the resting box the picture may follow it by
##             FOLLOW_MAX of the height at most, one way only, and eased)
##   hard      how the calm picture starts and stops, over the same four runs, split by who caused it: the player (he lunged, struck or flew in
##             the last quarter second) or not (he did nothing). A hard start is a change of the picture's speed in a tick past the camera's own
##             top limit (POC_ACC x POC_GIVE), counted once until 10 ticks pass without one; a violent one is HARD_BIG or more; a snap holds
##             the player inside the picture's edge. A ratchet (HARD_MAX): no more than on 2026-12-12 with a little to spare, as a change to
##             the fight moves the matches. Lower it when the camera gets better; never raise it to pass
##   refocus   focus-ease: with the match held still and the player's target switched to another enemy, the picture's speed never changes by more
##             in a tick than the follower's own limit (POC_ACC x POC_GIVE), starting and stopping, and it comes to rest (at least 5 switches read)
##   angle     pitch-ease: with the match held still, an angled shot comes in and goes again (8 degrees in 27 ticks, and back); the picture's speed up and
##             down never changes by more in a tick than the follower's own limit, and the shot does move the picture (or the row shows nothing)
##   comfort   the picture is still (no pan, no zoom) more of the time than with the switch off (gate and stand, seed 1000)
##   calmer    the sideways drift turns two thirds as often or less than with the switch off (gate, seed 1000)
##   target    with the kept target on, the target is in the picture at least 95% of the time it is within 30 body heights
##   idle      carry-frame (docs/sim/fall-flight-api.md): with Simulation's flight slots made and nothing carried, the picture is the same as
##             with none, every tick (gate 1000 and 1004, 1200 ticks). The row says which run has the slots itself, so it reads the same whatever the
##             data's switch says (horde.json flight.enabled, on in Orb's build), and it fails if either run isn't what it says
##   carry     carry-frame: a felled body carried to a flight slot (SimHorde.carry, driven by hand after the step with Encounter's own carry
##             held by DirHorde.noCarryForTests, as fall_flight_check does) gives the
##             picture the same body flying on in its place gives, every tick from the start to 300 ticks past the carry, while the two
##             matches are the same with the slots swapped back (both hold their refills, as fall_flight_check's row 3), and the matches
##             stay the same through the landing (after it they may part: a body stepped before the flier reads its crater a tick apart,
##             fall_flight_check's note); the switch on and off, and two players. A carried focus is let go as a knock-out is, the same tick in both
##   sweep     calm-sweep (CamParams.POC_SWEEP_*, switched on for these rows whatever the data says): one player, seed 1 on planet 7, fights, dashes straight up to
##             about 75 body heights, hovers, dashes down into the town and fights on (the pack is still up in the air, so the fight is a run of lunges up and down).
##             From the landing on, the picture goes up or down faster than SWEEP_FAST heights a second on at most SWEEP_SHARE of the ticks it does with the switch off;
##             he is never drawn under POC_SWEEP_R of the height, and never off the picture. With the switch off the governor never acts.
##   tilt      the height tilt (CamParams.HT_*, switched on for these rows whatever the data says; docs/camera/pending/height-tilt): one player held still
##             at 0 to 50 body heights on the small and the standard planet. Level at 0 and 2 body heights; the horizon (where a sight line grazes the
##             drawn globe) held at HT_HORIZON, within 0.03, wherever the tilt is under its cap; ground still in the picture at 25 body heights on the small
##             planet and 45 on the standard (the plan: about 29 and 53); the player's chest inside his still box (0.05 of room). A climb to 50 at 20 body
##             heights a second and a dive back at 66: the tilt never faster than HT_RATE down and HT_RATE_BACK up, nor gathering faster than HT_ACC, no cut,
##             the player always drawn, level again within 1.5 s of the landing. Switch off, or the cap at 0: level at every height, the same picture to the digit.
##             The cap dial's steps (15, 22.5, 30; Orb's 22.5 the default): ground in the picture against height, held at 5 to 120 body heights on both planets, at least TILT_CAP_GROUND.
## --flight: every row again with the flight slots on and Encounter's real carry in the fights (GB-019: each felled place carried to its
##   seat's flight slot at the fall, the place refilling after respawn.ticks); a row says how many were carried (horde_carry cues).
## --sweep: the sweep rows alone.
## --tilt: the tilt rows alone.
## --angle: the angle row alone; --angle-old: with the old way put back (it must fail).
## --refocus: the refocus row alone; --refocus-old: with the old way put back (it must fail).
## --two: the two rows alone; --two-old: the ordinary camera in the calm one's place (both must fail); --two-halves: the ordinary halves under the
##   calm shared view (split up must fail).
## --wind: the wind-up, blows and hard rows alone; --wind-move: with the old move put back (the wind-up row must fail where one is begun outside the picture).
## --idle: the idle row alone. --carry: the carry rows alone. --negative-control: the carry row with the rig's handover undone at each carry must find pictures that differ.
## The last line is "pile_calm_check: N checks passed" or the count failed.

const VW: float = 1280.0
const VH: float = 720.0
const PLAYS: Dictionary = {"horde": true, "v2": [true, true], "assists": [[], []]}   # the gates' (the host's own setup)
const LEVELS: Array = ["easy", "medium", "hard"]
const TICKS: int = 2400
const HARD_BIG: float = 0.5   # the hard row: a violent start, widths a second gained or lost in one tick
# ... the most a minute, [hard starts he caused, violent ones, snaps, hard starts when he did nothing, turns of the drift when he did nothing];
# by the data's kept target: off (main's data), on (Orb's build)
# (2026-12-12: 57.0, 19.9, 0.4, 2.63, 0 and 57.4, 23.3, 2.3, 1.13, 0; a quarter, or two in the 2.7 minutes, to spare)
const HARD_MAX: Dictionary = {false: [71.5, 25.0, 1.2, 3.4, 0.8], true: [72.0, 29.5, 3.1, 1.9, 0.8]}
const TWO_EDGE: float = 0.05   # two: ... the most of the time their middle may be in an outer third (0.08 from the calmer pack of 2026-12-15 until lead-room,
#   GB-031: on main's data the pair dashing together ran ahead, 6.9% on this row's seeds and 5.0% over 1000 to 1015; with lead-room 1.6% and 1.4%, the
#   ordinary camera 1.4% and 1.5%; in Orb's state 0.8% to 0.1% and 0.2%)
const TWO_NEAR: float = 60.0   # ... the nearest their middle may come to the picture's edge across, px of 1280 (70 on main's data with refill 12, 249 in Orb's state)
const TWO_FOE: float = 0.02   # ... the share an enemy in the fight may be under the interface even where the ordinary camera has fewer (with lead-room: this
#   row's seeds 1.4% on main's data and 1.5% in Orb's state, against 0.4% and 0.5%; over 1000 to 1015 1.0% and 0.9%. Before it 2.1% and 1.6%, at 0.025)
const TWO_BLOWS: int = 15      # ... the fewest pack blows the never-seen line is read over, both scenes (the calmer pack of 2026-12-15, refill 12: 46 on main's data, 16 of them together, and 78 in Orb's state; at refill 30, 17 with 2 together; until then 20 together alone)
const TWO_SMALL: float = 0.07  # ... the least the fighters' height may be while they're together, of the picture's ...
const TWO_EASE: int = 60       # ... ... but for the ease back in, ticks (main: 57 in Rendering's read)
const UI_MAP := Vector3(123.0, 199.0, 70.0)   # ... the interface's left column at 1280 by 720, as Rendering read it off the screen: the planet map (its middle, its radius) ...
const UI_BOXES: Array = [Rect2(50, 32, 256, 68), Rect2(50, 388, 188, 182)]   # ... the plate, the buttons and the help card
const CUT_AFTER: float = 4.0    # two, a cut: ... the fastest a picture may go in the 10 ticks after it, widths a second (2.8 on 2026-12-13; 17.9 with the cut read as pace)
const LINE_PACE: float = 45.0    # two, the line: ... how fast the two fly, units a tick
const OPEN_JUMP: float = 2.5    # two, the line: ... the most the picture may gain or lose in a tick as the split opens there, widths a second (1.5 and 0.8 on 2026-12-13, main 2.3; with the edge at full strength at once, 14 and 6)
const FLY_SWEEP: float = 1.4     # two, a long fast flight: ... the most the scenery may cross a half in a second, widths
const FLY_LEAST: float = 0.045   # ... ... the least a fighter may be drawn for it, of the height ...
const FLY_BACK: float = 0.94     # ... ... and at least this much of what a camera that never saw the flight has there, 10 s after
const HIGH: Array = [50.0, 100.0, 150.0]   # two, high up: ... the heights, body heights over the ground
const SPLIT_HARD: float = 0.85   # two, split up: ... the most hard starts while the split is open, of the ordinary halves' on the same matches
const SEEN_TICKS: int = 12   # --roof: a roof contact is seen if its point is in the picture on its tick or within this many after (Game Design 8c)

var fails: int = 0
var checks: int = 0
var flight: bool = false   # --flight: the flight slots on, Encounter's real carry (counted from horde_carry cues)
var neg: bool = false      # --negative-control
var angle_old: bool = false   # --angle-old: the jump to an angled shot's height taken as pace again
const FOLLOW_MAX := 0.01    # whole-body: his box in force can move (the ground under him comes into view): how far the picture may go with it while he stands, of the height ...
const FOLLOW_BACK := 0.001  # ... and how much of that back the other way
var focus_old: bool = false   # --refocus-old: a focus change's jump taken as pace again
var two_old: bool = false     # --two-old: no calm shared view for two
var lead_old: bool = false    # --lead-old: the pair's pace limit holds wherever their middle is (lead-room off)
var one_old: bool = false     # --one-old: the flat sum for one player (curve-one off)
var two_halves: bool = false  # --two-halves: no calm halves
var normal_mode: bool = false   # the rig with Reduce flashing off (the layout-calm-normal rows)
var lcn: int = -1               # layout-calm-normal for the rows: -1 the data's, 0 off, 1 on (and reducedLayoutCalm on for them)
var wind_back: bool = false   # --wind-move: the old move for a wind-up, put back
var carried: int = 0       # Encounter's carries over a --flight run


func ok(c: bool, what: String) -> void:
	checks += 1
	if c:
		print("ok    " + what)
	else:
		fails += 1
		print("FAIL  " + what)


## The pad's memory between ticks, a seat each (the gates' pad).
class Pad:
	var seat: int = 0
	var seed: int = 1
	var plans: Dictionary = {}
	var seen: Dictionary = {}
	var lastPress: int = -1000


static func _r(seed: int, key: String, n: int) -> float:
	return SimRng.keyed(seed, key, n)


static func _near(S: SimState, s: int):
	var a = S.fighters[s]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase < 1 or f.hd.phase > 5:
			continue
		var d: float = DirBands.dist(a, f)
		if d < bd:
			bd = d
			best = f
	return best


static func _odd(i: SimIntent, u: int) -> void:
	match u:
		0: i.heavy = true
		1: i.sig = true
		2: i.context = true
		3:
			i.mode = 1
			i.light = true
		4:
			i.mode = 1
			i.heavy = true
		5:
			i.rsStart = true
			i.rsHeld = true
			i.rsDir = 1
		6:
			i.rsStart = true
			i.rsHeld = true
			i.rsMask = 2
			i.rsDir = 1
		7:
			i.lightHeld = true
			i.upgrade = 1
		8: i.charge = true


## The gates' pad (sim/core/tools/horde_gates.gd `_intent`), unchanged.
static func _intent(S: SimState, p: Pad, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[p.seat]
	if a.out or a.hd.phase == 7 or a.ai != null:
		return i
	if t % 37 == 0:
		_odd(i, int(_r(p.seed, "gate.odd", t) * 9.0) % 9)
		return i
	var M = _near(S, p.seat)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var d: float = DirBands.dist(a, M)
		var dx: float = SimWrap.sdx(a.x, M.x)
		if d > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var target = null
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if f.out or f.hd.phase != 3 or S.horde.mark[k] != p.seat:
			continue
		var key: int = k * 1000003 + f.hd.at
		if not p.seen.has(key):
			p.seen[key] = t
			var how: int = 0
			if _r(p.seed, "pad.defend", key) < 0.5:
				var u: float = _r(p.seed, "pad.how", key)
				how = 1 if u < 0.6 else (2 if u < 0.8 else 3)
			p.plans[key] = [how, f.hd.at]
		if t - int(p.seen[key]) >= 12 and target == null:
			target = f
	for key in p.plans.keys():
		var pl: Array = p.plans[key]
		var due: int = int(pl[1]) - S.tick
		if due < -3:
			p.plans.erase(key)
			continue
		match int(pl[0]):
			1:
				if due <= 10:
					i.guard = true
					i.guardPress = due == 10
			2:
				if due == 4:
					i.guard = true
					i.guardPress = true
			3:
				if due == 6:
					i.dodge = true
	if i.guard or i.dodge:
		return i
	if t - p.lastPress >= 15 and M != null and (DirBands.dist(a, M) <= reach or target != null):
		p.lastPress = t
		if _r(p.seed, "pad.wide", t) < 0.1:
			return i
		if target != null:
			i.mx = 1.0 if SimWrap.sdx(a.x, target.x) > 0.0 else -1.0
		i.light = true
	return i



## A calmer player than the gate pad: stands where he is, a light blow at the nearest body in the fight every 20 ticks when one is in reach,
## a guard on a wind-up at him in its last 10 ticks.
static func _stand(S: SimState, s: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[s]
	if a.out or a.hd == null or a.hd.phase == 7:
		return i
	var M = _near(S, s)
	for k in range(SimHorde.seats, SimHorde.placeEnd()):
		var f = S.fighters[k]
		if not f.out and f.hd != null and f.hd.phase == 3 and int(S.horde.mark[k]) == s and int(f.hd.at) - S.tick <= 10:
			i.guard = true
			return i
	if M != null and t % 20 == 0 and DirBands.dist(a, M) <= DirHorde.lungeReach(S):
		i.mx = 1.0 if SimWrap.sdx(a.x, M.x) > 0.0 else -1.0
		i.light = true
	return i


func _rig(S: SimState, calm: bool) -> SplitRig:
	var rig := SplitRig.new()
	rig.swing_view = CamPlaces.piece("swingView")
	rig.peak_launch = CamPlaces.piece("peakLaunch")
	rig.launch_director = CamPlaces.piece("launchDirector")
	rig.close_brawl = CamPlaces.piece("closeBrawl")
	rig.readable = CamPlaces.piece("readable")
	rig.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	rig.follow_through = CamPlaces.piece("followThrough")
	rig.flight_reveal = CamPlaces.piece("flightReveal")
	rig.flat_mode = CamPlaces.flat_mode()
	rig.flash_reduced = not normal_mode
	if lcn >= 0:
		rig.reduced_layout_calm = true
		rig.layout_calm_normal = lcn == 1
	rig.pile_calm = calm
	rig.pile_wider = 0.0   # (off: this check compares today's rules at the camera's own size. The share has its own rows, where the horizon stands, in pile_wider_check.)
	rig.wind_move = rig.wind_move or wind_back
	rig.calm_two = rig.calm_two and not two_old
	rig.calm_panes = rig.calm_panes and not two_halves
	rig.focus_ease = rig.focus_ease and not focus_old
	rig.pitch_ease = rig.pitch_ease and not angle_old
	rig.two_lead = rig.two_lead and not lead_old
	rig.reset(S, VW, VH)
	return rig


static func _max10(ts: Array) -> int:
	var best := 0
	var b := 0
	for a in range(ts.size()):
		b = maxi(b, a)
		while b < ts.size() and int(ts[b]) - int(ts[a]) < 600:
			b += 1
		best = maxi(best, b - a)
	return best


## One run: "gate", "stand" or "two" players, the kept target on or off (the rows pass the data's, so on Orb's build state they read Orb's camera), the switch on or off. Returns the readings, and every drawn
## camera value of every tick (for the inert rows). slots: whether the flight slots are made, true or false, said by a row that needs one; null
## follows --flight, else the data's switch.
## Pile-On's new pieces (Encounter's NP rows: the tougher waves, the juggle, the knock, the charge, the beams, energy on a fall) are off for every
## row here, whatever the data says (Orb's state turns them on): the rows are sized on the fight before them (a carried body falls, it doesn't
## break into a juggle; the gate's pack is the plain one), as juggle_check and horde_check set them for theirs. The camera with them on is read
## by its own reads (render/camera/tests/juggle_look_read.gd, partner_inset_read.gd).
func _np_off() -> void:
	DirHorde.setToughForce(0)
	DirHorde.setKnockForce(0)
	DirHorde.setChargeForce(0)
	DirHorde.setBeamsForce(0)
	var hd: Dictionary = SimHorde.data()
	if hd.has("energyOnFall"):
		hd["energyOnFall"]["enabled"] = false
	SimJuggle.data()["enabled"] = false
	SimHorde.jugOn_ = false


func _run(seed: int, who: String, tgt: bool, calm: bool, ticks: int, duel: bool = false, carry: bool = true, slots = null) -> Dictionary:
	DirInterrupt.data().target.enabled = tgt
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = LEVELS[(seed - 1000) % 3]
	su = WorldDefault.apply(su, seed, true)
	if duel:
		su["horde"] = false
	if not duel and (slots != null or flight):
		su["hordeFlight"] = true if slots == null else bool(slots)
	DirHorde.noCarryForTests = not carry   # carry false: the flight slots made, nothing carried (Encounter's carry held)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": duel, "p2": not (who == "two") and not duel}, su)
	S.out.fx.clear()
	S.out.feed.clear()
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var rig: SplitRig = _rig(S, calm)
	var r := {"n": 0, "box": 0, "off": 0, "moved": [], "earned": 0, "drift": [], "zoom": [], "zmax": 0.0, "gmax": 0.0, "gives": 0, "cuts": 0, "wind": 0, "brk": 0, "fol": 0.0, "fol_n": 0, "fol_back": 0.0, "fol_dv": 0.0, "still": 0, "tin": 0, "tn": 0, "bodies": S.fighters.size(), "carried": 0, "frames": PackedStringArray()}
	var prev: SplitFrame = null
	var ema := 0.0
	var d_s := 0
	var zema := 0.0
	var z_s := 0
	var face_t := -100000
	var last_face := 0.0
	var launched_t := -100000
	var zh: Array = []
	var zg: Array = []   # ... and whether the zoom gave way on that tick
	var run5 := 0
	var runf := 0                # (whole-body) ticks with him in the resting box ...
	var fol := Vector2.ZERO      # ... and past 5 s of them, how far the picture went up and down with his box in force, of its height
	var fol_v := 0.0
	var foc_was := -9
	r["hard"] = [0, 0]     # hard starts: [the player did this, he did nothing] ...
	r["violent"] = 0       # ... and those of HARD_BIG or more
	r["snaps"] = 0
	r["turns_idle"] = 0    # the drift's turns when he did nothing
	var h_v := Vector2.ZERO
	var h_t: int = -100
	var h_big: bool = false
	var snap_t: float = -100.0
	var acted: int = -100  # the last tick he lunged, struck or flew
	var h_x: float = float(S.fighters[0].x)
	var h_y: float = float(S.fighters[0].y)
	r["blows"] = 0         # enemy blows that came due at the player ...
	r["unseen"] = 0        # ... from an enemy never in the picture, in its wind-up or on that tick
	r["seen_min"] = 9999
	var winding: Dictionary = {}   # place -> [the tick its blow is due, the ticks it has been in the picture]
	for t in range(ticks):
		var ins: Array = [null, null, null, null, null]
		if not duel:
			ins[0] = _stand(S, 0, t) if who == "stand" else _intent(S, pads[0], t)
			if who == "two":
				ins[1] = _intent(S, pads[1], t)
		SimCore.step(S, ins)
		var ev: Array = S.out.fx.duplicate()
		for e in ev:
			if String(SplitRig._ef(e, "type", "")) == "cue" and String(SplitRig._ef(e, "kind", "")) == "horde_carry":
				carried += 1
				r.carried += 1
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		r.frames.append("%.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %s %s" % [fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_y[1], fr.cam_z[1], fr.sep, fr.pitch, fr.mode, str(fr.cut)])
		if duel or who == "two":
			continue
		if fr.cut:
			r.cuts += 1
			prev = fr.duplicate()
			continue
		r.n += 1
		var A = S.fighters[0]
		var own: float = Vector2(SimWrap.sdx(h_x, A.x), float(A.y) - h_y).length() / VW * 60.0
		h_x = float(A.x)
		h_y = float(A.y)
		if A.rush != null or (A.hd != null and int(A.hd.at) != 0) or (own > 0.3 and (A.state == "free" or A.state == "charging")):
			acted = t
		var idle: bool = t - acted > 15
		if prev != null:
			var hz: float = float(fr.cam_z[0])
			var hv := Vector2(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0])), float(fr.cam_y[0]) - float(prev.cam_y[0])) * hz / VW * 60.0
			var dv: float = (hv - h_v).length()
			if dv > CamParams.POC_ACC * CamParams.POC_GIVE / 60.0 * 1.1:
				if t - h_t > 10:
					r.hard[1 if idle else 0] += 1
					h_big = false
				if dv > HARD_BIG and not h_big:
					h_big = true
					r.violent += 1
				h_t = t
			h_v = hv
			if rig.poc_snap_t > snap_t:
				if rig.poc_snap_t - snap_t > 0.18:
					r.snaps += 1
				snap_t = rig.poc_snap_t
		if A.state == "launched":
			launched_t = t
		if float(A.face) != last_face:
			face_t = t
		last_face = float(A.face)
		var q: Vector2 = fr.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
		if q.x >= 0.15 * VW and q.x <= 0.85 * VW and q.y >= 0.125 * VH and q.y <= 0.875 * VH:
			r.box += 1
		if q.x < 0.0 or q.x > VW or q.y < 0.0 or q.y > VH:
			r.off += 1
		var z: float = float(fr.cam_z[0])
		zh.append(log(z))
		var gave: bool = zh.size() >= 2 and absf(float(zh[-1]) - float(zh[-2])) > CamParams.POC_ZOOM_VMAX / 60.0 * 1.01
		if gave and not (zg.size() > 0 and bool(zg[-1])):
			r.gives += 1
		zg.append(gave)
		if zh.size() > 61:
			zh.pop_front()
			zg.pop_front()
		if zh.size() == 61 and t - launched_t > 60:
			if zg.has(true):
				r.gmax = maxf(r.gmax, absf(float(zh[60]) - float(zh[0])))
			else:
				r.zmax = maxf(r.zmax, absf(float(zh[60]) - float(zh[0])))
		var fk: int = int(rig._poc_focus[0])
		var inbox_f: bool = true
		if fk >= SimHorde.seats and fk < S.fighters.size():
			var F = S.fighters[fk]
			var qf: Vector2 = fr.screen_pos(0, F.x, F.y + CamParams.CHEST, float(F.z))
			inbox_f = qf.x >= CamParams.POC_KEEP_X0 * VW and qf.x <= CamParams.POC_KEEP_X1 * VW and qf.y >= CamParams.POC_KEEP_Y0 * VH and qf.y <= CamParams.POC_KEEP_Y1 * VH
		if fk != foc_was:
			if foc_was != -9 and fk >= SimHorde.seats and not inbox_f:
				var earned: bool = foc_was < SimHorde.seats   # (from none: the last focus went down or away, or there was none)
				if not earned:
					var Fo = S.fighters[foc_was]
					earned = Fo.out or Fo.hd == null or int(Fo.hd.phase) < 1 or int(Fo.hd.phase) > 5 or DirBands.dist(A, Fo) > CamParams.POC_FOCUS_KEEP_BH * CamParams.BODY_H or DirHorde.hasTarget(A)
				if earned:
					r.earned += 1
				else:
					r.moved.append(t)
			foc_was = fk
		r.wind = rig.wind_moves
		var came: bool = false   # an enemy's blow came this tick (Encounter's horde_pack: hit, guarded, blocked, dodged or miss)
		for e in ev:
			if String(SplitRig._ef(e, "type", "")) == "cue" and String(SplitRig._ef(e, "kind", "")) == "horde_pack":
				came = true
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var W = S.fighters[k]
			var qw: Vector2 = fr.screen_pos(0, W.x, W.y + CamParams.CHEST, float(W.z))
			var w_in: bool = not W.out and qw.x >= 0.0 and qw.x <= VW and qw.y >= 0.0 and qw.y <= VH
			if not W.out and int(W.hd.phase) == 3:
				if not winding.has(k):
					winding[k] = [0, 0]
				winding[k] = [int(W.hd.at), int(winding[k][1]) + (1 if w_in else 0)]
			elif winding.has(k):
				if came and int(winding[k][0]) <= S.tick:
					r.blows += 1
					r.seen_min = mini(int(r.seen_min), int(winding[k][1]))
					if int(winding[k][1]) == 0 and not w_in:
						r.unseen += 1
				winding.erase(k)
		if tgt:
			var tg: int = int(S.horde.mark[0]) if DirHorde.hasTarget(A) else -1
			if tg >= SimHorde.seats and tg < S.fighters.size() and not S.fighters[tg].out and absf(SimWrap.sdx(A.x, S.fighters[tg].x)) <= 30.0 * CamParams.BODY_H:
				r.tn += 1
				var Ft = S.fighters[tg]
				var qt: Vector2 = fr.screen_pos(0, Ft.x, Ft.y + CamParams.CHEST, float(Ft.z))
				if qt.x >= 0.0 and qt.x <= VW and qt.y >= 0.0 and qt.y <= VH:
					r.tin += 1
		if prev != null:
			var pan: float = maxf(absf(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0]))), absf(float(fr.cam_y[0]) - float(prev.cam_y[0]))) * z / VW
			var dlz: float = absf(log(z / float(prev.cam_z[0])))
			if pan < 1e-5 and dlz < 1e-6:
				r.still += 1
			var in_a: bool = q.x >= CamParams.POC_STILL_X0 * VW and q.x <= CamParams.POC_STILL_X1 * VW and q.y >= (rig._wb_now.x if rig.whole_body else CamParams.POC_STILL_Y0) * VH and q.y <= (rig._wb_now.y if rig.whole_body else CamParams.POC_STILL_Y1) * VH   # (whole-body: his own box is higher)
			if in_a and inbox_f and fr.mode == "merged":
				run5 += 1
				if run5 > 300 and pan >= 1e-5:
					r.brk += 1
			else:
				run5 = 0
			if rig.whole_body and inbox_f and fr.mode == "merged" and q.x >= CamParams.POC_STILL_X0 * VW and q.x <= CamParams.POC_STILL_X1 * VW and q.y >= CamParams.WB_Y0 * VH and q.y <= CamParams.WB_Y1 * VH:
				runf += 1
				var fd: float = (float(fr.cam_y[0]) - float(prev.cam_y[0])) * z / VH
				if runf > 300:
					r.fol_n += 1
					fol += Vector2(maxf(fd, 0.0), maxf(-fd, 0.0))
					r.fol = maxf(r.fol, fol.x + fol.y)
					r.fol_back = maxf(r.fol_back, minf(fol.x, fol.y))
					r.fol_dv = maxf(r.fol_dv, absf(fd - fol_v) * VH / VW * 60.0)
				fol_v = fd
			else:
				runf = 0
				fol = Vector2.ZERO
			var vx: float = SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0])) * z / VW * 60.0
			ema += (vx - ema) * (1.0 - exp(-1.0 / 15.0))
			if absf(ema) > 0.03:
				var sg: int = 1 if ema > 0.0 else -1
				if d_s != 0 and sg != d_s and t - launched_t > 60 and t - face_t > 30:
					r.drift.append(t)
					if idle:
						r.turns_idle += 1
				d_s = sg
			var vz: float = log(z / float(prev.cam_z[0])) * 60.0
			zema += (vz - zema) * (1.0 - exp(-1.0 / 15.0))
			if absf(zema) > 0.02:
				var zs: int = 1 if zema > 0.0 else -1
				if z_s != 0 and zs != z_s and t - launched_t > 60:
					r.zoom.append(t)
				z_s = zs
		prev = fr.duplicate()
	r["changes"] = rig.mode_change_times().duplicate()
	r["lc"] = rig._lc_on()
	SimCore.dispose(S)
	DirInterrupt.data().target.enabled = false
	DirHorde.noCarryForTests = false
	return r


## Both matches hold their refills (fall_flight_check's _holdRefills): the pack round the one flight stays the same in both.
static func _hold(S: SimState) -> void:
	for k in range(SimHorde.seats, S.fighters.size()):
		if S.fighters[k].out:
			S.fighters[k].hd.t = 0


static func _frame_line(fr: SplitFrame) -> String:
	return "%.6f %.6f %.6f %.6f %.6f %.6f %.6f %.6f %s %s" % [fr.cam_x[0], fr.cam_y[0], fr.cam_z[0], fr.cam_x[1], fr.cam_y[1], fr.cam_z[1], fr.sep, fr.pitch, fr.mode, str(fr.cut)]


## The carry row's pair: the same match twice with the flight slots made, X leaving every felled body in its place and Y carrying the n-th
## fall's body to a flight slot (the others stay in place), each with its own rig. Every tick, Y with the two slots swapped back must hash as
## X; while it does, the two pictures must be the same. Runs to 300 ticks past the carry, or until the matches part, or 2400 ticks.
func _pair(seed: int, who: String, calm: bool, nth: int) -> Dictionary:
	DirInterrupt.data().target.enabled = false
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = LEVELS[(seed - 1000) % 3]
	su = WorldDefault.apply(su, seed, true)
	su["hordeFlight"] = true
	DirHorde.noCarryForTests = true   # Encounter's carry held in both (GB-019): X leaves every fall in place, Y's one carry is made by hand below
	var X := SimCore.createSim()
	var Y := SimCore.createSim()
	for S in [X, Y]:
		SimCore.newMatch(S, seed, {"p1": false, "p2": not (who == "two")}, su)
		S.out.fx.clear()
		S.out.feed.clear()
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var padsY: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		padsY.append(p)
	var rx: SplitRig = _rig(X, calm)
	var ry: SplitRig = _rig(Y, calm)
	var r := {"ok": true, "why": "", "k": -1, "j": -1, "t0": -1, "same": 0, "after": 0, "parted": -1, "focus": false, "landed": false, "land_t": -1}
	var falls := 0
	var was6: Array = []
	was6.resize(X.fighters.size())
	was6.fill(false)
	for t in range(2400):
		var ix: Array = [_intent(X, pads[0], t), _intent(X, pads[1], t) if who == "two" else null]
		var iy: Array = [_intent(Y, padsY[0], t), _intent(Y, padsY[1], t) if who == "two" else null]
		SimCore.step(X, ix)
		SimCore.step(Y, iy)
		if r.k < 0:
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var M = Y.fighters[k]
				var now6: bool = not M.out and M.hd.phase == 6
				if now6 and not bool(was6[k]):
					falls += 1
					if falls == nth:
						var s: int = int(Y.horde.mark[k])
						var j: int = SimHorde.carry(Y, k, s if s >= 0 and s < SimHorde.seats else 0)
						if j < 0:
							r.ok = false
							r.why = "the carry was refused"
							DirHorde.noCarryForTests = false
							return r
						r.k = k
						r.j = j
						r.t0 = t
						r.focus = int(ry._poc_focus[0]) == k or int(ry._poc_focus[1]) == k
						break
				was6[k] = now6
		if r.k >= 0:
			_hold(X)
			_hold(Y)
		var ex: Array = X.out.fx.duplicate()
		var ey: Array = Y.out.fx.duplicate()
		for S in [X, Y]:
			S.out.fx.clear()
			S.out.feed.clear()
		if neg and r.k >= 0 and r.t0 == t:
			var cue := {"type": "cue", "kind": "horde_carry", "actor": float(r.j), "text": str(r.k)}
			ry._carry_read(Y, [cue])   # (the negative control: the rig's own handover at the cue cancels this one)
		rx.step(X, VW, VH, ex)
		ry.step(Y, VW, VH, ey)
		if r.k >= 0:
			SimHorde._swap(Y, r.k, r.j)
		var same: bool = SimHash.stateHash(X).gameplay == SimHash.stateHash(Y).gameplay
		if r.k >= 0:
			if not r.landed and Y.fighters[r.k].out:
				r.landed = true   # (swapped back: the flier, landed and parked)
				r.land_t = t
			SimHorde._swap(Y, r.k, r.j)
		if not same:
			if r.k < 0:
				r.ok = false
				r.why = "the matches parted before the carry (tick %d)" % t
				break
			r.parted = t
			break
		if _frame_line(rx.current()) != _frame_line(ry.current()):
			r.ok = false
			if r.why == "":
				r.why = "the pictures differ at tick %d (%d after the carry): %s | %s" % [t, t - int(r.t0), _frame_line(rx.current()), _frame_line(ry.current())]
		if r.k >= 0 and t == r.t0:
			var fx_: int = int(rx._poc_focus[0])
			var fy_: int = int(ry._poc_focus[0])
			if not (fx_ == fy_ or (fx_ == r.k and fy_ == r.j)):
				r.ok = false
				r.why = "the focus at the carry: %d in place, %d carried" % [fx_, fy_]
		r.same += 1
		if r.k >= 0:
			r.after += 1
			if t - int(r.t0) >= 300:
				break
		if X.horde.over != 0:
			break
	if r.k < 0 and r.why == "":
		r.ok = false
		r.why = "no %d-th fall in 2400 ticks" % nth
	SimCore.dispose(X)
	SimCore.dispose(Y)
	DirHorde.noCarryForTests = false
	return r


## The hard row, over the four runs (see HARD_MAX).
func _hard_rows(rs: Array, kept: bool) -> void:
	var m := 0.0
	var v: Array = [0.0, 0.0, 0.0, 0.0, 0.0]
	for r in rs:
		m += float(r.n) / 3600.0
		v[0] += float(r.hard[0])
		v[1] += float(r.violent)
		v[2] += float(r.snaps)
		v[3] += float(r.hard[1])
		v[4] += float(r.turns_idle)
	var lim: Array = HARD_MAX[kept]
	var over: bool = false
	for i in range(v.size()):
		v[i] /= maxf(m, 1e-6)
		over = over or (i < 3 and float(v[i]) > float(lim[i]) + 1e-6)
	ok(not over, "hard: a minute, the player causing it: %.1f hard starts (at most %.1f), %.1f violent (%.1f), %.1f snaps at the edge (%.1f)" % [v[0], lim[0], v[1], lim[1], v[2], lim[2]])
	ok(float(v[3]) <= float(lim[3]) + 1e-6 and float(v[4]) <= float(lim[4]) + 1e-6, "hard: a minute, the player doing nothing: %.2f hard starts (at most %.2f), %.2f turns of the drift (%.2f)" % [v[3], lim[3], v[4], lim[4]])


## A pair that splits up on purpose: together for a while, then each takes his own way to 10 to 40 body heights apart, fights there, and they fly
## back together. `state` is the pair's own: {from, gap, phase, side}.
static func _roam(S: SimState, pads: Array, st: Dictionary, t: int, sd: int) -> Array:
	var A = S.fighters[0]
	var B = S.fighters[1]
	var out: Array = [_intent(S, pads[0], t), _intent(S, pads[1], t)]
	var up: bool = not A.out and not B.out and A.hd.phase != 7 and B.hd.phase != 7
	var gap: float = absf(SimWrap.sdx(A.x, B.x)) / CamParams.BODY_H
	if st.is_empty():
		st.phase = 0
		st.until = 180
		st.n = 0
	if st.phase == 0 and t >= int(st.until):   # together long enough: apart
		st.phase = 1
		st.gap = 10.0 + 30.0 * _r(sd, "roam.gap", int(st.n))
		st.side = 1.0 if SimWrap.sdx(A.x, B.x) >= 0.0 else -1.0
		st.until = t + 360
	elif st.phase == 1 and (gap >= float(st.gap) or t >= int(st.until)):   # there: each fights what comes
		st.phase = 2
		st.until = t + 180 + int(180.0 * _r(sd, "roam.stay", int(st.n)))
	elif st.phase == 2 and t >= int(st.until):   # back together
		st.phase = 3
		st.until = t + 420
	elif st.phase == 3 and (gap <= 4.0 or t >= int(st.until)):
		st.phase = 0
		st.n = int(st.n) + 1
		st.until = t + 120 + int(180.0 * _r(sd, "roam.rest", int(st.n)))
	if up and (st.phase == 1 or st.phase == 3):
		for s in range(2):
			var i := SimIntent.new()
			i.mode = 0
			var to: float = float(st.side) * (1.0 if s == 1 else -1.0)
			if st.phase == 3:
				to = (1.0 if SimWrap.sdx(A.x, B.x) >= 0.0 else -1.0) * (-1.0 if s == 1 else 1.0)
			i.mx = to
			i.my = clampf((float(S.fighters[1 - s].y) - float(S.fighters[s].y)) / 400.0, -1.0, 1.0) if st.phase == 3 else 0.0
			i.dash = gap > 12.0 or st.phase == 1
			out[s] = i
	return out


## Whether pane i really draws f's chest: inside the screen, and on the pane's own side of the divider.
static func _drawn(fr: SplitFrame, i: int, f) -> bool:
	if not fr.shows(i):
		return false
	var p: Vector2 = fr.drawn_pos(i, f.x, f.y + CamParams.CHEST, float(f.z), SimField.R)   # (where the planet's curve draws him, whatever the camera's own sum)
	if p.x < 0.0 or p.x > VW or p.y < 0.0 or p.y > VH:
		return false
	var w: float = fr.weight1(p)
	if (w if i == 1 else 1.0 - w) >= 0.5:
		return true
	# a body the line runs through is drawn, half in each picture: his chest up to half his width (0.15 of his height) past it
	return absf((p - fr.c).dot(fr.n)) <= 0.15 * CamParams.BODY_H * float(fr.cam_z[i])


## One two-player match with both cameras on it: [the ordinary one, calm-two], each {n, off, turns, travel, opens, violent, blows, never}.
func _two_run(roam: bool, seed: int, ticks: int) -> Array:
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = "medium"
	su = WorldDefault.apply(su, seed, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, su)
	S.out.fx.clear()
	S.out.feed.clear()
	var pads: Array = []
	for s in range(2):
		var p := Pad.new()
		p.seat = s
		p.seed = seed * 31 + s
		pads.append(p)
	var st: Dictionary = {}
	var R: Array = []
	var O: Array = []
	var Q: Array = []
	for c in range(2):
		var g: SplitRig = _rig(S, true)
		g.calm_two = g.calm_two and c == 1
		R.append(g)
		O.append({"n": 0, "off": 0, "turns": 0, "travel": 0.0, "opens": 0, "violent": 0, "blows": 0, "never": 0, "one": 0, "edge": 0, "foe": 0, "small": 0, "hard": 0, "split": 0, "near": VW})
		Q.append({"prev": null, "hv": [null, null], "ht": [-99, -99], "v": Vector2.ZERO, "ema": 0.0, "ds": 0, "split": false, "seen": {}})
	var acted: int = -99
	var at: Array = [Vector2(S.fighters[0].x, S.fighters[0].y), Vector2(S.fighters[1].x, S.fighters[1].y)]
	for t in range(ticks):
		SimCore.step(S, _roam(S, pads, st, t, seed) if roam else [_intent(S, pads[0], t), _intent(S, pads[1], t)])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var came: bool = false
		for e in ev:
			if String(SplitRig._ef(e, "type", "")) == "cue" and String(SplitRig._ef(e, "kind", "")) == "horde_pack":
				came = true
		for s in range(2):
			var P = S.fighters[s]
			var own: float = Vector2(SimWrap.sdx(at[s].x, P.x), float(P.y) - at[s].y).length() / VW * 60.0
			at[s] = Vector2(float(P.x), float(P.y))
			if P.rush != null or (P.hd != null and int(P.hd.at) != 0) or (own > 0.3 and (P.state == "free" or P.state == "charging")):
				acted = t
		for c in range(2):
			var o: Dictionary = O[c]
			var q: Dictionary = Q[c]
			R[c].step(S, VW, VH, ev)
			var fr: SplitFrame = R[c].current()
			o.n += 1
			if fr.sep > 0.5 and not bool(q.split):
				o.opens += 1
			q.split = fr.sep > 0.5
			if fr.sep <= 0.0:
				o.one += 1
				var mid := Vector2.ZERO
				var foe: bool = false
				for k in range(S.fighters.size()):
					var f = S.fighters[k]
					if f.out or (k >= SimHorde.seats and (int(f.hd.phase) < 2 or int(f.hd.phase) > 5)):
						continue
					var p: Vector2 = fr.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
					if k < 2:
						mid += p * 0.5
					elif p.distance_to(Vector2(UI_MAP.x, UI_MAP.y)) < UI_MAP.z or UI_BOXES.any(func(b): return b.has_point(p)):
						foe = true
				o.edge += 1 if mid.x < VW / 3.0 or mid.x > VW * 2.0 / 3.0 else 0
				o.near = minf(float(o.near), minf(mid.x, VW - mid.x))
				o.foe += 1 if foe else 0
				var near: bool = maxf(absf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)), absf(S.fighters[0].y - S.fighters[1].y)) <= 6.0 * CamParams.BODY_H
				q.run = int(q.get("run", 0)) + 1 if near and CamParams.BODY_H * float(fr.cam_z[0]) / VH < TWO_SMALL else 0
				o.small = maxi(int(o.small), int(q.run))
			for s in range(2):
				var P = S.fighters[s]
				if not P.out and int(P.hd.phase) != 7 and not (_drawn(fr, 0, P) or _drawn(fr, 1, P)):
					o.off += 1
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var W = S.fighters[k]
				var vis: bool = not W.out and (_drawn(fr, 0, W) or _drawn(fr, 1, W))
				if not W.out and int(W.hd.phase) == 3:
					q.seen[k] = [int(W.hd.at), (int(q.seen[k][1]) if q.seen.has(k) else 0) + (1 if vis else 0)]
				elif q.seen.has(k):
					if came and int(q.seen[k][0]) <= S.tick:
						o.blows += 1
						if int(q.seen[k][1]) == 0 and not vis:
							o.never += 1
					q.seen.erase(k)
			if fr.sep > 0.5:
				o.split += 1
			for i in range(2):
				# each half's hard starts while the split is open (the hard row's count)
				if q.prev == null or fr.cut or fr.sep < 0.999 or q.prev.sep < 0.999:
					q.hv[i] = null
					continue
				var hv := Vector2(SimWrap.sdx(float(q.prev.cam_x[i]), float(fr.cam_x[i])), float(fr.cam_y[i]) - float(q.prev.cam_y[i])) * float(fr.cam_z[i]) / VW * 60.0
				if q.hv[i] != null and (hv - Vector2(q.hv[i])).length() > CamParams.POC_ACC * CamParams.POC_GIVE / 60.0 * 1.1:
					if t - int(q.ht[i]) > 10:
						o.hard += 1
					q.ht[i] = t
				q.hv[i] = hv
			if q.prev != null and not fr.cut:
				var v := Vector2(SimWrap.sdx(float(q.prev.cam_x[0]), float(fr.cam_x[0])), float(fr.cam_y[0]) - float(q.prev.cam_y[0])) * float(fr.cam_z[0]) / VW * 60.0
				o.travel += v.length() / 60.0
				if (v - q.v).length() > HARD_BIG and t - acted > 15:
					o.violent += 1
				q.v = v
				q.ema += (v.x - float(q.ema)) * (1.0 - exp(-1.0 / 15.0))
				if absf(float(q.ema)) > 0.03:
					var sg: int = 1 if float(q.ema) > 0.0 else -1
					if int(q.ds) != 0 and sg != int(q.ds):
						o.turns += 1
					q.ds = sg
			q.prev = fr.duplicate()
	SimCore.dispose(S)
	return O


## The two rows (see the head): together, then split up on purpose.
func _two_rows(kept: bool) -> void:
	DirInterrupt.data().target.enabled = kept
	var blows := 0
	var never := 0
	for roam in [false, true]:
		var a := {}
		var b := {}
		for seed in ([1002, 1005] if roam else [1000, 1004]):
			var O: Array = _two_run(roam, seed, 3000)
			for k in O[0].keys():
				if k == "near":
					a[k] = minf(a.get(k, VW), O[0][k])
					b[k] = minf(b.get(k, VW), O[1][k])
					continue
				a[k] = maxi(a.get(k, 0), O[0][k]) if k == "small" else a.get(k, 0) + O[0][k]
				b[k] = maxi(b.get(k, 0), O[1][k]) if k == "small" else b.get(k, 0) + O[1][k]
		var m: float = float(a.n) / 3600.0
		var said: String = "(%.1f minutes; the ordinary camera in brackets): off the picture %d ticks (%d), turns %.1f a minute (%.1f), travel %.1f widths a minute (%.1f), the split opens %d times (%d), violent with both idle %d (%d), blows from an enemy never in a picture %d of %d (%d), hard starts in an open split %d (%d)" % [m, b.off, a.off, b.turns / m, a.turns / m, b.travel / m, a.travel / m, b.opens, a.opens, b.violent, a.violent, b.never, b.blows, a.never, b.hard, a.hard]
		blows += int(b.blows)
		never += int(b.never)
		if roam:
			ok(b.off == 0 and b.violent == 0 and float(b.hard) <= SPLIT_HARD * float(a.hard) and b.turns * 2 <= a.turns and float(b.opens) <= 1.25 * float(a.opens) and b.never == 0, "two, split up " + said)
		else:
			ok(b.off == 0 and b.turns * 4 <= a.turns and b.travel * 2.0 <= a.travel and b.opens <= a.opens and b.violent == 0 and b.never == 0, "two, together " + said)
			var eb: float = float(b.edge) / maxf(b.one, 1)
			var fa: float = float(a.foe) / maxf(a.one, 1)
			var fb: float = float(b.foe) / maxf(b.one, 1)
			ok(eb <= TWO_EDGE and float(b.near) >= TWO_NEAR and fb <= maxf(fa + 0.01, TWO_FOE) and b.small <= TWO_EASE, "two, the middle (the ordinary camera in brackets): their middle in an outer third %.1f%% of the time (%.1f%%), at the nearest %.0f px from the edge (%.0f), an enemy in the fight under the interface %.1f%% (%.1f%%), the fighters under %.0f%% of the height while together for %d ticks at the longest (%d)" % [100.0 * eb, 100.0 * a.edge / maxf(a.one, 1), float(b.near), float(a.near), 100.0 * fb, 100.0 * fa, 100.0 * TWO_SMALL, b.small, a.small])
	ok(blows >= TWO_BLOWS and never == 0, "two, blows: of %d pack blows at the players over both scenes, %d came from an enemy never in a picture (at least %d read)" % [blows, never, TWO_BLOWS])
	DirInterrupt.data().target.enabled = false
	_two_stand()
	_two_size()
	_two_line()
	_two_cut()
	_two_high()
	_two_open()
	_two_bolt()
	_two_flight()
	_two_ground()
	_one_high()
	_one_low()


## Two players standing apart (the sim held): the split must settle, whatever the distance and whichever way they came.
func _two_stand() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	var y0: float = float(S.fighters[0].y)
	var bad: PackedStringArray = PackedStringArray()
	var n := 0
	for up in [0.0, 4.0]:   # (level, and one 4 body heights over the other)
		S.fighters[1].y = y0 + up * CamParams.BODY_H
		for from in [45.0, 2.0]:
			for gap in range(10, 31, 2):
				var rig: SplitRig = _rig(S, true)
				S.fighters[1].x = SimWrap.wrap(x0 + from * CamParams.BODY_H)
				rig.reset(S, VW, VH)
				for i in range(300):
					rig.step(S, VW, VH, [])
				var flips := 0
				var late := 0
				var was: bool = rig.split_wanted
				for i in range(900):
					var g: float = lerpf(from, float(gap), clampf(float(i) / 60.0, 0.0, 1.0))   # (there in a second)
					S.fighters[1].x = SimWrap.wrap(x0 + g * CamParams.BODY_H)
					rig.step(S, VW, VH, [])
					if rig.split_wanted != was:
						flips += 1
						if i > 240:
							late += 1
					was = rig.split_wanted
				n += 1
				if flips > 1 or late > 0:
					bad.append("%d bh from %d, %d up: %d changes, %d after 3 s" % [gap, int(from), int(up), flips, late])
	SimCore.dispose(S)
	ok(bad.is_empty(), "two, standing apart: the split settles in all %d cases%s" % [n, "" if bad.is_empty() else ": NOT " + "; ".join(bad)])


## Two players who part and come back (the sim held): the picture comes back in with them.
func _two_size() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	S.fighters[1].y = S.fighters[0].y
	var bad: PackedStringArray = PackedStringArray()
	var n := 0
	var least := 1.0
	var first := 0.0
	for gap in range(10, 27, 2):
		var rig: SplitRig = _rig(S, true)
		S.fighters[1].x = SimWrap.wrap(x0 + 2.0 * CamParams.BODY_H)
		rig.reset(S, VW, VH)
		var was := 0.0
		var wide := 1.0
		var now := 0.0
		for i in range(1300):
			# out in 0.7 s, there for 1 s, back in 0.7 s: once to 20 body heights first (a match opens closer in than it settles), then the case
			var g1: float = smoothstep(60.0, 102.0, float(i)) * (1.0 - smoothstep(162.0, 204.0, float(i)))
			var g: float = smoothstep(800.0, 842.0, float(i)) * (1.0 - smoothstep(902.0, 944.0, float(i)))
			S.fighters[1].x = SimWrap.wrap(x0 + (2.0 + 18.0 * g1 + (float(gap) - 2.0) * g) * CamParams.BODY_H)
			rig.step(S, VW, VH, [])
			now = CamParams.BODY_H * float(rig.current().cam_z[0]) / VH
			if i == 799:
				was = now
			if i >= 800:
				wide = minf(wide, now)
			if i == 944 + 120:
				break
		n += 1
		first = was
		least = minf(least, wide)
		if now < was * 0.92 or now < TWO_SMALL or rig.current().sep > 0.0:
			bad.append("%d bh: %.1f%% before, %.1f%% after" % [gap, 100.0 * was, 100.0 * now])
	for up in [3.0, 4.5, 6.0]:
		# ... and one over the other, for 5 s
		var rig: SplitRig = _rig(S, true)
		S.fighters[1].x = SimWrap.wrap(x0 + CamParams.BODY_H)
		S.fighters[1].y = float(S.fighters[0].y)
		rig.reset(S, VW, VH)
		for i in range(540):
			S.fighters[1].y = float(S.fighters[0].y) + up * smoothstep(60.0, 120.0, float(i)) * CamParams.BODY_H
			rig.step(S, VW, VH, [])
		var tall: float = CamParams.BODY_H * float(rig.current().cam_z[0]) / VH
		n += 1
		if tall < TWO_SMALL:
			bad.append("one %.1f bh over the other: %.1f%%" % [up, 100.0 * tall])
	SimCore.dispose(S)
	ok(bad.is_empty() and least < 0.93 * first, "two, the size: they part and come back, and 2 s later the fighters are their size again (%.1f%% of the height; as small as %.1f%% between) in all %d cases%s" % [100.0 * first, 100.0 * least, n, "" if bad.is_empty() else ": NOT " + "; ".join(bad)])


## The split opening on two players who both stand on one side of the new line (the sim held): together, flying the same way, then one flies straight
## up until it opens, either way round. The picture must not be thrown across to put the other on his own side. Staged with lead-room off, as the row was
## built (the picture trails the pair, so a player is past the line as it opens), and on (the picture keeps up: the opening must be as smooth).
func _two_line() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	var y0: float = float(S.fighters[0].y)
	var jump := 0.0
	var opened := 0
	var far := 0.0     # the furthest past the line a player stood as the split began to open, of the width, lead-room off ...
	var far_on := 0.0  # ... and on
	for lead in [false, true]:
		for d in [1.0, -1.0]:
			for who in [0, 1]:
				var rig: SplitRig = _rig(S, true)
				rig.two_lead = lead and not lead_old
				var A = S.fighters[1 - who]   # he stays ...
				var B = S.fighters[who]       # ... and he flies up
				var prev: SplitFrame = null
				var v := Vector2.ZERO
				for i in range(700):
					var walk: float = maxf(float(i - 400), 0.0) * LINE_PACE * d   # (both flying the same way: the picture trails them)
					A.x = SimWrap.wrap(x0 + walk)
					B.x = SimWrap.wrap(x0 + walk + 0.3 * d * CamParams.BODY_H)
					A.y = y0
					B.y = y0 + (3.0 + clampf(float(i - 412) / 45.0, 0.0, 1.0) * 22.0) * CamParams.BODY_H
					if i == 0:
						rig.reset(S, VW, VH)
					rig.step(S, VW, VH, [])
					var fr: SplitFrame = rig.current()
					if prev != null and not fr.cut and i > 412:
						var nv := Vector2(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0])), float(fr.cam_y[0]) - float(prev.cam_y[0])) * float(fr.cam_z[0]) / VW * 60.0
						if fr.sep > 0.0 and fr.sep < 1.0 and rig.split_wanted:
							jump = maxf(jump, (nv - v).length())
						if fr.sep > 0.0 and prev.sep <= 0.0:
							opened += 1
							for s in range(2):
								var q: Vector2 = prev.screen_pos(0, S.fighters[s].x, S.fighters[s].y + CamParams.CHEST, float(S.fighters[s].z))
								var past: float = -(1.0 if s == 1 else -1.0) * (q - fr.c).dot(fr.n) / VW
								if lead:
									far_on = maxf(far_on, past)
								else:
									far = maxf(far, past)
						v = nv
					prev = fr.duplicate()
	SimCore.dispose(S)
	ok(opened == 8 and far > 0.04 and jump <= OPEN_JUMP, "two, the line: the split opened %d times of 8 with a player up to %.2f of the width past its line (lead-room off; on, %.2f); the sharpest start %.2f widths a second, at most %.1f" % [opened, far, far_on, jump, OPEN_JUMP])


## A cut in the middle of a split opening and of one closing (the sim held; both players moved to another place at once, which cuts the picture): the
## ticks after it go on quietly. The easing of a half's aim once read the cut itself as that aim's pace, and threw the half across.
func _two_cut() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	S.fighters[1].y = S.fighters[0].y
	var cuts: Array = [0, 0]
	var worst: Array = [0.0, 0.0]   # the fastest a picture goes in the 10 ticks after, widths a second: [opening, closing]
	for shut in [0, 1]:
		for d in [1.0, -1.0]:
			var rig: SplitRig = _rig(S, true)
			S.fighters[0].x = x0
			S.fighters[1].x = SimWrap.wrap(x0 + 2.0 * d * CamParams.BODY_H)
			rig.reset(S, VW, VH)
			var at: int = -1
			var off := 0.0
			var prev: SplitFrame = null
			for i in range(900):
				# apart to 40 body heights in 0.7 s; back together after 3 s
				var g: float = smoothstep(200.0, 242.0, float(i)) * (1.0 - smoothstep(422.0, 464.0, float(i)))
				var ev: Array = []
				if at < 0 and prev != null and prev.sep > 0.3 and prev.sep < 0.7 and rig.split_wanted == (shut == 0):
					at = i
					off = 6000.0 * d
					ev.append({"type": "relocate"})
				S.fighters[0].x = SimWrap.wrap(x0 + off)
				S.fighters[1].x = SimWrap.wrap(x0 + off + (2.0 + 38.0 * g) * d * CamParams.BODY_H)
				rig.step(S, VW, VH, ev)
				var fr: SplitFrame = rig.current()
				if i == at and fr.cut:
					cuts[shut] += 1
				if at >= 0 and i > at and i <= at + 10:
					for k in range(2):
						if fr.shows(k) and prev.shows(k):
							worst[shut] = maxf(worst[shut], Vector2(SimWrap.sdx(float(prev.cam_x[k]), float(fr.cam_x[k])), float(fr.cam_y[k]) - float(prev.cam_y[k])).length() * float(fr.cam_z[k]) / VW * 60.0)
				prev = fr.duplicate()
	SimCore.dispose(S)
	ok(cuts == [2, 2] and maxf(worst[0], worst[1]) <= CUT_AFTER, "two, a cut: in the middle of a split opening (%d of 2) and closing (%d of 2); in the 10 ticks after, a picture goes at most %.1f and %.1f widths a second, at most %.1f" % [cuts[0], cuts[1], worst[0], worst[1], CUT_AFTER])


## Two players high up (the sim held), at each of HIGH's heights: together, apart to 44 body heights, drifting about there with a dash outward, and back.
## The planet's curve draws a body further from the middle the higher he is, 1 + height / radius: neither may ever be drawn off his picture.
func _two_high() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	var g0: float = WorldTerrain.groundY(S, x0)
	for up in HIGH:
		var off := 0
		var n := 0
		var split := 0
		var worst := 1.0   # the nearest a chest is drawn to the screen's edge across, of the width
		for d in [1.0, -1.0]:
			var rig: SplitRig = _rig(S, true)
			for i in range(1100):
				var g: float = smoothstep(200.0, 242.0, float(i)) * (1.0 - smoothstep(800.0, 842.0, float(i)))
				var dash: float = 15.0 * smoothstep(500.0, 520.0, float(i)) * g
				for s in range(2):
					var f = S.fighters[s]
					var out: float = (-0.5 if s == 0 else 0.5) * (2.0 + 42.0 * g) + (-dash if s == 0 else dash)
					f.x = SimWrap.wrap(x0 + (out * d + 5.0 * sin(float(i) / 25.0 + float(s))) * CamParams.BODY_H)
					f.y = g0 + (up + 4.0 * sin(float(i) / 31.0 + 2.0 * float(s))) * CamParams.BODY_H
				if i == 0:
					rig.reset(S, VW, VH)
				rig.step(S, VW, VH, [])
				if i < 60:
					continue
				var fr: SplitFrame = rig.current()
				split += 1 if fr.sep >= 1.0 else 0
				for s in range(2):
					n += 1
					if not (_drawn(fr, 0, S.fighters[s]) or _drawn(fr, 1, S.fighters[s])):
						off += 1
		ok(off == 0 and split > 300, "two, high up: at %d body heights, neither drawn off his picture: %d of %d ticks (the split open for %d)" % [int(up), off, n, split])
	SimCore.dispose(S)


## Two players who part as the camera is busy with something else (the sim held): just after they have flown past each other, so each half would be the
## other's; and while one's fast climb has the low angle (the reveal). Neither is ever drawn off his picture, and the split opens without a throw.
## Two players part, one of them climbing as he goes (Rendering's wander-off clip, 2026-12-15; the sim held): while the split opens, his half keeps him
## within OPEN_UP of its own place for him up and down (its anchor), so the opening's blend shows his picture, not the one view's wide, low one. --open-old: the old
## opening (a follower that lagged behind him) must fail.
const OPEN_UP: float = 0.20
func _two_open() -> void:
	var old: bool = OS.get_cmdline_user_args().has("--open-old")
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	var y0: float = float(S.fighters[0].y) + 20.0 * CamParams.BODY_H
	var worst := 0.0
	var opens := 0
	for d in [1.0, -1.0]:
		var rig: SplitRig = _rig(S, true)
		if old:
			rig.pane_open_hold = false
			rig.pane_up = CamParams.POC_PANE_ALONG
		var was := 0.0
		for i in range(420):
			var g: float = smoothstep(60.0, 160.0, float(i))
			var A = S.fighters[0]
			var B = S.fighters[1]
			A.x = SimWrap.wrap(x0 - 25.0 * g * d * CamParams.BODY_H)
			B.x = SimWrap.wrap(x0 + (3.0 + 25.0 * g) * d * CamParams.BODY_H)
			A.y = y0
			B.y = y0 + 12.0 * g * CamParams.BODY_H
			if i == 0:
				rig.reset(S, VW, VH)
			rig.step(S, VW, VH, [])
			var fr: SplitFrame = rig.current()
			if fr.sep > 0.0 and was <= 0.0:
				opens += 1
			was = fr.sep
			if fr.sep >= 0.5 and fr.sep < 1.0:
				for s in range(2):
					var q: Vector2 = fr.drawn_pos(s, S.fighters[s].x, float(S.fighters[s].y) + CamParams.CHEST, float(S.fighters[s].z), SimField.R)
					worst = maxf(worst, absf(q.y - Vector2(fr.anchor[s]).y) / VH)
	ok(opens >= 2 and worst <= OPEN_UP, "two, the opening: as two part with one climbing, while the split opens each half keeps its player within %.2f of the height of their place up and down (at most %.2f; the split opened %d times)" % [worst, OPEN_UP, opens])
	SimCore.dispose(S)


func _two_bolt() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	var y0: float = float(S.fighters[0].y)
	for climb in [false, true]:
		var off := 0
		var run := 0
		var longest := 0
		var jump := 0.0
		var opens := 0
		var low := 0      # ticks the low angle was in as they parted
		for d in [1.0, -1.0]:
			var rig: SplitRig = _rig(S, true)
			var prev: SplitFrame = null
			var v: Array = [null, null]
			for i in range(520):
				# from 4 body heights to one side past him to the other and back again, each way in 0.2 s; then both away, 44 apart in 0.7 s
				var side: float = -4.0 + (8.0 * (smoothstep(200.0, 212.0, float(i)) - smoothstep(224.0, 236.0, float(i))) if not climb else 0.0)
				var g: float = smoothstep(240.0, 282.0, float(i))
				var A = S.fighters[0]
				var B = S.fighters[1]
				A.x = SimWrap.wrap(x0 + 20.0 * g * d * CamParams.BODY_H)
				B.x = SimWrap.wrap(x0 + (side - 20.0 * g) * d * CamParams.BODY_H)
				A.y = y0 + 30.0 * CamParams.BODY_H
				B.y = A.y
				if climb and i >= 225 and i < 300:
					rig.reveal_w = 1.0   # (held in: the shot itself needs a real climb)
				if i == 0:
					rig.reset(S, VW, VH)
				rig.step(S, VW, VH, [])
				var fr: SplitFrame = rig.current()
				if i < 200:
					prev = fr.duplicate()
					continue
				low += 1 if rig.reveal_w > 0.0 and i >= 240 else 0
				opens += 1 if fr.sep > 0.0 and prev.sep <= 0.0 else 0
				for s in range(2):
					if not (_drawn(fr, 0, S.fighters[s]) or _drawn(fr, 1, S.fighters[s])):
						off += 1
						run += 1
					elif s == 1:
						run = 0
					longest = maxi(longest, run)
				for k in range(2):
					if not (fr.shows(k) and prev.shows(k)) or fr.cut:
						v[k] = null
						continue
					var nv := Vector2(SimWrap.sdx(float(prev.cam_x[k]), float(fr.cam_x[k])), float(fr.cam_y[k]) - float(prev.cam_y[k])) * float(fr.cam_z[k]) / VW * 60.0
					if v[k] != null and fr.sep > 0.0 and fr.sep < 1.0:
						jump = maxf(jump, (nv - Vector2(v[k])).length())
					v[k] = nv
				prev = fr.duplicate()
		var what: String = "as the low angle of a climb is in (%d ticks)" % low if climb else "just after they flew past each other"
		ok(off == 0 and opens >= 2 and jump <= OPEN_JUMP and (low > 0 or not climb), "two, bolting apart %s: drawn in no picture for %d ticks, the split opened %d times of 2, the sharpest start %.2f widths a second, at most %.1f" % [what, off, opens, jump, OPEN_JUMP])
	SimCore.dispose(S)


## Two players in a long fast flight, each his own way (the sim held): each half pulls back so the scenery doesn't sweep past at full size, never under
## FLY_LEAST of the height, and he is his size again once he has stopped.
func _two_flight() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var x0: float = float(S.fighters[0].x)
	S.fighters[1].y = S.fighters[0].y
	var rig: SplitRig = _rig(S, true)
	var x: float = 0.0
	var prev: SplitFrame = null
	var swept: Array = [0.0, 0.0]   # in the flight's last second, widths
	var least := 1.0
	var back := 0.0
	var was := 0.0      # the size a camera that never saw the flight has there
	for i in range(1100):
		x += 58.0 * smoothstep(200.0, 215.0, float(i)) * (1.0 - smoothstep(440.0, 455.0, float(i)))   # 3,500 units a second, for 4 s
		S.fighters[0].x = SimWrap.wrap(x0 + x)
		S.fighters[1].x = SimWrap.wrap(x0 - 150.0 - x)
		if i == 0:
			rig.reset(S, VW, VH)
		rig.step(S, VW, VH, [])
		var fr: SplitFrame = rig.current()
		for k in range(2):
			if prev != null and fr.sep >= 1.0 and prev.sep >= 1.0:
				least = minf(least, CamParams.BODY_H * float(fr.cam_z[k]) / VH)
				if i >= 380 and i < 440:
					swept[k] += Vector2(SimWrap.sdx(float(prev.cam_x[k]), float(fr.cam_x[k])), float(fr.cam_y[k]) - float(prev.cam_y[k])).length() * float(fr.cam_z[k]) / VW
		if i == 1099:
			back = CamParams.BODY_H * minf(float(fr.cam_z[0]), float(fr.cam_z[1])) / VH
		prev = fr.duplicate()
	rig = _rig(S, true)
	for i in range(400):
		rig.step(S, VW, VH, [])
	was = CamParams.BODY_H * minf(float(rig.current().cam_z[0]), float(rig.current().cam_z[1])) / VH
	SimCore.dispose(S)
	ok(maxf(swept[0], swept[1]) <= FLY_SWEEP and least >= FLY_LEAST and back >= FLY_BACK * was, "two, a long fast flight: the scenery crosses the halves by %.2f and %.2f widths in a second, at most %.2f; the fighters never under %.1f%% of the height, and %.1f%% 10 s after (%.1f%% for a camera that never saw it)" % [swept[0], swept[1], FLY_SWEEP, 100.0 * least, 100.0 * back, 100.0 * was])


## The curve is only where the world is drawn round (docs/camera/curve.md): with two players on the globe ground the camera's own sum is the drawn place; on the
## old strip ground, where main.gd turns the switch off, it is the flat sum to the last digit, 100 body heights up too. One player: the drawn place too since
## curve-one, and the flat sum with its switch off.
func _two_ground() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": false}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var f = S.fighters[0]
	f.y = WorldTerrain.groundY(S, f.x) + 100.0 * CamParams.BODY_H
	S.fighters[1].x = SimWrap.wrap(float(f.x) + 8.0 * CamParams.BODY_H)
	S.fighters[1].y = f.y
	var said: PackedStringArray = PackedStringArray()
	for c in [["two on the globe", true, false, true], ["two on the strip ground", false, false, false], ["one player", true, true, true], ["one player on the strip ground", false, true, false], ["one player, curve-one off", true, true, false]]:
		var rig: SplitRig = _rig(S, true)
		rig.curve = bool(c[1])
		rig.curve_one = rig.curve_one and String(c[0]) != "one player, curve-one off" and not one_old
		var was: bool = S.fighters[1].out
		S.fighters[1].out = bool(c[2])
		rig.reset(S, VW, VH)
		for i in range(30):
			rig.step(S, VW, VH, [])
		S.fighters[1].out = was
		var fr: SplitFrame = rig.current()
		var y: float = float(f.y) + CamParams.CHEST
		var px: float = float(S.fighters[1].x)   # (a point 8 body heights aside, where the curve and the flat sum differ even with one player at the middle)
		var own: Vector2 = fr.screen_pos(0, px, y, 0.0)
		var flat := Vector2(SimWrap.sdx(float(fr.cam_x[0]), px) * float(fr.cam_z[0]) + VW * 0.5, VH * CamParams.PLANE_Y - (y - float(fr.cam_y[0])) * float(fr.cam_z[0]))
		var drawn: Vector2 = fr.drawn_pos(0, px, y, 0.0, SimField.R)
		var want: Vector2 = drawn if c[3] else flat
		if (fr.globe > 0.0) != bool(c[3]) or (fr.pitch == 0.0 and own != want) or (c[3] and (drawn - flat).length() < 5.0):
			said.append("%s: globe %.0f, own %s, flat %s, drawn %s" % [c[0], fr.globe, str(own), str(flat), str(drawn)])
	SimCore.dispose(S)
	var wired: bool = FileAccess.get_file_as_string("res://render/core/main.gd").contains("split_rig.curve = split_rig.curve and RenderTileGround.on")
	if not wired:
		said.append("main.gd doesn't turn it off on the strip ground")
	ok(said.is_empty(), "two, the ground: the curve is in the sum on the globe, with two players and with one, and the flat sum stands on the strip ground%s" % ["" if said.is_empty() else ": NOT " + "; ".join(said)])


# --dials: Orb's two dials, each setting beside today on the same matches: [name, lunge_gentle, pile_top_speed]
const DIALS: Array = [["today", 0, 0.0], ["lunge 1", 1, 0.0], ["lunge 2", 2, 0.0], ["top 1.5", 0, 1.5], ["top 1.0", 0, 1.0], ["lunge 1, top 1.5", 1, 1.5], ["lunge 1, top 1.0", 1, 1.0]]


static func _drawn_at(fr: SplitFrame, i: int, f) -> Vector2:
	return fr.drawn_pos(i, f.x, f.y + CamParams.CHEST, float(f.z), SimField.R)


func _dials(a: int, b: int, ticks: int) -> void:
	var T: Array = []
	for m in DIALS:
		T.append({"n": 0, "hard": [0, 0], "violent": 0, "snap": 0, "off": 0, "far": 0, "tin": 0, "tn": 0, "still": 0, "blows": 0, "never": 0, "fsp": [], "fn": 0, "trav": 0.0, "turn": 0})
	for sd in range(a, b):
		var su: Dictionary = PLAYS.duplicate(true)
		su["aiLevel"] = LEVELS[(sd - 1000) % 3]
		su = WorldDefault.apply(su, sd, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, sd, {"p1": false, "p2": true}, su)
		S.out.fx.clear()
		S.out.feed.clear()
		var pad := Pad.new()
		pad.seed = sd * 31
		var R: Array = []
		var Q: Array = []
		for m in DIALS:
			var g: SplitRig = _rig(S, true)
			g.lunge_gentle = int(m[1])
			g.pile_top_speed = float(m[2])
			R.append(g)
			Q.append({"prev": null, "cutp": false, "v": Vector2.ZERO, "ht": -99, "big": false, "snap": -100.0, "ema": 0.0, "ds": 0, "seen": {}})
		var last: int = -99
		var ox: float = float(S.fighters[0].x)
		var oy: float = float(S.fighters[0].y)
		for t in range(ticks):
			SimCore.step(S, [_intent(S, pad, t), null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			var P = S.fighters[0]
			var sp: float = Vector2(SimWrap.sdx(ox, P.x), float(P.y) - oy).length() / VW * 60.0
			ox = float(P.x)
			oy = float(P.y)
			if P.rush != null or (P.hd != null and int(P.hd.at) != 0) or (sp > 0.3 and (P.state == "free" or P.state == "charging")):
				last = t
			var d: int = 0 if t - last <= 15 else 1
			var came := false
			for e in ev:
				if String(SplitRig._ef(e, "type", "")) == "cue" and String(SplitRig._ef(e, "kind", "")) == "horde_pack":
					came = true
			for i in range(R.size()):
				var g: SplitRig = R[i]
				var q: Dictionary = Q[i]
				var o: Dictionary = T[i]
				g.step(S, VW, VH, ev)
				var fr: SplitFrame = g.current()
				var z: float = float(fr.cam_z[0])
				o.n += 1
				var fight: bool = false
				for k in range(SimHorde.seats, SimHorde.placeEnd()):
					if g._in_reach(S, k):
						fight = true
						break
				var c: Vector2 = _drawn_at(fr, 0, P)
				if c.x < 0.0 or c.x > VW or c.y < 0.0 or c.y > VH:
					o.off += 1
				if c.x < 0.15 * VW or c.x > 0.85 * VW or c.y < 0.125 * VH or c.y > 0.875 * VH:
					o.far += 1
				var tg: int = int(S.horde.mark[0]) if DirHorde.hasTarget(P) else -1
				if tg >= SimHorde.seats and not S.fighters[tg].out and absf(SimWrap.sdx(P.x, S.fighters[tg].x)) <= 30.0 * CamParams.BODY_H:
					o.tn += 1
					var qt: Vector2 = _drawn_at(fr, 0, S.fighters[tg])
					if qt.x >= 0.0 and qt.x <= VW and qt.y >= 0.0 and qt.y <= VH:
						o.tin += 1
				for k in range(SimHorde.seats, SimHorde.placeEnd()):
					var W = S.fighters[k]
					var qw: Vector2 = _drawn_at(fr, 0, W)
					var wi: bool = not W.out and qw.x >= 0.0 and qw.x <= VW and qw.y >= 0.0 and qw.y <= VH
					if not W.out and int(W.hd.phase) == 3:
						if not q.seen.has(k):
							q.seen[k] = [0, 0]
						q.seen[k] = [int(W.hd.at), int(q.seen[k][1]) + (1 if wi else 0)]
					elif q.seen.has(k):
						if came and int(q.seen[k][0]) <= S.tick:
							o.blows += 1
							if int(q.seen[k][1]) == 0 and not wi:
								o.never += 1
						q.seen.erase(k)
				var v := Vector2.ZERO
				if q.prev != null and not fr.cut and not bool(q.cutp):
					v = Vector2(SimWrap.sdx(float(q.prev.cam_x[0]), float(fr.cam_x[0])), float(fr.cam_y[0]) - float(q.prev.cam_y[0])) * z / VW * 60.0
					var zs: float = absf(log(z / float(q.prev.cam_z[0])))
					o.trav += v.length() / 60.0
					if v.length() < 6e-4 and zs < 1e-6:
						o.still += 1
					if fight:
						o.fn += 1
						o.fsp.append(v.length())
					q.ema += (v.x - float(q.ema)) * (1.0 - exp(-1.0 / 15.0))
					if absf(float(q.ema)) > 0.03:
						var sg: int = 1 if float(q.ema) > 0.0 else -1
						if int(q.ds) != 0 and sg != int(q.ds):
							o.turn += 1
						q.ds = sg
					var acc: float = (v - q.v).length()
					if acc > 0.183:
						if t - int(q.ht) > 10:
							o.hard[d] += 1
							q.big = false
						if acc > 0.5 and not bool(q.big):
							q.big = true
							o.violent += 1
						q.ht = t
					if g.poc_snap_t > float(q.snap):
						if g.poc_snap_t - float(q.snap) > 0.18:
							o.snap += 1
						q.snap = g.poc_snap_t
				q.cutp = fr.cut
				q.v = v
				q.prev = fr.duplicate()
		SimCore.dispose(S)
	for i in range(DIALS.size()):
		var o: Dictionary = T[i]
		var m: float = o.n / 3600.0
		var f: Array = o.fsp
		f.sort()
		var q := func(p: float) -> float: return 0.0 if f.is_empty() else float(f[clampi(int(p * float(f.size() - 1) + 0.5), 0, f.size() - 1)])
		var over := func(x: float) -> float: return 0.0 if f.is_empty() else 100.0 * float(f.filter(func(s): return s > x).size()) / float(f.size())
		print("DIAL " + JSON.stringify({"name": DIALS[i][0], "min": m, "hard_did": o.hard[0] / m, "hard_not": o.hard[1] / m, "violent": o.violent / m, "snaps": o.snap / m, "off": o.off, "far_pct": 100.0 * o.far / o.n, "target": 100.0 * o.tin / maxf(o.tn, 1), "blows": o.blows, "never": o.never, "still": 100.0 * o.still / o.n, "turns": o.turn / m, "travel": o.trav / m, "fight_pct": 100.0 * o.fn / o.n, "fight_p50": q.call(0.5), "fight_p90": q.call(0.9), "fight_p99": q.call(0.99), "fight_max": q.call(1.0), "fight_over1": over.call(1.0), "fight_over2": over.call(2.0)}))


## reveal-high: one player flown fast (the sim held) over the ground, at 8 body heights, at 60, and climbing from 8 to 60. Low, the reveal opens out as it always
## has; high, it never does, the picture keeps its size and stays level; climbing past REVEAL_HIGH a reveal on ends, eased (no step). --reveal-old puts the old way back (it must fail).
func _reveal_rows() -> void:
	var old: bool = OS.get_cmdline_user_args().has("--reveal-old")
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": true}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var x0: float = float(A.x)
	var v: float = 5000.0
	var ghi: float = -1.0e9
	for j in range(1000):
		ghi = maxf(ghi, WorldTerrain.groundY(S, SimWrap.wrap(x0 + v * float(j) / 60.0)))
	for run in [["level at 8 body heights", 8.0, 8.0], ["level at 60 body heights", 60.0, 60.0], ["climbing from 8 to 60 body heights", 8.0, 60.0]]:
		var rig: SplitRig = _rig(S, true)
		rig.reveal_high = not old
		var ref: SplitRig = _rig(S, true)
		ref.reveal_high = false
		var same := true
		var wmax := 0.0
		var pmax := 0.0
		var smin := 1.0
		var step := 0.0
		var rw_prev: float = -1.0
		var w_hi := 0.0   # the most the reveal is open once he is past REVEAL_HIGH, climbing
		var w_at := -1.0
		for j in range(600):
			var h: float = lerpf(float(run[1]), float(run[2]), smoothstep(100.0, 220.0, float(j)))
			A.x = SimWrap.wrap(x0 + v * float(j) / 60.0)
			A.y = WorldTerrain.groundY(S, float(A.x)) + h * CamParams.BODY_H   # (over the ground under him: his height is the reveal's own measure)
			A.vx = v
			A.vy = 0.0
			A.face = 1.0
			if j == 0:
				rig.reset(S, VW, VH)
				ref.reset(S, VW, VH)
			rig.step(S, VW, VH, [])
			ref.step(S, VW, VH, [])
			if ref.reveal_shots <= 1 and absf(rig.reveal_w - ref.reveal_w) > 1e-9:
				same = false   # (the first reveal: with the ceiling off a second one starts high up 8 s later, which is the point)
			var fr: SplitFrame = rig.current()
			wmax = maxf(wmax, rig.reveal_w)
			pmax = maxf(pmax, absf(float(fr.pitch)))
			var hd: float = (float(A.y) - WorldTerrain.groundY(S, float(A.x))) / CamParams.BODY_H
			if hd > CamParams.REVEAL_HIGH:
				if w_at < 0.0:
					w_at = rig.reveal_w
				w_hi = maxf(w_hi, rig.reveal_w)
			if j > 60 and h > 40.0:
				var feet: Vector2 = fr.drawn_pos(0, float(A.x), float(A.y), float(A.z), SimField.R)
				var head: Vector2 = fr.drawn_pos(0, float(A.x), float(A.y) + CamParams.BODY_H, float(A.z), SimField.R)
				smin = minf(smin, (feet - head).length() / VH)
			if rw_prev >= 0.0 and not fr.cut:
				step = maxf(step, absf(rig.reveal_w - rw_prev))
			rw_prev = rig.reveal_w
		if int(run[1]) == 8 and int(run[2]) == 8:
			ok(wmax > 0.9, "reveal-high, %s: the reveal opens as it always has (opened to %.2f, tilted %.1f degrees)" % [run[0], wmax, pmax])
		elif int(run[1]) == 60:
			ok(wmax == 0.0 and pmax == 0.0 and smin >= CamParams.R_READ * 0.95, "reveal-high, %s: no reveal (opened to %.2f), level (tilted %.1f degrees), the fighter %.1f%% of the height at least (the line %.1f%%)" % [run[0], wmax, pmax, 100.0 * smin, 95.0 * CamParams.R_READ])
		else:
			ok(w_at > 0.0 and same, "reveal-high, %s: a reveal under way as he passes %d body heights (%.2f open there) plays out as it does without the ceiling, every tick of it %s" % [run[0], int(CamParams.REVEAL_HIGH), w_at, "the same" if same else "NOT the same"])
	SimCore.dispose(S)


## curve-one-fade: one player low down is the flat sum's picture to the digit, as before curve-one (a whole match's camera, every tick, with the switch on and
## off, while he keeps under POC_CURVE_ONE_FROM body heights: the gates' pad, seed 1000, and pileon-town-night-1p's place, planet 7); and the fade is in: held at
## 20 body heights the two differ. (pileon-town-night-1p read 3 at 1024x768 with the globe's sum low down, against 2 with the flat one: Tools' bisect.)
func _one_low() -> void:
	var bad: PackedStringArray = PackedStringArray()
	var n := 0
	for setup in [[1000, -1], [1, 7]]:
		var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), int(setup[0]), true)
		if int(setup[1]) > 0:
			su["planet"] = int(setup[1])
			su["touch"] = 3
		var S := SimCore.createSim()
		SimCore.newMatch(S, int(setup[0]), {"p1": false, "p2": true}, su)
		S.out.fx.clear()
		S.out.feed.clear()
		var pad := Pad.new()
		pad.seat = 0
		pad.seed = int(setup[0]) * 31
		var R: Array = []
		for on in [true, false]:
			var g: SplitRig = _rig(S, true)
			g.curve_one = on and not one_old
			R.append(g)
		for t in range(1800):
			SimCore.step(S, [_intent(S, pad, t), null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			var c: Array = []
			for g in R:
				g.step(S, VW, VH, ev)
				var fr: SplitFrame = g.current()
				c.append([float(fr.cam_x[0]), float(fr.cam_y[0]), float(fr.cam_z[0]), float(fr.globe)])
			var h: float = (float(S.fighters[0].y) - WorldTerrain.groundY(S, S.fighters[0].x)) / CamParams.BODY_H
			if h < CamParams.POC_CURVE_ONE_FROM - 0.5 and not S.fighters[0].out:
				n += 1
				if c[0] != c[1] and bad.size() < 4:
					bad.append("seed %d tick %d at %.1f body heights: %s against %s" % [int(setup[0]), t, h, str(c[0]), str(c[1])])
			elif h >= CamParams.POC_CURVE_ONE_FROM - 0.5:
				break
		SimCore.dispose(S)
	# held at 20 body heights, the fade is part way in: the two sums differ
	var su2: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	su2["planetSize"] = "small"
	var S2 := SimCore.createSim()
	SimCore.newMatch(S2, 1000, {"p1": false, "p2": true}, su2)
	for t in range(240):
		SimCore.step(S2, [null, null])
		S2.out.fx.clear()
		S2.out.feed.clear()
	var A = S2.fighters[0]
	var x0: float = float(A.x)
	var g0: float = WorldTerrain.groundY(S2, x0)
	var gl: Array = []
	var cams: Array = []
	for on in [true, false]:
		var g: SplitRig = _rig(S2, true)
		g.curve_one = on and not one_old
		for i in range(300):
			A.x = SimWrap.wrap(x0 + 6.0 * sin(float(i) / 40.0) * CamParams.BODY_H)
			A.y = g0 + 20.0 * CamParams.BODY_H
			if i == 0:
				g.reset(S2, VW, VH)
			g.step(S2, VW, VH, [])
		gl.append(float(g.current().globe))
		cams.append([float(g.current().cam_x[0]), float(g.current().cam_y[0])])
	SimCore.dispose(S2)
	var mid: bool = gl[0] > SimField.R * 1.01 and gl[1] == 0.0 and cams[0] != cams[1]
	ok(n > 600 and bad.is_empty() and mid, "one, low down: under %.0f body heights one player's picture is the flat sum's to the digit, curve-one on or off (%d ticks of two matches)%s; at 20 body heights the globe's comes in part way (radius %.0f against the planet's %.0f)" % [CamParams.POC_CURVE_ONE_FROM, n, "" if bad.is_empty() else ": NOT " + "; ".join(bad), gl[0], SimField.R])


## curve-one: one player flown high (the sim held) at 50, 100 and 150 body heights on the small planet, drifting about his box, a dash each way, and a climb.
## The camera's own sum is where he is drawn (within a pixel), he is never drawn off the picture, and he is drawn in the middle 70% by 75% as often as low down.
## --one-old puts the flat sum back (it must fail).
func _one_high() -> void:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1000, true)
	su["planetSize"] = "small"
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1000, {"p1": false, "p2": true}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var x0: float = float(A.x)
	var g0: float = WorldTerrain.groundY(S, x0)
	for up in HIGH:
		var rig: SplitRig = _rig(S, true)
		rig.curve_one = rig.curve_one and not one_old
		var miss := 0.0
		var off := 0
		var mid := 0
		var n := 0
		for i in range(900):
			var dash: float = 12.0 * (smoothstep(300.0, 330.0, float(i)) - smoothstep(560.0, 600.0, float(i)))
			A.x = SimWrap.wrap(x0 + (6.0 * sin(float(i) / 40.0) + dash) * CamParams.BODY_H)
			A.y = g0 + (up + 3.0 * sin(float(i) / 29.0)) * CamParams.BODY_H
			A.vx = 0.0
			A.vy = 0.0
			if i == 0:
				rig.reset(S, VW, VH)
			rig.step(S, VW, VH, [])
			if i < 60:
				continue
			var fr: SplitFrame = rig.current()
			var y: float = float(A.y) + CamParams.CHEST
			var d: Vector2 = fr.drawn_pos(0, A.x, y, float(A.z), SimField.R)
			miss = maxf(miss, (fr.screen_pos(0, A.x, y, float(A.z)) - d).length())
			n += 1
			if d.x < 0.0 or d.x > VW or d.y < 0.0 or d.y > VH:
				off += 1
			if d.x >= 0.15 * VW and d.x <= 0.85 * VW and d.y >= 0.125 * VH and d.y <= 0.875 * VH:
				mid += 1
		ok(miss <= 1.0 and off == 0 and mid >= n * 98 / 100, "one, high up: at %d body heights on the small planet, the camera's sum misses where he's drawn by %.1f px (at most 1), off the picture %d ticks, in the middle %d of %d" % [int(up), miss, off, mid, n])
	SimCore.dispose(S)


## The refocus row: a Pile-On with the kept target on, stopped every 45 ticks. With the sim held, the picture is let come to rest, the player's mark
## is put on each other enemy in the fight in turn, and the picture is read for 90 ticks; then the mark is put back and the fight goes on.
func _refocus_row() -> void:
	var n := 0            # switches that made the picture move by over 1% of the width
	var n0 := 0           # ... from true rest
	var hard := 0         # ... with a tick over the limit
	var worst := 0.0      # the most speed gained or lost in a tick, widths a second
	var far := 0.0
	var rest := 0         # ... not at rest after 90 ticks
	var lim: float = CamParams.POC_ACC * CamParams.POC_GIVE / 60.0
	DirInterrupt.data().target.enabled = true
	# three more seeds since the calmer pack of 2026-12-15 (4 switches on the first three, 8 before)
	for seed in [1000, 1004, 1011, 1002, 1005, 1006]:
		var su: Dictionary = PLAYS.duplicate(true)
		su["aiLevel"] = "medium"
		su = WorldDefault.apply(su, seed, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
		var pad := Pad.new()
		pad.seed = seed * 31
		var rig: SplitRig = _rig(S, true)
		for t in range(1500):
			SimCore.step(S, [_intent(S, pad, t), null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			rig.step(S, VW, VH, ev)
			if t < 180 or t % 45 != 0 or not DirHorde.hasTarget(S.fighters[0]) or not rig._poc_ok or S.horde.over != 0:
				continue
			var mine: int = int(S.horde.mark[0])
			for k in range(SimHorde.seats, SimHorde.placeEnd()):
				var f = S.fighters[k]
				if k == mine or f.out or int(f.hd.phase) < 1 or int(f.hd.phase) > 5:
					continue
				S.horde.mark[0] = mine
				var last := Vector2.ZERO
				for i in range(240):
					if i == 239:
						last = Vector2(float(rig.current().cam_x[0]), float(rig.current().cam_y[0]))
					rig.step(S, VW, VH, [])
				S.horde.mark[0] = k
				var fr: SplitFrame = rig.current()
				var x0: float = float(fr.cam_x[0])
				var y0: float = float(fr.cam_y[0])
				var px: float = x0
				var py: float = y0
				var v: Vector2 = Vector2(SimWrap.sdx(last.x, x0), y0 - last.y) * float(fr.cam_z[0]) / VW * 60.0   # (the pace it has already: a landscape shot can be ending just then)
				var from_rest: bool = v.length() < 0.001
				var most := 0.0
				for i in range(90):
					rig.step(S, VW, VH, [])
					fr = rig.current()
					var z: float = float(fr.cam_z[0])
					var v1 := Vector2(SimWrap.sdx(px, float(fr.cam_x[0])), float(fr.cam_y[0]) - py) * z / VW * 60.0
					most = maxf(most, maxf(absf(v1.x - v.x), absf(v1.y - v.y)))
					v = v1
					px = float(fr.cam_x[0])
					py = float(fr.cam_y[0])
				var d: float = Vector2(SimWrap.sdx(x0, px), py - y0).length() * float(fr.cam_z[0]) / VW
				if d > 0.01:
					n += 1
					n0 += int(from_rest)
					far = maxf(far, d)
					worst = maxf(worst, most)
					if most > lim * 1.05:
						hard += 1
					if v.length() > 0.01:
						rest += 1
			S.horde.mark[0] = mine
		SimCore.dispose(S)
	DirInterrupt.data().target.enabled = false
	ok(n0 >= 5 and hard == 0 and rest == 0, "refocus: of %d target switches that move the picture (%d of them from true rest, to %.2f of its width), %d start or stop harder than its limit (the most in a tick %.3f widths a second, the limit %.3f), %d not at rest in 1.5 s" % [n, n0, far, hard, worst, lim, rest])


## The angle row: one player, stopped every 300 ticks. With the sim held the picture is let come to rest, then an angled shot comes in and goes again.
func _angle_row() -> void:
	var n := 0          # shots that moved the picture up or down by over 1% of its height
	var hard := 0       # ... with a tick over the limit
	var worst := 0.0    # the most speed gained or lost in a tick, widths a second
	var far := 0.0      # the furthest one moved the picture, of its height
	var lim: float = CamParams.POC_ACC * CamParams.POC_GIVE / 60.0
	for seed in [1000, 1004]:
		var su: Dictionary = PLAYS.duplicate(true)
		su["aiLevel"] = "medium"
		su = WorldDefault.apply(su, seed, true)
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
		var pad := Pad.new()
		pad.seed = seed * 31
		var rig: SplitRig = _rig(S, true)
		for t in range(1501):
			SimCore.step(S, [_intent(S, pad, t), null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			rig.step(S, VW, VH, ev)
			if t == 0 or t % 300 != 0 or not rig._poc_ok or S.horde.over != 0:
				continue
			for way in [8.0, -8.0]:
				for i in range(240):
					rig.step(S, VW, VH, [])
				var y0: float = float(rig.current().cam_y[0])
				var py: float = y0
				var v := 0.0
				var most := 0.0
				var d := 0.0
				for i in range(240):
					# in over 27 ticks, held for 93, out over 27
					rig.pitch_deg = way * minf(clampf(float(i) / 27.0, 0.0, 1.0), clampf(float(147 - i) / 27.0, 0.0, 1.0))
					rig.step(S, VW, VH, [])
					var fr: SplitFrame = rig.current()
					var z: float = float(fr.cam_z[0])
					var v1: float = (float(fr.cam_y[0]) - py) * z / VW * 60.0
					most = maxf(most, absf(v1 - v))
					v = v1
					py = float(fr.cam_y[0])
					d = maxf(d, absf(py - y0) * z / VH)
				rig.pitch_deg = 0.0
				far = maxf(far, d)
				if d > 0.01:
					n += 1
					worst = maxf(worst, most)
					if most > lim * 1.05:
						hard += 1
		SimCore.dispose(S)
	ok(n >= 4 and hard == 0, "angle: of %d angled shots that move the picture up or down (to %.2f of its height), %d start or stop harder than its limit (the most in a tick %.3f widths a second, the limit %.3f)" % [n, far, hard, worst, lim])


## The wind-up and blows rows, over the three gate runs and 1011 (on main's data the three have no wind-up begun outside the picture).
func _wind_rows(rs: Array) -> void:
	var wind := 0
	var wmin := 0.0
	var blows := 0
	var unseen := 0
	var least := 9999
	for r in rs:
		wind += int(r.wind)
		wmin += float(r.n) / 3600.0
		blows += int(r.blows)
		unseen += int(r.unseen)
		least = mini(least, int(r.seen_min))
	ok(wind == 0, "wind-up: over gate 1000 to 1002 and 1011 (%.1f minutes) the picture moved for a wind-up %d times (%.1f a minute)" % [wmin, wind, float(wind) / maxf(wmin, 1e-6)])
	ok(blows >= 30 and unseen == 0, "blows: of %d enemy blows at the player, %d came from an enemy never in the picture (the least shown first: %d ticks)" % [blows, unseen, least])


## The idle row: no flight slots against flight slots made and nothing carried, each run told which it is. Two seeds: the bodies' middle, which
## once counted the parked slots, is read only by the landscape and angled shots, and 1004 has one at once on main's data (1000 has none there).
func _idle_row() -> void:
	var first: Array = []   # each seed's first tick the two pictures differ, -1 never
	var staged: bool = true
	var said: String = ""
	for seed in [1000, 1004]:
		var i_off: Dictionary = _run(seed, "gate", false, true, 1200, false, true, false)
		var i_on: Dictionary = _run(seed, "gate", false, true, 1200, false, false, true)
		staged = staged and int(i_off.bodies) == SimHorde.placeEnd() and int(i_on.bodies) > SimHorde.placeEnd() and int(i_off.carried) == 0 and int(i_on.carried) == 0
		said = "%d bodies against %d, %d and %d carried" % [i_on.bodies, i_off.bodies, i_on.carried, i_off.carried]
		var at: int = -1 if i_on.frames.size() == i_off.frames.size() else 0
		for t in range(mini(i_on.frames.size(), i_off.frames.size())):
			if i_on.frames[t] != i_off.frames[t]:
				at = t
				break
		first.append(at)
	ok(staged and first == [-1, -1], "idle: with the flight slots made and nothing carried, the picture is the same as with none (gate 1000 and 1004, 1200 ticks each; first different tick %s, -1 is never; %s)" % [str(first), said])


func _carry_rows() -> void:
	var tag := "carry"
	var diff := 0
	var n := 0
	var foc := 0
	var cases: Array = [[1000, "gate", true, 1], [1000, "gate", true, 2], [1001, "gate", true, 1], [1002, "gate", true, 1], [1000, "gate", false, 1], [1001, "gate", false, 2], [1000, "two", true, 1], [1000, "two", false, 1]]
	for c in cases:
		var r: Dictionary = _pair(int(c[0]), String(c[1]), bool(c[2]), int(c[3]))
		var what := "%s %d %s, switch %s, fall %d: carried %d -> %d at tick %d, %d ticks the same after it%s%s%s" % [tag, c[0], c[1], "on" if c[2] else "off", c[3], r.k, r.j, r.t0, r.after, (" (landed at tick %d)" % r.land_t) if r.landed else "", (", the matches part at tick %d, after the landing (Simulation's slot order at a landing)" % r.parted) if r.parted >= 0 else "", ", it was the focus" if r.focus else ""]
		n += 1
		if r.focus:
			foc += 1
		if neg:
			if not r.ok and r.why.begins_with("the pictures differ") or r.why.begins_with("the focus"):
				diff += 1
			print("      " + what + ((": " + r.why) if r.why != "" else ""))
			continue
		ok(r.ok and r.k >= 0 and bool(r.landed) and (int(r.parted) < 0 or int(r.parted) > int(r.land_t)), what + ((": " + r.why) if r.why != "" else ""))
	if neg:
		ok(diff > 0, "negative control: with the handover undone, %d of %d carries change the picture (any is a pass)" % [diff, n])
	else:
		ok(foc > 0, "carry: %d of %d carried bodies were a seat's focus at their carry" % [foc, n])


## box_min: the least share of the time in the middle box. The three gate seeds read 0.97 (the EP, 2026-12-17): with the rear third judged on
## arrival (Encounter's play.rear) gate 1001 read 97.1%, two short stretches (0.67 s and 0.4 s) of the player hovering still near the top
## of the picture while it held the pack below in view, never off it; over seeds 1000 to 1015 the mean was 99.6% with the rule on and 99.8% off,
## every other seed 99.2% or more. One seed at the edge of 98%, not a loss of calm.
## layout-calm-normal (SplitRig.layout_calm_normal): Reduce flashing off, reducedLayoutCalm on in both arms. In the flash clip's own scatter scene
## (render/tools/flash_capture.gd pileon2scatter: its pads, planet 7, touch 3) the open split never swings its divider to swap the sides with the
## switch on (they swap unseen once the panes are one view, as with Reduce flashing on); with it off it does (the negative control). The swing
## across the bright hill and the night sky made pileon-scatter-night-2p read 4 with Reduce flashing off. And a one-on-one is the same picture
## with the switch on as off.
func _scatter_swings(seed: int, on: bool) -> Dictionary:
	var hook := FlashCapture.new(null)
	var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, seed, true)
	su["planet"] = 7
	su["touch"] = 3
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": false}, RenderTileGround.setup_of(su))
	S.out.fx.clear()
	S.out.feed.clear()
	hook._pads = [FlashCapture.PadMix.new(0, seed * 31), FlashCapture.PadMix.new(1, seed * 31 + 7)]
	lcn = 1 if on else 0
	var rig: SplitRig = _rig(S, true)
	var swings := 0
	var was := false
	var opened := 0
	for t in range(1500):
		SimCore.step(S, hook._pileon_in(S, "pileon2scatter", t) + [null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		rig.step(S, VW, VH, ev)
		var sw: bool = float(rig.swing_t) >= 0.0
		if sw and not was:
			swings += 1
		was = sw
		if rig.current().sep >= 0.999:
			opened += 1
		if S.horde.over != 0:
			break
	var r := {"swings": swings, "holds": rig.layout_calm_holds, "lc": rig._lc_on(), "open": opened, "horde": S.hordeOn}
	SimCore.dispose(S)
	return r


func _lcn_rows(_kept: bool) -> void:
	var was_n: bool = normal_mode
	var was_l: int = lcn
	normal_mode = true
	var on_sw := 0
	var off_sw := 0
	var lc := true
	var open := 0
	for seed in [3, 4]:
		var on: Dictionary = _scatter_swings(seed, true)
		var off: Dictionary = _scatter_swings(seed, false)
		lc = lc and bool(on.lc) and not bool(off.lc) and bool(on.horde)
		on_sw += int(on.swings)
		off_sw += int(off.swings)
		open += int(on.open)
		print("      layout-calm-normal, the scatter scene, seed %d: divider swings %d with the switch on (calm holds %d), %d off; the split open %d ticks" % [seed, on.swings, on.holds, off.swings, on.open])
	ok(lc, "layout-calm-normal: in a two-player Pile-On with Reduce flashing off the calm acts with the switch on, and not off")
	ok(open > 0 and on_sw == 0, "layout-calm-normal: the scatter scene's open split never swings its divider with Reduce flashing off (%d swings over seeds 3 and 4, %d ticks open)" % [on_sw, open])
	ok(off_sw > 0, "layout-calm-normal, negative control: with the switch off the divider swings (%d)" % off_sw)
	lcn = 1
	var d_on: Dictionary = _run(1000, "", false, true, 1200, true)
	lcn = 0
	var d_off: Dictionary = _run(1000, "", false, true, 1200, true)
	ok(d_on.frames == d_off.frames and not bool(d_on.lc), "layout-calm-normal: inert in a one-on-one: the same picture with the switch on as off, Reduce flashing off (1200 ticks)")
	normal_mode = was_n
	lcn = was_l


func _rows(tag: String, r: Dictionary, box_min: float = 0.98) -> void:
	var mins: float = maxf(float(r.n) / 3600.0, 1e-6)
	var close2 := 0
	for a in range(1, r.moved.size()):
		if int(r.moved[a]) - int(r.moved[a - 1]) < 120:
			close2 += 1
	ok(int(r.off) == 0 and float(r.box) >= box_min * float(r.n), "%s off: never off the picture (%d ticks), in the middle box %.1f%% of the time (at least %.0f%%)" % [tag, r.off, 100.0 * r.box / maxf(r.n, 1), 100.0 * box_min])
	ok(r.moved.size() / mins <= 6.0 and close2 == 0, "%s focus: changes you didn't cause that move the picture %.1f a minute, %d inside 2 s of the last (and %.1f a minute after a knock-out or a target you took, eased)" % [tag, r.moved.size() / mins, close2, r.earned / mins])
	ok(_max10(r.drift) <= 4, "%s drift: at most %d turns in any 10 s (%d in all)" % [tag, _max10(r.drift), r.drift.size()])
	ok(exp(float(r.zmax)) <= 1.2 + 1e-3 and _max10(r.zoom) <= 2, "%s zoom: at most %.0f%% in a second, at most %d turns in any 10 s (where it gave way to keep a body at the edge, %d times: at most %.0f%% in a second)" % [tag, 100.0 * (exp(float(r.zmax)) - 1.0), _max10(r.zoom), r.gives, 100.0 * (exp(float(r.gmax)) - 1.0)])
	ok(int(r.cuts) == 0, "%s cuts: %d" % [tag, r.cuts])
	ok(int(r.brk) == 0, "%s still: after 5 s in the boxes the picture panned on %d ticks" % [tag, r.brk])
	if CamPlaces.piece("wholeBody"):
		ok(float(r.fol) <= FOLLOW_MAX and float(r.fol_back) <= FOLLOW_BACK and float(r.fol_dv) <= CamParams.POC_ACC * CamParams.POC_GIVE / 60.0 * 1.05, "%s still: with him in the resting box past 5 s (%d ticks), the picture followed his box in force by %.4f of the height (at most %.2f), %.4f of it back again (at most %.3f), its pace changing by %.3f widths a second in a tick" % [tag, r.fol_n, r.fol, FOLLOW_MAX, r.fol_back, FOLLOW_BACK, r.fol_dv])


## --roof (Game Design's rulings 2026-12-11 section 1, Camera's row): World's roof send and pack landing on (in memory: WorldBrunt.setRoof and
## setPackLand; the data files untouched), the game's own Pile-On alone with the gate pad. Each roof contact (the first building_hit on a house
## by a body sent with the roof mark, once a flight) is read in the player's picture that tick: the contact (the body's x, the hit's height,
## the house's face depth) inside the picture counts. Also read: the body's chest, how far past the bottom edge a miss is, and whether the
## body was the seat's focus when it was sent. Seen (Game Design's rulings 2026-12-11 section 8c): the contact point inside the picture on the
## contact tick or within the next SEEN_TICKS; the line (90%) is on seen.
func _roof_run(seed: int, calm: bool, ticks: int, look: bool = true) -> Dictionary:
	DirInterrupt.data().target.enabled = false
	var su: Dictionary = PLAYS.duplicate(true)
	su["aiLevel"] = LEVELS[posmod(seed - 1000, 3)]
	su = WorldDefault.apply(su, seed, true)
	var S := SimCore.createSim()
	SimCore.newMatch(S, seed, {"p1": false, "p2": true}, su)
	S.out.fx.clear()
	S.out.feed.clear()
	var pad := Pad.new()
	pad.seat = 0
	pad.seed = seed * 31
	var rig: SplitRig = _rig(S, calm)
	rig.roof_look = look
	var r := {"n": 0, "in": 0, "seen": 0, "chest": 0, "foc": 0, "foc_in": 0, "below": 0, "sends": 0, "vr": 0.0, "ve": 0.0, "zr": 0.0, "lines": PackedStringArray()}
	var prev: SplitFrame = null
	var win_to: int = -1
	var watch: Array = []   # [x, y, z, contact tick, seed line index]: a contact not in the picture on its tick, watched SEEN_TICKS more
	r["drops"] = []
	r["asides"] = []
	r["capped"] = 0
	r["react"] = 0
	r["shk_max"] = 0.0
	var steps: Array = []    # the last 10 ticks' [pan, zoom] steps (screens and e-folds a tick), for the reaction read
	var shk_prev: float = 0.0
	var pend: Array = []     # [contact tick, line index, shake before, shake at the contact, pan mean before, zoom mean before]
	var seen: Dictionary = {}
	var sent_foc: Dictionary = {}
	var sent_t: Dictionary = {}
	for t in range(ticks):
		SimCore.step(S, [_intent(S, pad, t), null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		var foc_pre: int = int(rig._poc_focus[0])
		rig.step(S, VW, VH, ev)
		var fr: SplitFrame = rig.current()
		if prev != null and not fr.cut and fr.mode == "merged" and prev.mode == "merged":
			var zc: float = float(fr.cam_z[0])
			var v: float = Vector2(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0])) * zc / VW, (float(fr.cam_y[0]) - float(prev.cam_y[0])) * zc / VH).length() * 60.0
			var zv: float = absf(log(zc / float(prev.cam_z[0]))) * 60.0
			if t <= win_to:
				r.vr = maxf(float(r.vr), v)
				r.zr = maxf(float(r.zr), zv)
			else:
				r.ve = maxf(float(r.ve), v)
		var st_pan: float = 0.0
		var st_zoom: float = 0.0
		if prev != null and not fr.cut:
			st_pan = Vector2(SimWrap.sdx(float(prev.cam_x[0]), float(fr.cam_x[0])) * float(fr.cam_z[0]) / VW, (float(fr.cam_y[0]) - float(prev.cam_y[0])) * float(fr.cam_z[0]) / VH).length()
			st_zoom = absf(log(float(fr.cam_z[0]) / float(prev.cam_z[0])))
		var shk_now: float = float(fr.shake[0]) if fr.shake.size() > 0 else 0.0
		var sim_k: float = 0.0
		for e in ev:
			if e.type == "shake":
				sim_k = maxf(sim_k, float(e.k))
		for i in range(pend.size() - 1, -1, -1):
			var pd: Array = pend[i]
			if t == int(pd[0]) + 1:
				var rose: bool = shk_now > float(pd[2]) + 0.5 or float(pd[3]) > float(pd[2]) + 0.5
				var pan_jump: bool = st_pan > 3.0 * maxf(float(pd[4]), 0.002)
				var zoom_jump: bool = st_zoom > 3.0 * maxf(float(pd[5]), 0.0005)
				if rose or pan_jump or zoom_jump:
					r.react += 1
				r.shk_max = maxf(float(r.shk_max), maxf(shk_now, float(pd[3])))
				r.lines[int(pd[1])] = String(r.lines[int(pd[1])]) + "; after: shake %.1f -> %.1f -> %.1f%s, pan step %.4f (%.4f before), zoom step %.5f (%.5f before)%s" % [float(pd[2]), float(pd[3]), shk_now, (" (sim shake k %.0f at the contact, %.0f after)" % [float(pd[6]), sim_k]) if sim_k > 0.0 or float(pd[6]) > 0.0 else "", st_pan, float(pd[4]), st_zoom, float(pd[5]), " REACTS" if (rose or pan_jump or zoom_jump) else ""]
				pend.remove_at(i)
		prev = fr.duplicate()
		for i in range(watch.size() - 1, -1, -1):
			var w: Array = watch[i]
			var qw: Vector2 = fr.screen_pos(0, float(w[0]), float(w[1]), float(w[2]))
			if qw.x >= 0.0 and qw.x <= VW and qw.y >= 0.0 and qw.y <= VH:
				r.seen += 1
				r.lines[int(w[4])] = String(r.lines[int(w[4])]) + ", seen %d ticks after" % (t - int(w[3]))
				watch.remove_at(i)
			elif t - int(w[3]) >= SEEN_TICKS:
				watch.remove_at(i)
		for e in ev:
			if e.type == "launch_depth":
				var v: int = int(e.victim)
				if v >= SimHorde.seats and v < S.fighters.size() and S.fighters[v].splashed.has(WorldBrunt.MARK_ROOF):
					sent_foc[v] = v == foc_pre
					sent_t[v] = t
					r.sends += 1
					win_to = maxi(win_to, t + int(ceil(float(e.dur) * 60.0)) + 60)
				continue
			if e.type != "building_hit":
				continue
			var a: int = int(e.actor)
			var bi: int = int(e.b)
			if a < SimHorde.seats or a >= S.fighters.size() or bi < 0 or bi >= S.buildings.size():
				continue
			var F = S.fighters[a]
			if not WorldBrunt.isHouse(S.buildings[bi]) or not F.splashed.has(WorldBrunt.MARK_ROOF):
				continue
			var key: String = "%d/%d" % [a, int(F.launchN)]
			if seen.has(key):
				continue
			seen[key] = true
			var q: Vector2 = fr.screen_pos(0, F.x, float(e.y), float(e.z))
			var qc: Vector2 = fr.screen_pos(0, F.x, float(F.y) + CamParams.CHEST, float(F.z))
			var inside: bool = q.x >= 0.0 and q.x <= VW and q.y >= 0.0 and q.y <= VH
			var foc: bool = bool(sent_foc.get(a, false))
			r.n += 1
			if inside:
				r.in += 1
				r.seen += 1
			else:
				watch.append([F.x, float(e.y), float(e.z), t, r.lines.size()])
				if q.y > VH:
					r.below += 1
			if qc.x >= 0.0 and qc.x <= VW and qc.y >= 0.0 and qc.y <= VH:
				r.chest += 1
			if foc:
				r.foc += 1
				if inside:
					r.foc_in += 1
			var P0 = S.fighters[0]
			var drop_bh: float = (float(P0.y) + CamParams.CHEST - float(e.y)) / CamParams.BODY_H
			var aside_bh: float = absf(SimWrap.sdx(P0.x, F.x)) / CamParams.BODY_H
			r.drops.append(drop_bh)
			r.asides.append(aside_bh)
			if drop_bh <= 10.0 and aside_bh <= 10.0:
				r.capped += 1
			var pm := 0.0
			var zm := 0.0
			for sp in steps:
				pm += float(sp[0]) / float(steps.size())
				zm += float(sp[1]) / float(steps.size())
			var sim_k0: float = 0.0
			for e2 in ev:
				if e2.type == "shake":
					sim_k0 = maxf(sim_k0, float(e2.k))
			pend.append([t, r.lines.size(), shk_prev, shk_now, pm, zm, sim_k0])
			r.lines.append("      seed %d tick %d (sent %d): contact at %.2f, %.2f of the picture (chest %.2f, %.2f), %s%s, %.1f bh aside and %.1f bh below the seat, house depth %.0f, mode %s" % [seed, t, int(sent_t.get(a, -1)), q.x / VW, q.y / VH, qc.x / VW, qc.y / VH, "in" if inside else "OUT", ", the focus" if foc else "", absf(SimWrap.sdx(P0.x, F.x)) / CamParams.BODY_H, (float(P0.y) + CamParams.CHEST - float(e.y)) / CamParams.BODY_H, float(e.z), fr.mode])
		steps.append([st_pan, st_zoom])
		if steps.size() > 10:
			steps.pop_front()
		shk_prev = shk_now
	SimCore.dispose(S)
	return r


func _roof_rows(seeds: Array, ticks: int) -> void:
	WorldBrunt.setRoof(true)
	WorldBrunt.setPackLand(true)
	var cfgs: Array = [[true, true], [true, false]] if seeds.size() > 11 else [[true, true], [true, false], [false, false]]
	for cfg in cfgs:
		var calm: bool = bool(cfg[0])
		var tot := {"n": 0, "in": 0, "seen": 0, "chest": 0, "foc": 0, "foc_in": 0, "below": 0, "sends": 0, "capped": 0, "react": 0}
		var drops: Array = []
		var asides: Array = []
		var shk_max := 0.0
		var vr := 0.0
		var ve := 0.0
		var zr := 0.0
		for seed in seeds:
			var r: Dictionary = _roof_run(int(seed), calm, ticks, bool(cfg[1]))
			for k in tot.keys():
				tot[k] = int(tot[k]) + int(r[k])
			drops.append_array(r.drops)
			asides.append_array(r.asides)
			shk_max = maxf(shk_max, float(r.shk_max))
			vr = maxf(vr, float(r.vr))
			ve = maxf(ve, float(r.ve))
			zr = maxf(zr, float(r.zr))
			for l in r.lines:
				print(l)
		var tag: String = ("calm on, roof look " + ("on" if cfg[1] else "off")) if calm else "calm off"
		print("      roof %s: %d sends, %d contacts over %d runs of %d ticks; in the picture %d (%.0f%%), seen within %d ticks %d (%.0f%%), past the bottom edge %d; chest in %d; the focus at its send %d (in %d); the picture's fastest pan %.2f screens a second from a send to 1 s past its contact, %.2f elsewhere; fastest zoom there %.2f e-folds a second" % [tag, tot.sends, tot.n, seeds.size(), ticks, tot.in, 100.0 * float(tot.in) / maxf(float(tot.n), 1.0), SEEN_TICKS, tot.seen, 100.0 * float(tot.seen) / maxf(float(tot.n), 1.0), tot.below, tot.chest, tot.foc, tot.foc_in, vr, ve, zr])
		drops.sort()
		asides.sort()
		print("      roof %s: contact depth below the seat median %.1f bh (%.1f to %.1f), aside median %.1f bh; inside the cap (at most 10 bh below and aside of the seat at the contact) %d of %d (%.0f%%); the camera reacts on the tick after a contact (shake up, or a pan or zoom step over 3 times the 10 ticks before) %d of %d, the largest shake %.1f" % [tag, float(drops[drops.size() / 2]) if drops.size() > 0 else 0.0, float(drops[0]) if drops.size() > 0 else 0.0, float(drops[drops.size() - 1]) if drops.size() > 0 else 0.0, float(asides[asides.size() / 2]) if asides.size() > 0 else 0.0, tot.capped, tot.n, 100.0 * float(tot.capped) / maxf(float(tot.n), 1.0), tot.react, tot.n, shk_max])
		if calm and bool(cfg[1]):
			ok(tot.n > 0 and float(tot.seen) >= 0.9 * float(tot.n), "roof: with the calm camera, %d of %d roof contacts seen (in the picture on the contact tick or within %d after; %.0f%%; the line 90%%), %d on the tick" % [tot.seen, tot.n, SEEN_TICKS, 100.0 * float(tot.seen) / maxf(float(tot.n), 1.0), tot.in])
	WorldBrunt.setRoof(false)
	WorldBrunt.setPackLand(false)


func _init() -> void:
	_np_off()
	var kept: bool = bool(DirInterrupt.data().target.enabled)   # the data's kept target, read before a run sets its own: the gate, stand and two-player rows play with it
	flight = OS.get_cmdline_user_args().has("--flight")
	if OS.get_cmdline_user_args().has("--lcn"):   # the layout-calm-normal rows alone
		_lcn_rows(kept)
		print("pile_calm_check: layout-calm-normal rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	neg = OS.get_cmdline_user_args().has("--negative-control")
	if OS.get_cmdline_user_args().has("--roof") or OS.get_cmdline_user_args().has("--roof-quick"):
		if OS.get_cmdline_user_args().has("--roof-quick"):
			_roof_rows([1], 1200)
		else:
			var sd: Array = [1]
			for i in range(1000, 1010 + (11 if OS.get_cmdline_user_args().has("--roof-wide") else 0)):
				sd.append(i)
			_roof_rows(sd, 3600)
		print("pile_calm_check: roof %s" % ["passed" if fails == 0 else "FAILED"])
		quit(1 if fails > 0 else 0)
		return
	wind_back = OS.get_cmdline_user_args().has("--wind-move")
	two_old = OS.get_cmdline_user_args().has("--two-old")
	lead_old = OS.get_cmdline_user_args().has("--lead-old")
	two_halves = OS.get_cmdline_user_args().has("--two-halves")
	if OS.get_cmdline_user_args().has("--two"):
		_two_rows(kept)
		print("pile_calm_check: two rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	focus_old = OS.get_cmdline_user_args().has("--refocus-old")
	angle_old = OS.get_cmdline_user_args().has("--angle-old")
	if OS.get_cmdline_user_args().has("--sweep"):
		_sweep_rows()
		print("pile_calm_check: sweep rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--angle"):
		_angle_row()
		print("pile_calm_check: angle row %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--tilt"):
		_tilt_rows()
		print("pile_calm_check: tilt rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--dials"):
		var ca := 1000
		var cb := 1012
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--from="):
				ca = int(x.substr(7))
			if x.begins_with("--to="):
				cb = int(x.substr(5))
		_dials(ca, cb, 3600)
		quit(0)
		return
	one_old = OS.get_cmdline_user_args().has("--one-old")
	if OS.get_cmdline_user_args().has("--one") or one_old:
		_one_high()
		_one_low()
		_two_ground()
		print("pile_calm_check: one rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(0 if fails == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--reveal") or OS.get_cmdline_user_args().has("--reveal-old"):
		_reveal_rows()
		print("pile_calm_check: reveal rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(0 if fails == 0 else 1)
		return
	if OS.get_cmdline_user_args().has("--refocus"):
		_refocus_row()
		print("pile_calm_check: refocus row %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--wind"):
		var ws: Array = []
		for seed in [1000, 1001, 1002, 1011]:
			ws.append(_run(seed, "gate", kept, true, TICKS))
		_wind_rows(ws)
		_hard_rows(ws, kept)
		print("pile_calm_check: wind-up rows %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if OS.get_cmdline_user_args().has("--idle"):
		_idle_row()
		print("pile_calm_check: idle row %s" % ("passed" if fails == 0 else "FAILED"))
		quit(1 if fails > 0 else 0)
		return
	if neg or OS.get_cmdline_user_args().has("--carry"):
		_carry_rows()
		print("pile_calm_check: %s %s" % ["negative control" if neg else "carry rows", "passed" if fails == 0 else "FAILED"])
		quit(1 if fails > 0 else 0)
		return
	# inert: a 1v1 and a two-player Pile-On, the switch on against off
	var d_on: Dictionary = _run(1000, "", false, true, 1200, true)
	var d_off: Dictionary = _run(1000, "", false, false, 1200, true)
	ok(d_on.frames == d_off.frames, "inert: a 1v1 is the same picture with the switch on as off (1200 ticks)")
	var two_was: bool = two_old
	two_old = true
	var t_on: Dictionary = _run(1000, "two", kept, true, 1200)
	var t_off: Dictionary = _run(1000, "two", kept, false, 1200)
	two_old = two_was
	ok(t_on.frames == t_off.frames, "inert: with calm-two off, a two-player Pile-On is the same picture with the switch on as off (1200 ticks)")
	_two_rows(kept)
	_lcn_rows(kept)
	var off0: Dictionary = _run(1000, "gate", kept, false, TICKS)
	var rs: Array = []
	for seed in [1000, 1001, 1002]:
		var r: Dictionary = _run(seed, "gate", kept, true, TICKS)
		_rows("gate %d:" % seed, r, 0.97)
		rs.append(r)
		if seed == 1000:
			var mo: float = maxf(float(off0.n) / 3600.0, 1e-6)
			var mc: float = maxf(float(r.n) / 3600.0, 1e-6)
			ok(r.still * off0.n > off0.still * r.n, "gate 1000: comfort: the picture still %.1f%% of the time, against %.1f%% with the switch off" % [100.0 * r.still / maxf(r.n, 1), 100.0 * off0.still / maxf(off0.n, 1)])
			ok(r.drift.size() / mc * 1.5 <= off0.drift.size() / mo, "gate 1000: calmer: the drift turned %.1f times a minute, against %.1f with the switch off" % [r.drift.size() / mc, off0.drift.size() / mo])
	rs.append(_run(1011, "gate", kept, true, TICKS))
	_wind_rows(rs)
	_hard_rows(rs, kept)
	_refocus_row()
	_angle_row()
	_sweep_rows()
	_tilt_rows()
	var so: Dictionary = _run(1000, "stand", kept, false, TICKS)
	var sc: Dictionary = _run(1000, "stand", kept, true, TICKS)
	_rows("stand 1000:", sc)
	ok(sc.still * so.n > so.still * sc.n, "stand 1000: comfort: the picture still %.1f%% of the time, against %.1f%% with the switch off" % [100.0 * sc.still / maxf(sc.n, 1), 100.0 * so.still / maxf(so.n, 1)])
	var rt: Dictionary = _run(1000, "gate", true, true, TICKS)
	ok(float(rt.tin) >= 0.95 * float(rt.tn), "target: with the kept target on, the target in the picture %.1f%% of %d ticks within 30 bh" % [100.0 * rt.tin / maxf(rt.tn, 1), rt.tn])
	if flight:
		ok(carried > 0, "flight: Encounter's carry carried %d felled bodies over the runs" % carried)
	else:
		_idle_row()
		_carry_rows()
	if fails == 0:
		print("pile_calm_check: %d checks passed" % checks)
	else:
		print("pile_calm_check: %d of %d checks FAILED" % [fails, checks])
	quit(1 if fails > 0 else 0)


# ---- calm-sweep: a dash dive into a town and the up-and-down fight after it ----
const SWEEP_FAST: float = 2.0    # the row counts the ticks from the landing on that the picture goes up or down faster than this, heights a second ...
const SWEEP_SHARE: float = 0.5   # ... and with the governor they are at most this share of the switch-off run's (the landing tick itself is the dive's own follow, as fast either way)

## One run: [the most the picture went up or down from the landing on, heights a second; the smallest he was drawn, of the height; ticks he was off the picture; whether the governor ever acted].
func _sweep_run(on: bool) -> Array:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 1, true)
	su["planet"] = 7
	su["touch"] = 3
	var S := SimCore.createSim()
	SimCore.newMatch(S, 1, {"p1": false, "p2": true}, su)
	S.out.fx.clear()
	S.out.feed.clear()
	var pad := Pad.new()
	pad.seat = 0
	pad.seed = 31
	var g: SplitRig = _rig(S, true)
	g.calm_sweep = on
	var A = S.fighters[0]
	var prev: SplitFrame = null
	var landed: int = -1
	var vmax := 0.0
	var fast := 0
	var rmin := 1.0
	var off := 0
	var acted := false
	for t in range(1100):
		var i: SimIntent = _intent(S, pad, t)
		var h: float = (float(A.y) - WorldTerrain.groundY(S, A.x)) / CamParams.BODY_H
		if not A.out and t >= 240:
			if t < 312:
				i = SimIntent.new()
				i.my = 1.0
				i.dash = true
			elif t < 642:
				i = SimIntent.new()
				i.mx = 0.25
			elif h > 1.5 and landed < 0:
				i = SimIntent.new()
				i.my = -1.0
				i.dash = true
			elif landed < 0:
				landed = t
		SimCore.step(S, [i, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		g.step(S, VW, VH, ev)
		var fr: SplitFrame = g.current()
		acted = acted or g._poc_sweeping
		if prev != null and t >= 300 and not fr.cut:
			rmin = minf(rmin, CamParams.BODY_H * float(fr.cam_z[0]) / VH)
			var q: Vector2 = fr.drawn_pos(0, A.x, A.y + CamParams.CHEST, float(A.z), SimField.R)
			if q.x < 0.0 or q.x > VW or q.y < 0.0 or q.y > VH:
				off += 1
			if landed >= 0:
				var vv: float = absf(float(fr.cam_y[0]) - float(prev.cam_y[0])) * float(fr.cam_z[0]) / VH * 60.0
				vmax = maxf(vmax, vv)
				if vv > SWEEP_FAST:
					fast += 1
		prev = fr.duplicate()
	SimCore.dispose(S)
	return [vmax, rmin, off, acted, landed, fast]

func _sweep_rows() -> void:
	var on: Array = _sweep_run(true)
	var no: Array = _sweep_run(false)
	ok(int(on[4]) > 0 and int(no[5]) > 0 and float(int(on[5])) <= SWEEP_SHARE * float(int(no[5])) and float(on[1]) >= CamParams.POC_SWEEP_R - 0.002 and int(on[2]) == 0 and bool(on[3]),
		"sweep: after a dash dive into a town (landed at tick %d), the picture went up or down faster than %.1f heights a second on %d ticks, against %d with the switch off (at most %.0f%% of them; the fastest %.2f and %.2f); he was drawn at least %.3f of the height (at least %.3f); off the picture %d ticks" % [int(on[4]), SWEEP_FAST, int(on[5]), int(no[5]), 100.0 * SWEEP_SHARE, float(on[0]), float(no[0]), float(on[1]), CamParams.POC_SWEEP_R, int(on[2])])
	ok(not bool(no[3]), "sweep, off: with the switch off the governor never acted")


# ---- the height tilt (CamParams.HT_*): one player held at set heights, and a climb and a dive ----
const TILT_HEIGHTS: Array = [0.0, 2.0, 4.0, 6.0, 8.0, 10.0, 15.0, 20.0, 25.0, 30.0, 40.0, 50.0]
const TILT_GROUND: Dictionary = {"small": 25.0, "medium": 45.0}   # ground still in the picture this high with the 15-degree cap (the plan: about 29 and 53)
const TILT_CAPS: Array = [15.0, 22.5, 30.0]   # the cap dial's steps (Orb's playtest of 2026-12-19: 22.5 the start, 30 one press on, 15 the old start), in order of size
const TILT_CAP_HEIGHTS: Array = [5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0, 50.0, 60.0, 70.0, 80.0, 90.0, 100.0, 120.0]
const TILT_CAP_GROUND: Dictionary = {"small": [25.0, 40.0, 60.0], "medium": [45.0, 70.0, 100.0]}   # ... ground still in the picture at least this high at each step, with the horizon held at 0.80 (2026-12-19: 30, 50, 70 and 50, 90, 120 read)   # ... ground still in the picture at least this high at each step (the plan's sum: about 24, 29, 48 and 42, 53, 88)

## A ground point as Rendering's globe draws it on pane 0 (bend.gdshaderinc globe_place: depth is an angle round the planet too; a point
## whose direction is under 0.05 is dropped), or null.
static func _tilt_pt(fr: SplitFrame, x: float, y: float, z: float):
	var R: float = SimField.R
	var a: float = SimWrap.sdx(float(fr.cam_x[0]), x) / R
	var b: float = z / R
	if cos(b) * cos(a) < 0.05:
		return null
	var q: Vector2 = SplitFrame.project(float(fr.cam_x[0]), float(fr.cam_y[0]), float(fr.cam_z[0]), float(fr.pitch), VW, VH, x, y, z - float(fr.focus_z[0]), R, float(fr.focus_z[0]))
	return q

## The horizon: the highest drawn ground point straight back from three places across the picture, a share of the height from the top (over 1: none in it).
static func _tilt_horizon(S: SimState, fr: SplitFrame) -> float:
	var best: float = 1.0e9
	var zoom: float = float(fr.cam_z[0])
	var zmax: float = minf(RenderLook.FOG_FAR, SimField.R * acos(0.05))
	for sx in [-0.4, 0.0, 0.4]:
		var xs: float = SimWrap.wrap(float(fr.cam_x[0]) + sx * VW / zoom)
		var g: float = maxf(WorldTerrain.groundY(S, xs), WorldWater.SEA_LEVEL)
		var zd: float = 0.0
		while zd < zmax:
			var q = _tilt_pt(fr, xs, g, -zd)
			if q != null and q.x >= 0.0 and q.x <= VW and q.y < best:
				best = q.y
			zd += 25.0 * (1.0 + zd / 4000.0)
	return best / VH

## A flat place on land near x: the ground within 3,000 units either way is within 120 units of it, and no sea.
static func _tilt_flat(S: SimState, x: float) -> float:
	for k in range(0, 4000):
		for sg in [1.0, -1.0]:
			var xs: float = SimWrap.wrap(x + sg * float(k) * 64.0)
			var g: float = WorldTerrain.groundY(S, xs)
			var good: bool = true
			var j: float = -3000.0
			while j <= 3000.0 and good:
				var xj: float = SimWrap.wrap(xs + j)
				if WorldTerrain.seaAt(S, xj) or absf(WorldTerrain.groundY(S, xj) - g) > 120.0:
					good = false
				j += 100.0
			if good:
				return xs
	return x

## One player held at each of TILT_HEIGHTS (eased there over 150 ticks, read on the last of 360), or flown on a path (h of the tick), with the tilt on
## or off and the cap given. Returns {per height or per tick readings, frames}.
func _tilt_run(size: String, on: bool, cap: float, path: Callable = Callable(), heights: Array = TILT_HEIGHTS) -> Dictionary:
	var su: Dictionary = WorldDefault.apply(PLAYS.duplicate(true), 11762653, false)
	su["planetSize"] = size
	var S := SimCore.createSim()
	SimCore.newMatch(S, 11762653, {"p1": false, "p2": true}, su)
	for t in range(240):
		SimCore.step(S, [null, null])
		S.out.fx.clear()
		S.out.feed.clear()
	var A = S.fighters[0]
	var x0: float = _tilt_flat(S, float(A.x))
	var g0: float = WorldTerrain.groundY(S, x0)
	var rig: SplitRig = _rig(S, true)
	rig.height_tilt = on
	rig.ht_cap = cap
	rig.reset(S, VW, VH)
	var out: Dictionary = {"held": [], "ticks": [], "cams": [], "R": SimField.R}
	var n: int = heights.size() * 360 if path.is_null() else int(path.call(-1))
	var hp: float = 0.0
	for j in range(n):
		var H: float
		if path.is_null():
			var k: int = j / 360
			H = lerpf(hp, float(heights[k]), smoothstep(0.0, 150.0, float(j % 360)))
			if j % 360 == 359:
				hp = float(heights[k])
		else:
			H = float(path.call(j))
		A.x = x0
		A.vy = (g0 + H * CamParams.BODY_H - float(A.y)) * 60.0 if j > 0 else 0.0
		A.y = g0 + H * CamParams.BODY_H
		A.vx = 0.0
		A.face = 1.0
		rig.step(S, VW, VH, [])
		var fr: SplitFrame = rig.current()
		out.cams.append([float(fr.cam_x[0]), float(fr.cam_y[0]), float(fr.cam_z[0]), float(fr.pitch)])
		var ch: Vector2 = SplitFrame.project(float(fr.cam_x[0]), float(fr.cam_y[0]), float(fr.cam_z[0]), float(fr.pitch), VW, VH, float(A.x), float(A.y) + CamParams.CHEST, float(A.z) - float(fr.focus_z[0]), SimField.R, float(fr.focus_z[0]))
		if path.is_null():
			if j % 360 == 359:
				out.held.append({"h": float(heights[j / 360]), "ht": rig.ht, "pitch": float(fr.pitch), "hz": _tilt_horizon(S, fr), "chest": ch.y / VH,
					"box": [minf(rig._poc_sy0(), CamParams.CB_Y0) if rig._cb_on() else rig._poc_sy0(), rig._poc_sy1()]})
		else:
			out.ticks.append({"h": H, "ht": rig.ht, "pitch": float(fr.pitch), "cut": fr.cut, "chest": ch / Vector2(VW, VH)})
	SimCore.dispose(S)
	return out

## The climb and the dive: 2 s on the ground, up to 50 body heights at 20 a second, 5 s there, down at 66 a second, 5 s on the ground.
static func _tilt_path(j: int) -> float:
	if j < 0:
		return 120.0 + 150.0 + 300.0 + 46.0 + 300.0
	if j < 120:
		return 0.0
	if j < 270:
		return 50.0 * float(j - 120) / 150.0
	if j < 570:
		return 50.0
	if j < 616:
		return maxf(50.0 - 66.0 * float(j - 570) / 60.0, 0.0)
	return 0.0

func _tilt_rows() -> void:
	# (calm-brawl: hovering, he rests higher in his taller box, and the horizon a few pixels higher with him: 0.766 at 8 body heights over the small planet)
	var near: float = 0.045 if CamPlaces.piece("calmBrawl") else 0.03
	for size in ["small", "medium"]:
		var o: Dictionary = _tilt_run(size, true, CamParams.HT_CAP)
		var lines: Array = []
		var level := true
		var held := true
		var boxed := true
		var ground := true
		for e in o.held:
			lines.append("%.0f bh: tilt %.1f, horizon %.3f, chest %.3f" % [e.h, e.ht, e.hz, e.chest])
			if e.h <= 2.0 and (e.ht != 0.0 or e.pitch != 0.0):
				level = false
			if e.ht > 0.0 and e.ht < CamParams.HT_CAP - 0.5 and absf(e.hz - CamParams.HT_HORIZON) > near:
				held = false
			if e.ht == 0.0 and e.hz > CamParams.HT_HORIZON + 0.03:
				held = false
			if e.h <= float(TILT_GROUND[size]) and e.hz > 1.0:
				ground = false
			if e.chest < float(e.box[0]) - 0.05 or e.chest > float(e.box[1]) + 0.05:
				boxed = false
		var said: String = "; ".join(lines)
		ok(level, "tilt, %s planet (radius %.0f): level at 0 and 2 body heights | %s" % [size, o.R, said])
		ok(held, "tilt, %s planet: the horizon held at %.2f of the height, within %.3f, wherever the tilt is under its cap of %.0f" % [size, CamParams.HT_HORIZON, near, CamParams.HT_CAP])
		ok(ground, "tilt, %s planet: ground still in the picture at %.0f body heights and below" % [size, float(TILT_GROUND[size])])
		ok(boxed, "tilt, %s planet: the player's chest inside his still box, 0.05 of room, at every height" % size)
	# the climb and the dive, on the small planet
	var c: Dictionary = _tilt_run("small", true, CamParams.HT_CAP, _tilt_path)
	var top := 0.0
	var vdn := 0.0
	var vup := 0.0
	var acc := 0.0
	var cuts := 0
	var off := 0
	var at_land := 0.0
	var back := -1
	var prev_v := 0.0
	for j in range(1, c.ticks.size()):
		var e: Dictionary = c.ticks[j]
		var v: float = (float(e.ht) - float(c.ticks[j - 1].ht)) * 60.0
		top = maxf(top, float(e.ht))
		vdn = maxf(vdn, v)
		vup = maxf(vup, -v)
		if j > 1:
			acc = maxf(acc, absf(v - prev_v) * 60.0)
		prev_v = v
		if bool(e.cut):
			cuts += 1
		var q: Vector2 = e.chest
		if q.x < 0.0 or q.x > 1.0 or q.y < 0.0 or q.y > 1.0:
			off += 1
		if j == 616:
			at_land = float(e.ht)
		if j > 616 and back < 0 and float(e.ht) < 0.5:
			back = j - 616
	ok(vdn <= CamParams.HT_RATE + 0.05 and vup <= CamParams.HT_RATE_BACK + 0.05 and acc <= CamParams.HT_ACC_BACK * 1.02 + 0.05 and cuts == 0 and off == 0 and back >= 0 and back <= 90,
		"tilt, a climb to 50 body heights and a dive back (small planet): the tilt up to %.1f degrees, tipping at most %.1f a second down and %.1f back up, its speed changing at most %.1f a second each second; %d cuts; the player off the picture %d ticks; %.1f degrees at the landing, level (under 0.5) %d ticks after it" % [top, vdn, vup, acc, cuts, off, at_land, back])
	# ground in the picture against height at each step of the cap dial, both planets: the highest held height with ground in it
	for size in ["small", "medium"]:
		var tops: Array = []
		var said: PackedStringArray = PackedStringArray()
		for cap in TILT_CAPS:
			var o: Dictionary = _tilt_run(size, true, cap, Callable(), TILT_CAP_HEIGHTS)
			var gtop := 0.0
			var row: PackedStringArray = PackedStringArray()
			for e in o.held:
				if float(e.hz) <= 1.0:
					gtop = maxf(gtop, float(e.h))
				row.append("%.0f %.2f" % [e.h, e.hz])
			tops.append(gtop)
			said.append("cap %.1f: ground to %.0f body heights (height and horizon: %s)" % [cap, gtop, ", ".join(row)])
		var good: bool = true
		for k in range(TILT_CAPS.size()):
			if float(tops[k]) < float(TILT_CAP_GROUND[size][k]) or (k > 0 and float(tops[k]) < float(tops[k - 1])):
				good = false
		ok(good, "tilt, %s planet, the cap's steps: %s (at least %s)" % [size, "; ".join(said), str(TILT_CAP_GROUND[size])])
	# switch off, and the cap at 0: level, and the same picture to the digit
	var f0: Dictionary = _tilt_run("small", false, CamParams.HT_CAP)
	var f1: Dictionary = _tilt_run("small", true, 0.0)
	var flat := true
	for e in f0.held:
		if float(e.pitch) != 0.0:
			flat = false
	ok(flat and f0.cams == f1.cams, "tilt, off: with the switch off the picture is level at every height, and with the cap at 0 it is the same picture to the digit (%d ticks)" % f0.cams.size())
