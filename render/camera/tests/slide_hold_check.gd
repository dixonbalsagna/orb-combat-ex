extends SceneTree
## slide-hold (docs/camera/pending/slide-hold): somebody a player finishes along the ground in a Pile-On stops in the picture. Game Design's row
## (docs/design/rulings-2026-12-22.md section 16): the whole body in the picture from a quarter second before the stop to a quarter after, without a break; the
## player whole and at least 8 in 100 of the height; on 8 in 10 of all of them. One player, big planets 7, 4, 5 and 9, the same fight with it and without.
##   bash tools/godot-run.sh --headless --path . --script res://render/camera/tests/slide_hold_check.gd -- [--planets=7,4] [--size=big] [--long] [--old] [--jump] [--keep]
## --long: with the long slide (horde.json juggle.finish.line.slide) on. Without it, today's sends.
## --old asks the same with the move off: with --long, the first row must fail. --jump puts the picture over there in one tick: the pace's row must fail.
## --keep: the picture doesn't let go when the player goes for somebody else: that row must fail.
## A finish that isn't whole prints a MISS line with what the picture needed, what the player left it and what it got, and WHY counts them by reason.
## Fights are added until the player went for somebody else LETS times; those extra ones count for that row and for the player's rows only.
## --blind: no room for enemies about to hit the player: the staged rows must fail. --no-pace: one beyond 8 bh isn't looked out for: the real fights' row must fail. --snap: that room is
## given in one tick: both rows on the way back must fail. The 8 in 10 is asked of the slide that ships: with --long it is a row, without it a line.
## Nothing here knows a house in front of the body, nor what is drawn on the screen over it.
const VW := 1280.0
const VH := 720.0
const PANEL_X := 0.24       # how far the panels at the top left reach into the picture ...
const PANEL_Y := 0.64       # ... and down it
const BH := 75.0
const DIP := 0.9        # body heights: a body that lies farther than this under the place the picture was told, in the last EDGE ticks of its slide, is one of those the next line is for (over 94 finishes 2, 2.18 and 3.76: one had met a house 4 ticks after leaving)
const DIP_JOLT := 0.03  # widths a tick: ... the picture's pace up or down changes by no more than this on those ticks, and the bottom edge cuts none of them
const EDGE := 15        # ticks: a quarter second
const HABITS: Array = ["toward", "toward", "toward", "down"]
const SECOND_MOST := 2      # Game Design allows (section 16): the second staged case out on the first 2 of its 12 ticks ...
const LATE_MOMENTS := 1     # ... and in real fights one enemy, over all the planets, that begins its wind-up outside the picture anyway,
const LATE_TICKS := 4       # ... out for this many ticks more than without the move
const TWO_LEAST := 70.0     # ... with two players on one picture, whoever sent them ...
const TWO_APART := 15.0     # ... and a gap between the two that is said, not failed
const SET_ONE := 85.0       # the bars of 29 December (the EP, set before the run): of the finishes the picture sets off for, so many of a hundred whole, with one player ...
const SET_TWO := 75.0       # ... with two ...
const SET_ALL := 65.0       # ... and it sets off for at least so many of a hundred of all
const WHOLE_LEAST := 80.0   # ... whole about the stop, of a hundred finishes in all, with today's slide and with the long one ...
const TALL_LEAST := 0.08    # ... the player's height, of the picture's (section 16)
const JOLT := 0.094         # ... the most the picture's pace may change in a tick, widths (the EP's line for a throw)
const FAST := 0.045         # ... and the most of the width the move itself may go in a tick
const LET_TURN := 15        # ... ticks from the player's blow at somebody else until the picture is on its way back ...
const LET_BACK := 45        # ... and until it's back
const LETS := 10            # times that has to have happened ...
const MORE := 30            # ... within this many extra fights
const ENDS := 40            # finishes with one player that have to be counted: fights are added until they are ...
const ADDED := 12           # ... at most this many
var failed := 0
var rows := 0
var old := false
var jump := false
var long := false
# for each arm, 0 with it and 1 without
var ends: Array = [[], []]    # each finish: [whole about the stop, body heights from the player as it stops, body heights across, ticks from leaving to the stop, edge lost over, rolled, planet]
var skipped: Dictionary = {}
var own: Array = [0, 0, 0.0, 1.0e9, 0.0]    # with it: ticks, the player not whole, how much wider than without it at most, their least height, the widest
var small := 0                # ticks under TALL_LEAST that aren't so without it
var pace: Array = [0.0, 0.0]
var fast := 0.0
var turned := 0               # moves that went back before the stop
var told: Array = []          # how far off the first answer was, body heights
var walk_us: Array = []
var near_by: Array = [0, 0, 0]   # the last 75 ticks: how many had an enemy winding up at the player, about to, only near
var near_n := 0
var near_last: Array = []
var keep := false
var paced := true           # --no-pace: an enemy beyond 8 bh isn't looked out for, and the real fights' row must fail
var open_ := -1.0         # --open=12: the picture opens 12 in 100 for each stop it opens for: the row for its width must fail (0: it never opens)
var deep: Array = [0, 0, 0.0]   # of the finishes farther than DIP under the place told: how many, how many the bottom edge cut in their last EDGE ticks, and the most the picture's pace up or down changed on those
var sag := false           # --sag: the picture is told each stop six body heights too high: the row for the bottom edge must fail (with --jump the one for the pace too)
var dips: Array = []      # for each finish the picture had set off for: how far under the place it was told the body lay at most, in the last EDGE ticks of the slide
var opened := 0           # finishes it opened for
var pumps: Array = [0.0, false, 0]   # the opening a tick ago, whether it has gone back since the slide began, and how often it went out again after that
var no_low := false        # --no-low: the picture goes down for the stop alone, not for a dip the body rolls through just before it
var no_lead := false       # --no-lead: the enemies' room is asked for where they are, not where they'll be when it's there: the row for them winding up must fail
var inner := false         # --inner: the move reckons with the camera's own picture, not the wider one that's drawn, as until the thirteenth cut
var snap := false          # --snap: the room for enemies is given in one tick, and the two rows on the way back must fail
var lates: Array = []      # real fights: each wind-up begun outside the picture without the move, that the move kept out longer: {planet, seats, pace, k, from, far, n, first}
var far_side: Array = [[0, 0, {}], [0, 0, {}]]   # real fights with one player, with two: ticks an enemy on the far side winds up at a player with the picture over by 2 bh or more, how many the picture without the move shows, and the wind-ups
var twos: Array = []       # with two players on one picture, each finish: [whole about the stop, the same without the move, who sent it, body heights from them, the picture set off for it, the stop within reach of both players as the body stopped]
var gone_: Dictionary = {} # ... and those not counted, by reason
var enough := ENDS         # --count=N: fights are added until so many finishes are counted (for a share, not a row)
var no_floor := false      # --floor=off: without lens-floor, whatever swing.json says (how much of the count that rule takes)
var hid: Array = [[0, 0, 0], [0, 0, 0]]   # for each arm: ticks, the player under the panels, the same with a slide in hand
var shift := 0             # --seeds=N: every fight's seed that much higher: other fights than the ones a line was drawn from
var far_too := false       # --far: a stop out of reach is gone for as well, as until the nineteenth cut
var parts := {}            # what came with a tick on which a sent body moved otherwise than the walk ahead said: {what: ticks}
var part_n: Array = [0, 0, 0]   # ticks compared, ticks otherwise, lines printed
var soon_ := -1             # --soon=N: looks out N ticks ahead instead of CamParams.SLD_SOON
var stale: Array = [0, 0.0]        # ticks with no slide in hand on which the move still says it is over for one, and the most of it, body heights
var two_fast: Array = [0, 0.0, 0]   # with two players: ticks the move went anywhere, the most of the width it went in one, and how many of them over FAST
var winds: Array = [0, 0, 0]   # ticks an enemy winds up at a player with a slide in hand, how many of them the move alone takes it out of the picture, how many with the picture over by 2 bh or more
var blind := false            # --blind: the move doesn't look out for enemies about to hit the player, and the staged row must fail
var more := false             # an extra fight: the player never stands and watches
var why: Dictionary = {}
var threats: Array = [0, 0]   # ticks a pack body winds up at the player with a slide in hand, and how many of them the move alone takes it out of the picture
var nothing := 0              # moves that set off and never showed the whole body about the stop
var waits: Array = []         # ticks between the first asking whether it fits and setting off
var lets: Array = []          # each time the player goes for somebody else with the picture over: [ticks until it's on its way back, ticks until it's back; -1 never]


var stays := false      # --stays: slide-stays on as well, whatever the data says: every row with it
var one_only := false   # --one-only: only the rows that the slide camera does nothing with two players
var no_at := false      # --no-at: the control for slide_at: as if the frame said nothing of the move
var at_n := [0, 0.0, 0.0, 0, 0.0]   # slide_at: pictures with the picture over, the most px it is out across and up, pictures of the other camera with any, the most px over
var at_film := {}       # ... planet 4, seed 1440 (--planets=4 --seeds=500): tick: px over; the body the films show left at 2504?
const AT_FILM := {2556: 336.0, 2592: 317.0}   # the films of 29 December, today against new, whole pixels


func _init() -> void:
	var planets := PackedStringArray(["7", "4", "5", "9"])
	var size := "big"
	for a in OS.get_cmdline_user_args():
		old = old or a == "--old"
		no_at = no_at or a == "--no-at"
		jump = jump or a == "--jump"
		keep = keep or a == "--keep"
		blind = blind or a == "--blind"
		paced = paced and a != "--no-pace"
		snap = snap or a == "--snap"
		inner = inner or a == "--inner"
		no_lead = no_lead or a == "--no-lead"
		far_too = far_too or a == "--far"
		if a.begins_with("--seeds="):
			shift = int(a.substr(8))
		if a.begins_with("--count="):
			enough = maxi(int(a.substr(8)), ENDS)
		no_low = no_low or a == "--no-low"
		foe_only = foe_only or a == "--foe-only"
		one_only = one_only or a == "--one-only"
		no_back = no_back or a == "--no-back"
		sag = sag or a == "--sag"
		no_floor = no_floor or a == "--floor=off"
		if a.begins_with("--open="):
			open_ = 0.01 * float(a.substr(7))
		if a.begins_with("--soon="):
			soon_ = int(a.substr(7))
		long = long or a == "--long"
		stays = stays or a == "--stays"
		if a.begins_with("--planets="):
			planets = a.substr(10).split(",", false)
		if a.begins_with("--size="):
			size = a.substr(7)
	DirInterrupt.data().target.enabled = true
	DirFinish.force = 1
	if long:
		DirFinish.cfg().line.slide.enabled = true
		DirFinish.cfg().line.slide.set = "near"
		WorldTrench.setOn(true)
		WorldTrench.setSized(true)
	if one_only:
		_one_only(size)
		print("slide_hold_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
		quit(1 if failed > 0 else 0)
		return
	if foe_only:
		_foe(size)
		_foe_own(size, false)
		_foe_own(size, true)
		_foe_leap(size)
		quit(1 if failed > 0 else 0)
		return
	for p in planets:
		for n in range(2):
			_fight(int(p), size, n)
	var added := 0
	while S_jug and ends[0].size() < enough and added < (ADDED if enough == ENDS else 60):   # (the planets hold more or fewer finishes a fight as the game changes)
		_fight(int(planets[added % planets.size()]), size, 100 + added)
		added += 1
	print("ADDED FIGHTS for %d finishes: %d, %d finishes in all" % [ENDS, added, ends[0].size()])
	var kept: Array = [ends.duplicate(true), skipped.duplicate(), told.duplicate(), why.duplicate()]
	more = true
	var extra := 0
	while S_jug and lets.size() < LETS and extra < MORE:
		_fight(int(planets[extra % planets.size()]), size, 2 + extra)
		extra += 1
	ends = kept[0]
	skipped = kept[1]
	told = kept[2]
	why = kept[3]
	print("EXTRA FIGHTS for the letting go: %d, %d times in all" % [extra, lets.size()])
	for i in range(2):
		_told(i)
	print("WHY the ones that weren't whole, by the worst tick: %s" % str(why))
	print("FOR NOTHING: %d finishes the picture went over for and never had whole about the stop" % nothing)
	waits.sort()
	print("SET OFF %d times: at once %d, later %d (the wait: middle %d ticks, nine in ten under %d, most %d)" % [waits.size(), waits.count(0), waits.size() - waits.count(0), int(_at(waits.filter(func(q): return q > 0), 0.5)), int(_at(waits.filter(func(q): return q > 0), 0.9)), int(_at(waits, 1.0))])
	print("NOT COUNTED %s" % str(skipped))
	told.sort()
	print("THE FIRST ANSWER was off by, bh: middle %.2f, nine in ten under %.2f, most %.2f (%d finishes)" % [_at(told, 0.5), _at(told, 0.9), _at(told, 1.0), told.size()])
	walk_us.sort()
	print("THE MOVE ITSELF: at most %.4f of the width a tick; went back before the stop %d times. A camera tick with a slide in it, all of the camera: middle %d us, one in a hundred over %d" % [fast, turned, int(_at(walk_us, 0.5)), int(_at(walk_us, 0.99))])
	if ends[0].is_empty() and not S_jug:
		print("slide_hold_check: no finishes: run in Orb's state (juggles are off in this data)")
		quit(0)
		return
	var w: int = ends[0].filter(func(q): return q[0]).size()
	var w1: int = ends[1].filter(func(q): return q[0]).size()
	var n: int = ends[0].size()
	var fit: Array = ends[0].filter(func(q): return q[7])
	print("PARTS: the walk ahead and the match move a sent body otherwise on %d of %d ticks; what else came with those ticks: %s" % [part_n[1], part_n[0], str(parts)])
	print("SWITCHES as this run has them: curve %s, height tilt %s, swing %s, lens-floor %s, near-ground %s, pile-wider %.2f, whole-body %s, finish-room %s, pile-calm %s, calm-brawl %s" % [str(_probe.curve), str(_probe.height_tilt), str(_probe.swing_view), str(_probe.lens_floor), str(_probe.near_ground), _probe.pile_wider, str(_probe.whole_body), str(_probe.finish_room), str(_probe.pile_calm), str(_probe.calm_brawl)])
	for c in [[-99.0, 1.0], [1.0, 3.0], [3.0, 5.0], [5.0, 7.0], [7.0, 99.0], [-99.0, 99.0]]:
		var part: Array = ends[0].filter(func(q): return q[9] > c[0] and q[9] <= c[1])
		var bare: Array = ends[1].filter(func(q): return q[9] > c[0] and q[9] <= c[1])
		print("STOPS %s bh under the player: %d; whole %d, whole and nobody under the panels %d; without the move %d, %d" % ["%.0f to %.0f" % c, part.size(), part.filter(func(q): return q[0]).size(), part.filter(func(q): return q[0] and q[8]).size(), bare.filter(func(q): return q[0]).size(), bare.filter(func(q): return q[0] and q[8]).size()])
	for i in range(2):
		print("PANELS, %s: the player is under them on %d of %d ticks, %d of them with a slide in hand" % ["with it" if i == 0 else "without", hid[i][1], hid[i][0], hid[i][2]])
	var wf: int = fit.filter(func(q): return q[0]).size()
	print("THAT FIT (no bar): of the stops one picture can hold with the player and everybody winding up at them, the whole body is in it about the stop on %d of %d, %.1f in 100" % [wf, fit.size(), 100.0 * wf / maxf(fit.size(), 1.0)])
	var said: String = "the whole body is in the picture from %d ticks before the stop to %d after on %d of %d finishes, %.1f in 100 (at least %.0f; without it %d)" % [EDGE, EDGE, w, n, 100.0 * w / maxf(n, 1.0), WHOLE_LEAST, w1]
	if long:
		print("OF ALL, one player (no row any more; the bar of 28 December): %s" % said)
		var went: Array = ends[0].filter(func(q): return q[10])
		var went_w: int = went.filter(func(q): return q[0]).size()
		ok(n >= ENDS and 100.0 * went_w / maxf(went.size(), 1.0) >= SET_ONE, "one player: of the %d finishes the picture set off for the body is whole about the stop on %d, %.1f in 100 (at least %.0f)" % [went.size(), went_w, 100.0 * went_w / maxf(went.size(), 1.0), SET_ONE])
		ok(n >= ENDS and 100.0 * went.size() / maxf(n, 1.0) >= SET_ALL, "... and it set off for %d of all %d, %.1f in 100 (at least %.0f)" % [went.size(), n, 100.0 * went.size() / maxf(n, 1.0), SET_ALL])
	else:   # (the bar is the slide's that ships: the EP, 28 December)
		print("WITH THE SLIDE CAMERA, bodies sliding as far as they do today (no row, the bar is the long slide's): %s" % said)
	ok(own[0] > 5000 and own[1] == 0, "the player is whole in it on every one of %d ticks (%d not)" % [own[0], own[1]])
	if not old:
		ok(at_n[0] >= 1000 and at_n[1] <= 2.0 and at_n[2] <= 2.0, "slide_at is what the picture is over by against the camera without the move, also between two ticks: at most %.2f px out across and %.2f up on %d pictures (line 2, at least 1000; over by %.0f px at most)" % [at_n[1], at_n[2], at_n[0], at_n[4]])
	ok(own[0] > 5000 and at_n[3] == 0, "... and nothing with the slide camera off (%d pictures say otherwise)" % at_n[3])
	if at_film.has("seen"):
		if at_film.has("left"):
			for k in AT_FILM:
				ok(at_film.has(k) and absf(absf(float(at_film[k])) - float(AT_FILM[k])) <= 2.0, "the filmed fight, tick %d: over by %.0f px; the film says %.0f" % [k, at_film.get(k, 0.0), AT_FILM[k]])
			print("  the filmed fight, tick 2519 to 2521: %s px; the film says 184 at 2520, 20 a tick" % str([at_film.get(2519), at_film.get(2520), at_film.get(2521)]))
		else:
			print("  THE FILMED FIGHT PLAYS DIFFERENTLY HERE (no body leaves at 2504): its figures aren't asked for")
	print("TOLD AND FOUND: in the last %d ticks before a stop the body lies at most %.2f body heights under the place the picture was told; more than %.2f on %d of %d finishes" % [EDGE, dips.max() if not dips.is_empty() else NAN, DIP, deep[0], dips.size()])
	ok(dips.size() >= 20 and deep[1] == 0, "of the %d finishes that end more than %.2f body heights under the place told, the bottom edge cuts %d in their last %d ticks (none; %d finishes looked at, at least 20)" % [deep[0], DIP, deep[1], EDGE, dips.size()])
	ok(dips.size() >= 20 and deep[2] <= DIP_JOLT, "... and the picture's pace up or down changes by %.4f widths a tick at most there (line %.2f)" % [deep[2], DIP_JOLT])
	ok(own[0] > 5000 and small == 0, "... and never under %.0f in 100 of the height for the move (%d ticks; least of all %.1f in 100)" % [100.0 * TALL_LEAST, small, 100.0 * own[3]])
	ok(own[0] > 5000 and own[2] <= 0.08 + 1.0e-6 and pumps[2] == 0, "the picture is at most 8 in 100 wider for it (%.2f; the widest of all %.1f bh), and never goes back and out again for one slide (%d ticks)" % [100.0 * own[2], own[4], pumps[2]])
	ok(n >= ENDS and 100.0 * opened / maxf(n, 1.0) <= 20.0, "... and it opens for %d of %d finishes, %.1f in 100 (over 20 it goes back to Game Design)" % [opened, n, 100.0 * opened / maxf(n, 1.0)])
	ok(own[0] > 5000 and pace[0] <= JOLT, "the picture's pace changes by %.4f widths a tick at most (line %.3f; without it %.4f)" % [pace[0], JOLT, pace[1]])
	ok(n >= ENDS and fast > 0.0 and fast <= FAST, "the move goes %.4f of the width in a tick at most (line %.3f; %d finishes, at least %d)" % [fast, FAST, n, ENDS])
	ok(threats[0] > 100 and threats[1] == 0, "an enemy winding up at the player never leaves the picture for the move (%d of %d such ticks)" % [threats[1], threats[0]])
	for p in planets:
		for c in [[false, "slower"], [true, ""], [true, "slower"]]:
			for n2 in ([0, 1] if c[0] and p == "4" and c[1] == "" else [0]):
				_winds(int(p), size, n2, c[0], c[1])
	ok(winds[0] > 2000 and winds[2] > 200 and winds[1] == 0, "... nor in real fights with two players, and at the slower attack speed with one and with two, one that the picture without the move shows as the wind-up begins (%d of %d ticks of every wind-up; the picture over by 2 bh or more on %d)" % [winds[1], winds[0], winds[2]])
	for u in lates:
		print("  LATE planet %d, %d player(s), %s: body %d began its wind-up on tick %d, %.1f bh outside the picture without the move; out for the move on %d ticks from tick %d" % [u.world, u.seats, u.pace, u.k, u.from, u.far, u.n, u.first])
	ok(winds[0] > 2000 and lates.size() <= LATE_MOMENTS and lates.all(func(u): return u.n <= LATE_TICKS), "... and one that begins it outside that picture comes in later for the move once at most, by %d ticks at most (allowed by Game Design, section 16): %d times, %d ticks at most" % [LATE_TICKS, lates.size(), lates.reduce(func(m, u): return maxi(m, u.n), 0)])
	ok(winds[2] > 200 and stale[0] == 0, "with no slide in hand the move is over for none, also after a split has ended one (%d ticks it says so, by %.1f bh at most)" % [stale[0], stale[1]])
	ok(two_fast[0] > 1000 and two_fast[1] <= FAST, "with two players the move goes %.4f of the width in a tick at most (line %.3f; over it on %d of the %d ticks it went anywhere)" % [two_fast[1], FAST, two_fast[2], two_fast[0]])
	for i in range(2):
		print("FAR SIDE, %s: an enemy on the other side winds up at a player with the picture over by 2 bh or more on %d ticks of %d wind-ups (the picture without the move shows them on %d)" % ["two players" if i == 1 else "one player at the slower speed", far_side[i][0], far_side[i][2].size(), far_side[i][1]])
	_two_told()
	_foe(size)
	_foe_own(size, false)
	_foe_own(size, true)
	_foe_leap(size)
	_leaps_told()
	var late: int = lets.filter(func(q): return q[0] < 0 or q[0] > LET_TURN or q[1] < 0 or q[1] > LET_BACK).size()
	ok(stays or lets.size() >= LETS and late == 0, ("(not asked with --stays: there it stays) " if stays else "") + "the player goes for somebody else with the picture over: on its way back within %d ticks and back within %d, %d of %d times, at least %d (the slowest %d and %d)" % [LET_TURN, LET_BACK, lets.size() - late, lets.size(), LETS, lets.reduce(func(m, q): return maxi(m, q[0]), -1), lets.reduce(func(m, q): return maxi(m, q[1]), -1)])
	_same()
	print("slide_hold_check: %s" % ("%d checks passed" % rows if failed == 0 else "%d of %d FAILED" % [failed, rows]))
	quit(1 if failed > 0 else 0)


var S_jug := false
var _probe: SplitRig   # the last camera built, for its switches


## The offset the frame tells Rendering, beside the one between the two cameras, on the tick and a third of the way to it.
## With two players in the Pile-On the slide camera does nothing: on each of the four planets the game's own against one that is let (sld_two), which must go over, or the row has seen nothing. And when somebody
## joins with the picture over, it goes back eased and is back within SLD_LET ticks and a few.
func _one_only(size: String) -> void:
	var over := [0, 0]   # ticks the picture is over by 1 bh or more: the game's own, the one that's let
	var any: float = 0.0
	for planet in [7, 4, 5, 9]:
		var S: SimState = _setup(planet, size, 0, true)
		var rs: Array = [_rig(S, true), _rig(S, true)]
		rs[0].sld_two = false
		var pads: Array = [{"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}, {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}]
		for t in range(2400):
			if S.horde.over != 0:
				break
			var inps: Array = [null, null, null, null, null]
			for s in range(2):
				S.fighters[s].hp = S.fighters[s].maxhp
				S.fighters[s].ki = maxf(S.fighters[s].ki, 60.0)
				inps[s] = _pad(S, s, pads[s], t)
			SimCore.step(S, inps)
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			for i in range(2):
				rs[i].step(S, VW, VH, ev)
				over[i] += int(rs[i]._sld_by.length() >= BH)
			any = maxf(any, rs[0]._sld_by.length())
		SimCore.dispose(S)
	ok(over[1] > 0, "control: with two players one that's let goes over (%d ticks)" % over[1])
	ok(over[0] == 0 and any <= 0.0, "with two players the picture never goes over for a slide (%d ticks, %.2f units at most)" % [over[0], any])
	var joins: int = 0
	var most: float = 0.0
	var late: int = 0
	for planet in [7, 4, 5, 9]:
		var S: SimState = _setup(planet, size, 0)
		var r: SplitRig = _rig(S, true)
		r.sld_two = false
		var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
		var from: int = -1
		var was := Vector2.ZERO
		for t in range(3600):
			if S.horde.over != 0 or from >= 0 and t - from > CamParams.SLD_LET + 10:
				break
			S.fighters[0].hp = S.fighters[0].maxhp
			S.fighters[0].ki = maxf(S.fighters[0].ki, 60.0)
			SimCore.step(S, [_pad(S, 0, pad, t), null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			if from < 0 and r._sld_by.length() >= 2.0 * BH:
				from = t
				joins += 1
			var it = S.fighters[1].ai
			if from >= 0:
				S.fighters[1].ai = null   # (somebody on the second seat, for the camera alone: the match goes on as it was)
			r.step(S, VW, VH, ev)
			S.fighters[1].ai = it
			if from >= 0:
				most = maxf(most, (r._sld_by - was).length() * r.current().cam_z[0] / VW)
			was = r._sld_by
		late += int(from >= 0 and was.length() > 1.0)
		SimCore.dispose(S)
	ok(joins > 0 and late == 0, "somebody joins with the picture over: it's back within %d ticks (%d times, %d late)" % [CamParams.SLD_LET + 10, joins, late])
	ok(joins > 0 and most <= JOLT, "... and never by more than %.3f of the width a tick (%.4f at most)" % [JOLT, most])


func _slide_at(rs: Array, S: SimState, planet: int, seed_: int) -> void:
	for al in [0.33, 1.0]:
		var g: SplitFrame = rs[0].frame(al)
		var h: SplitFrame = rs[1].frame(al)
		var says: Vector3 = Vector3.ZERO if no_at else g.slide_at(0)
		at_n[3] += int(h.slide_at(0) != Vector3.ZERO or g.slide_at(1) != Vector3.ZERO)
		var is_: float = SimWrap.sdx(h.cam_x[0], g.cam_x[0])
		if absf(is_) * float(g.cam_z[0]) >= 1.0 or says != Vector3.ZERO:
			at_n[0] += 1
			at_n[1] = maxf(at_n[1], absf(is_ - says.x) * float(g.cam_z[0]))
			at_n[2] = maxf(at_n[2], absf(float(g.cam_y[0]) - float(h.cam_y[0]) - g.slide.y * (0.0 if no_at else 1.0)) * float(g.cam_z[0]))
			at_n[4] = maxf(at_n[4], absf(says.x) * float(g.cam_z[0]))
		if al == 1.0 and planet == 4 and seed_ == 1440:
			at_film["seen"] = true
			if S.tick == 2510 and rs[0]._sld.any(func(e): return e.k == 6):
				at_film["left"] = true
			at_film[S.tick] = says.x * float(g.cam_z[0])


func ok(c: bool, what: String) -> void:
	rows += 1
	failed += int(not c)
	print("%s %s" % ["ok  " if c else "FAIL", what])


static func _at(l: Array, q: float) -> float:
	return -1.0 if l.is_empty() else float(l[mini(int(q * l.size()), l.size() - 1)])


func _told(i: int) -> void:
	var gaps: Array = ends[i].map(func(q): return q[1])
	var wide: Array = ends[i].map(func(q): return q[2])
	var ticks: Array = ends[i].map(func(q): return q[3])
	gaps.sort()
	wide.sort()
	ticks.sort()
	var by: Dictionary = {}
	var lost: Dictionary = {}
	for q in ends[i]:
		var b: String = "%02d-%02d bh" % [int(q[1] / 3.0) * 3, int(q[1] / 3.0) * 3 + 3]
		by[b] = by.get(b, Vector2i.ZERO) + Vector2i(int(q[0]), 1)
		if not q[0]:
			lost[q[4]] = int(lost.get(q[4], 0)) + 1
	var said: Array = by.keys()
	said.sort()
	print("%s: %d finishes; the stop from the player, bh: middle %.1f, nine in ten under %.1f; the picture across %.1f in the middle; from leaving to the stop %d ticks in the middle, one in ten under %d; whole by distance: %s; lost over %s" % ["WITH IT" if i == 0 else "WITHOUT", ends[i].size(), _at(gaps, 0.5), _at(gaps, 0.9), _at(wide, 0.5), int(_at(ticks, 0.5)), int(_at(ticks, 0.1)), ", ".join(said.map(func(b): return "%s %d of %d" % [b, by[b].x, by[b].y])), str(lost)])


## A match as the game starts one: the planet, its generation and its first start, as main.gd sets them.
func _setup(planet: int, size: String, n: int, two: bool = false, pace_: String = "") -> SimState:
	var su: Dictionary = {"horde": true, "intro": false, "aiLevel": "medium", "v2": [true, true], "assists": [[], []], "planet": planet, "touch": 3, "planetGen": 3, "planetSize": size}
	if pace_ != "":
		su["pace"] = pace_
	WorldStarts.data()["enabled"] = true
	var st: Dictionary = WorldStarts.baked(su)
	if not st.is_empty():
		su["arena"] = st.arena
	var S := SimCore.createSim()
	SimCore.newMatch(S, 900 + shift + planet * 10 + n, {"p1": false, "p2": not two}, su)
	S.out.fx.clear()
	S_jug = S_jug or S.jugOn
	print("FIGHT planet %d %s, seed %d, generation %d, %.0f round, start %s" % [planet, size, 900 + shift + planet * 10 + n, int(S.frame.gen) if S.frame != null else -1, SimConst.W, "from the game's list" if not st.is_empty() else "NOT from the game's list"])
	return S


func _rig(S: SimState, on: bool) -> SplitRig:
	var r: SplitRig = like_game(on)
	if no_floor:
		r.lens_floor = false
	r.sld_lets = not keep
	r.sld_two = true   # (the rows with two players count what it would do; that it does nothing with two in the game is _one_only's)
	r.slide_stays = r.slide_stays or stays
	r.sld_near_only = not far_too
	r.sld_foes = not blind
	r.sld_paced = paced
	r.sld_snap = snap
	r.sld_drawn = not inner
	r.sld_leads = not no_lead
	r.sld_low = not no_low
	if no_back:
		r.set("sld_back", false)
	if open_ >= 0.0:
		r.sld_open = open_
		r.sld_open_all = true
	if soon_ >= 0:
		r.sld_soon = soon_
	r.reset(S, VW, VH)
	_probe = r
	return r


## The game's own camera with the slide camera on or off: every piece as the data has it, and what main.gd (_ready) and split_view.gd (Reduce flashing) set on theirs.
## tools/flash/flash_worst.gd --fight holds this one against the game's, tick by tick: what main.gd sets anew belongs here too.
static func like_game(on: bool) -> SplitRig:
	RenderTileGround.on = true   # (as main.gd sets it before it builds its camera; without it the camera knows no curve, no height tilt, no swing: the runs of 29 December)
	var r := SplitRig.new()
	r.swing_view = CamPlaces.piece("swingView") and RenderTileGround.on
	r.peak_launch = CamPlaces.piece("peakLaunch") and RenderTileGround.on
	r.curve = r.curve and RenderTileGround.on
	r.launch_director = CamPlaces.piece("launchDirector")
	r.close_brawl = CamPlaces.piece("closeBrawl")
	r.readable = CamPlaces.piece("readable")
	r.follow_through = CamPlaces.piece("followThrough")
	r.flight_reveal = CamPlaces.piece("flightReveal")
	r.split_share = float(CamPlaces.data().get("splitShare", 0.0))
	r.flat_mode = CamPlaces.flat_mode()
	r.flash_reduced = true
	r.slide_hold = on
	return r


## Whether any of somebody lies under the panels at the top left (UiHud's name, map and hints: 24 in 100 of the width in, 64 in 100 of the height down, read off a film of 29 December).
static func _under_panels(fr: SplitFrame, x: float, y: float, z: float, half: float) -> bool:
	for p in [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]]:
		var q: Vector2 = DrawnPlace.at(fr, 0, x + float(p[0]), y, z, float(p[1]))
		if q.x >= 0.0 and q.x < PANEL_X * VW and q.y >= 0.0 and q.y < PANEL_Y * VH:
			return true
	return false


## Whether all of somebody is in the picture: feet, chest, head, and half a body to either side of the chest. [whole, the edge the furthest point is over, how far inside it, pixels].
static func _in(fr: SplitFrame, x: float, y: float, z: float, half: float) -> Array:
	var least := INF
	var side := ""
	for p in [[0.0, 2.0], [0.0, CamParams.CHEST], [0.0, 73.0], [-half, CamParams.CHEST], [half, CamParams.CHEST]]:
		var q: Vector2 = DrawnPlace.at(fr, 0, x + float(p[0]), y, z, float(p[1]))
		var d: Array = [q.x, VW - q.x, q.y, VH - q.y]
		for k in range(4):
			if d[k] < least:
				least = d[k]
				side = ["left", "right", "top", "bottom"][k]
	return [least >= 0.0, side, least]


## What the picture needed at this tick to hold body u, what the player left it, and what it got, all in body heights and toward the body's side.
func _room(r: SplitRig, P, u: Dictionary, q: Array, t: int) -> Dictionary:
	var fr: SplitFrame = r.current()
	var wide: float = VW / float(fr.cam_z[0])
	var by: float = r._sld_by.x
	var bare: float = SimWrap.wrap(float(fr.cam_x[0]) - by)   # (where the picture would be without the move)
	var dx: float = SimWrap.sdx(bare, u.x) * r._gk(u)
	var to: float = 1.0 if dx >= 0.0 else -1.0
	var need: float = absf(dx) - ((0.5 - CamParams.SLD_AIR) * wide - CamParams.SLD_LIES * BH)
	var left: float = to * SimWrap.sdx(bare, P.x) * r._gk(P) + (0.5 - CamParams.SLD_ME) * wide
	return {"t": t, "in": q[2], "side": q[1], "need": need / BH, "left": left / BH, "got": to * by / BH, "go": u.e.get("go", 0.0), "x": u.e.get("x", u.x), "no": u.e.get("no", false), "gap": absf(SimWrap.sdx(P.x, u.x)) / BH, "wide": wide / BH, "n": r._sld.size()}


## One finish that wasn't whole: by the tick it was furthest out, the first of these that holds.
func _why(u: Dictionary, k: int) -> void:
	var w: Dictionary = u.rec[0]
	for r in u.rec:
		if r.in < w.in:
			w = r
	var off: float = absf(SimWrap.sdx(w.x, u.x)) / BH
	var said := "something else"
	if w.side == "bottom" or w.side == "top":
		said = "over the %s edge" % w.side
	elif u.e.is_empty() or u.ready < 0:
		said = "never taken up"
	elif w.no:
		said = "not begun: the stop looked too far"
	elif w.need > w.left:
		said = "the player needs the room"
	elif off > 0.5:
		said = "another stop than told"
	elif w.go < 1.0:
		said = "still on its way"
	why[said] = int(why.get(said, 0)) + 1
	nothing += int(u.set >= 0 and u.seen[0].count(true) == 0)
	var a: Array = u.asks
	print("  the enemies of the %d ticks before it: winding up at the player on %d, about to on %d, only near on %d" % [near_n, near_by[0], near_by[1], near_by[2]])
	print("MISS planet %d body %d: %s | out %d of %d ticks, worst %.0f px over the %s at %+d ticks from the stop | the stop %.1f bh from the player, the picture %.1f across | needed %.1f, the player left %.1f, got %.1f bh, the way over at %.2f | told a stop %.1f off, the first time %.1f | known %d ticks before the stop, the way over takes %.0f, %d from leaving | rolled %s, %d slides at once | first asked: %.1f of %.1f bh, set off %d ticks later" % [u.planet, k, said, u.seen[0].count(false), u.seen[0].size(), -w.in, w.side, w.t - u.down, w.gap, w.wide, w.need, w.left, w.got, w.go, off, float(u.get("first", -1.0)), u.down - u.ready if u.ready >= 0 else -1, u.e.get("dur", 0.0), u.down - u.t, str(u.roll), w.n, a[1].x / BH if not a.is_empty() else -1.0, a[1].y / BH if not a.is_empty() else -1.0, u.set - a[0] if u.set >= 0 and not a.is_empty() else -1])


func _fight(planet: int, size: String, n: int) -> void:
	var S: SimState = _setup(planet, size, n)
	var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
	var rs: Array = [_rig(S, not old), _rig(S, false)]
	var was: Array = [null, null]
	var pan: Array = [Vector2.ZERO, Vector2.ZERO]
	var fly: Dictionary = {}   # body: {at, seen: for each arm the last EDGE ticks, x, y, z, t, down, after, from}
	var by_was := Vector2.ZERO
	var ups: Dictionary = {}   # tick: how much the picture's pace up or down changed on it, in widths
	var gone: Dictionary = {}   # the last blow at somebody else: {t, most, turned}
	for t in range(5400):
		if S.horde.over != 0:
			break
		var P = S.fighters[0]
		var inp: SimIntent = _pad(S, 0, pad, t)
		if more:
			pad.erase("rest")
		P.hp = P.maxhp
		P.ki = maxf(P.ki, 60.0)
		var said_ := {}   # (the walk's own step from here, for each body on its way)
		if not more:
			for k in fly:
				var g = S.fighters[k]
				if fly[k].down < 0 and SplitRig._sld_flies(g):
					var walk = WorldContact._cloneBody(WorldContact.toBody(S, g))
					var was_ := [walk.vx, walk.vN, walk.mode, WorldTerrain.groundY(S, g.x, g.z)]
					WorldContact.stepBody(S, walk, 1.0 / 60.0, [])
					said_[k] = [walk, was_, g.meetB]
		SimCore.step(S, [inp, null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		for k in said_:
			_part(S, k, said_[k], ev, t, fly[k].t, planet, 900 + shift + planet * 10 + n)
		S.out.fx.clear()
		S.out.feed.clear()
		if jump:
			for e in rs[0]._sld:
				e.go = 1.0
		var us: int = Time.get_ticks_usec()
		rs[0].step(S, VW, VH, ev)
		us = Time.get_ticks_usec() - us
		if not rs[0]._sld.is_empty():
			walk_us.append(us)
		if sag:
			for e in rs[0]._sld:
				if e.ready and e.end < 0 and e.to.y != e.get("sag", NAN):   # (an answer it hasn't spoilt yet)
					e.to.y += 6.0 * BH
					e["sag"] = e.to.y
		rs[1].step(S, VW, VH, ev)
		_leaps(S, rs, false, t, planet)
		near_last.append(rs[0].sld_near.map(func(q): return int(q > 0)) if not rs[0]._sld.is_empty() else [0, 0, 0])
		if near_last.size() > 75:
			near_last.pop_front()
		near_n = near_last.size()
		for c in range(3):
			near_by[c] = near_last.reduce(func(a, q): return a + q[c], 0)
		var plain: bool = not P.out and rs.all(func(r): return r.sep <= 0.0 and r.solo_kind == "" and not r.intro_active and r._poc_ok)
		for k in range(SimHorde.seats, S.fighters.size()):
			var f = S.fighters[k]
			var at: int = 0 if f.hd == null else DirHorde._tg(f, DirFinish.F_AT)
			var on: bool = SplitRig._sld_flies(f) and DirHorde._tg(f, DirFinish.F_BY) % 8 == 1 and (DirHorde._tg(f, DirFinish.F_BY) / 8) in [DirFinish.ACROSS, DirFinish.DOWN_AWAY, DirFinish.PAST]
			if on and (not fly.has(k) or fly[k].at != at):
				if fly.has(k):
					_count(fly[k], "another finish in the same place")
				fly[k] = {"at": at, "seen": [[], []], "clear": [[], []], "lift": 0.0, "x": 0.0, "y": 0.0, "z": 0.0, "t": t, "down": -1, "after": 0, "ok": true, "roll": false, "edge": ["", ""], "slid": false, "planet": planet, "let": false, "gap": 0.0, "wide": [0.0, 0.0], "over": 0.0, "rec": [], "e": {}, "ready": -1, "asks": [], "set": -1}
			if not fly.has(k):
				continue
			var u: Dictionary = fly[k]
			for e in rs[0]._sld:
				if e.k == k and e.at == u.at:
					u.let = u.let or e.let
					u.e = {"no": e.go == 0.0, "go": e.go, "x": e.x, "y": e.y, "dur": e.dur, "wide": e.wide}
					if e.ready and u.asks.is_empty():
						u.asks = [t, e.asked, SimWrap.sdx(P.x, e.x), P.x]
					if u.set < 0 and e.go > 0.0:
						u.set = t
						waits.append(t - u.asks[0])
					if u.ready < 0 and e.ready:
						u.ready = t
			if u.down < 0 and on:
				u.x = f.x
				u.y = f.y
				u.z = f.z
				u.slid = f.slide > 0.0
				u.roll = u.roll or f.tumbleT >= 0
				u["bottom"] = maxf(WorldTerrain.groundY(S, f.x, f.z), -1.0e9)
			elif u.down < 0:
				u.down = t
				u["under"] = (P.y - u.y) / BH
				u.lift = rs[0]._lf_up[0] / BH
				u.gap = absf(SimWrap.sdx(P.x, u.x)) / BH
				u.wide = rs.map(func(r): return VW / (float(r.current().cam_z[0]) * BH))
				if not u.slid:
					_count(u, "didn't stop on the ground")
					fly.erase(k)
					continue
			if not plain:
				_count(u, "the picture was a split's or a shot's")
				fly.erase(k)
				continue
			for i in range(2):
				var q: Array = _in(rs[i].current(), u.x, u.y, u.z, 37.0)
				u.seen[i].append(q[0])
				u.clear[i].append(not _under_panels(rs[i].current(), u.x, u.y, u.z, 37.0) and not _under_panels(rs[i].current(), P.x, P.y, P.z, 20.0))
				if u.down < 0 and u.seen[i].size() > EDGE:
					u.seen[i].pop_front()
					u.clear[i].pop_front()
				if not q[0]:
					u.edge[i] = q[1]
				if i == 0:
					u.rec.append(_room(rs[0], P, u, q, t))
					u.rec[-1]["dip"] = (float(u.e.y) - float(u.y)) / BH if not u.e.is_empty() and u.e.go > 0.0 else NAN
					u.rec[-1]["cut"] = DrawnPlace.at(rs[0].current(), 0, u.x, u.y, u.z, 2.0).y > VH
					u.rec[-1]["fits"] = _fits(S, P, u, VW / float(rs[0].current().cam_z[0]))
					if u.down < 0 and u.rec.size() > EDGE:
						u.rec.pop_front()
			if u.down >= 0:
				u.after += 1
				if u.after >= EDGE and u.let:
					_count(u, "the player went for somebody else")
					fly.erase(k)
				elif u.after >= EDGE:
					var told_: Array = u.rec.filter(func(q): return q.t <= u.down and not is_nan(q.dip)).map(func(q): return float(q.dip))
					if not more and not told_.is_empty():
						dips.append(told_.max())
						if told_.max() > DIP:
							var cut_: int = u.rec.filter(func(q): return q.t <= u.down and q.cut).size()
							var jolt_: float = range(u.down - EDGE + 1, u.down + 1).map(func(q): return float(ups.get(q, 0.0))).max()
							deep = [deep[0] + 1, deep[1] + int(cut_ > 0), maxf(deep[2], jolt_)]
							print("DEEP planet %d seed %d body %d: the bottom edge cuts it on %d of its last ticks; the picture's pace up or down changes by %.4f widths a tick at most" % [planet, 900 + shift + planet * 10 + n, k, cut_, jolt_])
							print("DIP planet %d seed %d body %d, ticks %d to %d: up to %.2f bh under the place told; on each of the last ticks: %s" % [planet, 900 + shift + planet * 10 + n, k, u.t, u.down - 1, told_.max(), str(told_.map(func(q): return snappedf(q, 0.01)))])
					opened += int(not more and float(u.e.get("wide", 0.0)) > 0.0)
					for i in range(2):
						ends[i].append([u.seen[i].all(func(v): return v), u.gap, u.wide[i], u.down - u.t, u.edge[i], u.roll, planet, u.rec.all(func(q): return q.fits), u.clear[i].all(func(v): return v), u.under, u.set >= 0])
						if i == 0 and not more:
							var told_way: Array = rs[0].sld_told.filter(func(q): return q[1] == k and q[0] >= u.t and q[0] < u.down)
							if told_way.any(func(q): return absf(SimWrap.sdx(q[2], u.x)) > BH):
								print("TOLD planet %d seed %d body %d, [ticks before the stop, bh off] of each answer: %s" % [planet, 900 + shift + planet * 10 + n, k, str(told_way.map(func(q): return [u.down - 1 - q[0], snappedf(absf(SimWrap.sdx(q[2], u.x)) / BH, 0.1)]))])
							print("SET planet %d seed %d body %d: %s" % [planet, 900 + shift + planet * 10 + n, k, "the picture set off for it" if u.set >= 0 else "left alone"])
							print("END planet %d seed %d body %d, ticks %d to %d: %.1f bh off, %.1f under the player; whole %s, clear of the panels %s; without the move %s, %s; lens-floor holds the picture up by %.2f bh" % [planet, 900 + shift + planet * 10 + n, k, u.t, u.down - 1, u.gap, u.under, u.seen[0].all(func(v): return v), u.clear[0].all(func(v): return v), u.seen[1].all(func(v): return v), u.clear[1].all(func(v): return v), u.lift])
					for q in rs[0].sld_told:
						if q[1] == k and q[0] >= S.tick - 400 and q[0] <= S.tick - EDGE:
							u.over = absf(SimWrap.sdx(q[2], u.x)) / BH
							if not u.has("first") and q[0] >= u.at:
								u["first"] = u.over
					if u.has("first"):
						told.append(u.first)
					if not u.seen[0].all(func(v): return v) and not more:
						_why(u, k)
					fly.erase(k)
		if not plain:
			was = [null, null]
			by_was = rs[0]._sld_by
			continue
		var fr: SplitFrame = rs[0].current()
		_slide_at(rs, S, planet, 900 + shift + planet * 10 + n)
		var tall: Array = rs.map(func(r): return float(r.current().cam_z[0]) * BH / VH)
		if not rs[0]._sld.is_empty():
			for k in range(SimHorde.seats, S.fighters.size()):
				var g = S.fighters[k]
				if g.out or g.hd == null or g.hd.phase != 3:   # (3: winding up; there's one player to wind up at)
					continue
				threats[0] += 1
				threats[1] += int(_in(rs[1].current(), g.x, g.y, g.z, 20.0)[0] and not _in(fr, g.x, g.y, g.z, 20.0)[0])
		own[0] += 1
		for i in range(2):
			var under_: bool = _under_panels(rs[i].current(), P.x, P.y, P.z, 20.0)
			hid[i][0] += 1
			hid[i][1] += int(under_)
			hid[i][2] += int(under_ and not rs[0]._sld.is_empty())
		own[1] += int(not _in(fr, P.x, P.y, P.z, 20.0)[0] and _in(rs[1].current(), P.x, P.y, P.z, 20.0)[0])
		own[2] = maxf(own[2], tall[1] / tall[0] - 1.0)
		var out_: float = tall[1] / tall[0] - 1.0
		if rs[0]._sld.size() != 1:   # (two at once: the second may open it as the first goes back)
			pumps = [out_, false, pumps[2]]
		else:
			if out_ > float(pumps[0]) + 1.0e-6 and bool(pumps[1]):
				pumps[2] += 1
			pumps[1] = bool(pumps[1]) or out_ < float(pumps[0]) - 1.0e-6
			pumps[0] = out_
		own[3] = minf(own[3], tall[0])
		own[4] = maxf(own[4], VW / (tall[0] * VH))
		small += int(tall[0] < TALL_LEAST and tall[1] >= TALL_LEAST)
		if absf(rs[0]._sld_by.x - by_was.x) > 0.0:
			fast = maxf(fast, absf(rs[0]._sld_by.x - by_was.x) * float(fr.cam_z[0]) / VW)
			var going: bool = rs[0]._sld.any(func(e): return e.end < 0 and e.go > 0.0 and e.go < 1.0) and rs[0]._sld.size() == 1
			turned += int(going and absf(rs[0]._sld_by.x) < absf(by_was.x) - 1.0)
		var far: float = absf(rs[0]._sld_by.x) * float(fr.cam_z[0]) / VW
		var at_other: bool = rs[0]._sld.size() == 1 and SplitRig._sld_fights(S, P, rs[0]._sld[0].k)
		if gone.is_empty() and at_other and far > 0.02 and rs[0]._sld[0].back < 0.1:
			gone = {"t": t, "far": far, "turn": -1}
		elif not gone.is_empty():
			if rs[0]._sld.size() > 1:   # (another finish: its own move)
				gone = {}
			else:
				if gone.turn < 0 and far < gone.far:
					gone.turn = t - gone.t
				gone.far = far
				if far < 0.002 or t - gone.t > 90:
					lets.append([gone.turn, t - gone.t if far < 0.002 else -1])
					gone = {}
		by_was = rs[0]._sld_by
		for i in range(2):
			var c: SplitFrame = rs[i].current()
			var now := Vector3(c.cam_x[0], c.cam_y[0], c.cam_z[0])
			if was[i] != null and not c.cut:
				var v := Vector2(SimWrap.sdx(was[i].x, now.x), now.y - was[i].y) * now.z / VW
				pace[i] = maxf(pace[i], (v - pan[i]).length())
				if i == 0:
					ups[t] = absf(v.y - pan[i].y)
				pan[i] = v
			else:
				pan[i] = Vector2.ZERO
			was[i] = now
	SimCore.dispose(S)


## Whether one picture this wide can hold the stop, the player and everybody winding up at them, where they are now: half a body beside each, nothing more.
func _fits(S: SimState, P, u: Dictionary, wide: float) -> bool:
	var dx: float = SimWrap.sdx(P.x, u.x)
	var lo: float = minf(-20.0, dx - 37.0)
	var hi: float = maxf(20.0, dx + 37.0)
	for k in range(SimHorde.seats, S.fighters.size()):
		var g = S.fighters[k]
		if not g.out and g.hd != null and g.hd.phase == 3:
			var x: float = SimWrap.sdx(P.x, g.x)
			if absf(x) <= CamParams.HORDE_REACH_BH * BH:
				lo = minf(lo, x - 20.0)
				hi = maxf(hi, x + 20.0)
	return hi - lo <= wide


func _count(_u: Dictionary, why: String) -> void:
	skipped[why] = int(skipped.get(why, 0)) + 1


## Game Design's row for enemies (section 16): the whole wind-up of every enemy at a player is in the picture while it is over for a slide, wherever the picture without the move
## shows it. Real fights at both attack speeds, with one player and with two; planet 4's two-player one has an enemy that comes from beyond 8 bh and winds up on arriving (tick 3028).
func _part(S: SimState, k: int, q: Array, ev: Array, t: int, left: int, planet: int, seed_: int) -> void:
	var f = S.fighters[k]
	if not SplitRig._sld_flies(f):   # (down: the stop itself)
		return
	part_n[0] += 1
	var off := Vector2(SimWrap.sdx(q[0].x, f.x), f.y - q[0].y)
	var mode_: int = WorldContact.AIR if f.slide <= 0.0 else WorldContact.TUMBLE if f.tumbleT >= 0 else WorldContact.SKID
	if off.length() < 0.5 and absf(f.vx - q[0].vx) < 1.0 and mode_ == q[0].mode and absf(f.slide - (q[0].vN if q[0].mode != WorldContact.AIR else 0.0)) < 1.0:
		return
	part_n[1] += 1
	var with_ := {}
	if f.meetB != q[2]:
		with_["met a house"] = true
	if absf(WorldTerrain.groundY(S, f.x, f.z) - q[0].y) > 1.0 and mode_ != WorldContact.AIR:
		with_["the ground there isn't where the walk had it"] = true
	for e in ev:
		if String(e.type) in ["building_hit", "building_stage", "building_fall", "bounce", "land", "body_hit", "tumble_end", "arena_turn", "relocate", "launch"]:
			with_[String(e.type)] = true
	var key: String = ", ".join(with_.keys()) if not with_.is_empty() else "nothing of these"
	parts[key] = int(parts.get(key, 0)) + 1
	if part_n[2] < 150:
		part_n[2] += 1
		print("PART planet %d seed %d body %d, %d ticks after leaving (tick %d): %.0f, %.0f units from where the walk's step had it; pace %.0f, slide %.0f, way of moving %d; the walk %.0f, %.0f, %d; before %.0f, %.0f, %d; %s" % [planet, seed_, k, t - left, t, off.x, off.y, f.vx, f.slide, mode_, q[0].vx, q[0].vN, q[0].mode, q[1][0], q[1][1], q[1][2], key])


## One line for each tick on which a sent body moved otherwise than the camera's walk ahead would have moved it from the same place (above: _part). Below: the wind-ups.
func _winds(planet: int, size: String, n: int, two: bool, pace_: String) -> void:
	var S: SimState = _setup(planet, size, n, two, pace_)
	var pads: Array = []
	for s in range(2):
		pads.append({"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0})
	var rs: Array = [_rig(S, not old), _rig(S, false)]
	var out := {}
	var begun := {}       # body: [the tick its wind-up began, whether the picture without the move shows it there, how far outside it is, body heights]
	var fly := {}         # with two players: the finishes in the air, as _fight keeps them
	var had: Array = []   # the last tick's: where the move had the picture, the picture without it, the picture drawn, the players
	for t in range(5400):
		if S.horde.over != 0:
			break
		for s in range(2 if two else 1):
			S.fighters[s].hp = S.fighters[s].maxhp
			S.fighters[s].ki = maxf(S.fighters[s].ki, 60.0)
		SimCore.step(S, [_pad(S, 0, pads[0], t), _pad(S, 1, pads[1], t) if two else null, null, null, null])
		var ev: Array = S.out.fx.duplicate()
		S.out.fx.clear()
		S.out.feed.clear()
		for r in rs:
			r.step(S, VW, VH, ev)
		_leaps(S, rs, two, t, planet)
		if two:
			_two_stops(S, rs, fly, t, planet)
		if rs[0]._sld.is_empty() and rs[0]._sld_by.length() > 1.0:
			stale[0] += 1
			stale[1] = maxf(stale[1], rs[0]._sld_by.length() / BH)
		for k in range(SimHorde.seats, S.fighters.size()):
			var b = S.fighters[k]
			if b.out or b.hd == null or b.hd.phase != 3:
				begun.erase(k)
			elif not begun.has(k):
				var at_: Array = _in(rs[1].current(), b.x, b.y, b.z, 20.0)
				begun[k] = [t, at_[0] or not _plain(S, rs), maxf(-float(at_[2]), 0.0) / (float(rs[1].current().cam_z[0]) * BH)]
		if not _plain(S, rs):
			had = []
			continue
		var fr: SplitFrame = rs[0].current()
		var now: Array = [rs[0]._sld_by.x, SimWrap.wrap(float(fr.cam_x[0]) - rs[0]._sld_by.x), float(fr.cam_x[0]), S.fighters[0].x, S.fighters[1].x]
		if two and not had.is_empty() and now[0] != had[0]:
			var went: float = absf(now[0] - had[0]) * float(fr.cam_z[0]) / VW
			two_fast[0] += 1
			two_fast[1] = maxf(two_fast[1], went)
			if went > FAST:
				two_fast[2] += 1
				print("  FAST planet %d, %s: tick %d the move went %.4f of the width, %.1f to %.1f bh over; the picture drawn %.2f bh, without the move %.2f bh, the players %.2f and %.2f bh; %d slides" % [planet, "the usual speed" if pace_ == "" else pace_, t, went, had[0] / BH, now[0] / BH, SimWrap.sdx(had[2], now[2]) / BH, SimWrap.sdx(had[1], now[1]) / BH, SimWrap.sdx(had[3], now[3]) / BH, SimWrap.sdx(had[4], now[4]) / BH, rs[0]._sld.size()])
		had = now
		if rs[0]._sld.is_empty():
			continue
		for k in range(SimHorde.seats, S.fighters.size()):
			var g = S.fighters[k]
			if g.out or g.hd == null or g.hd.phase != 3:
				continue
			winds[0] += 1
			winds[2] += int(absf(rs[0]._sld_by.x) >= 2.0 * BH)
			if absf(rs[0]._sld_by.x) >= 2.0 * BH and SimWrap.sdx(S.fighters[int(S.horde.mark[k])].x, g.x) * rs[0]._sld_by.x < 0.0:
				var l: Array = far_side[1 if two else 0]
				l[0] += 1
				l[1] += int(_in(rs[1].current(), g.x, g.y, g.z, 20.0)[0])
				l[2]["%d %d %s %d %d" % [planet, n, pace_, k, begun[k][0]]] = true
			if _in(rs[1].current(), g.x, g.y, g.z, 20.0)[0] and not _in(rs[0].current(), g.x, g.y, g.z, 20.0)[0]:
				if begun[k][1]:
					winds[1] += 1
				elif not lates.is_empty() and lates[-1].k == k and lates[-1].from == begun[k][0] and lates[-1].S == S.get_instance_id():
					lates[-1].n += 1
				else:
					lates.append({"world": planet, "seats": 2 if two else 1, "pace": "the usual speed" if pace_ == "" else pace_, "k": k, "from": begun[k][0], "far": begun[k][2], "n": 1, "first": t, "S": S.get_instance_id()})
				if not out.has(k) or out[k] < t - 60:
					print("  OUT planet %d, %d player(s), %s: tick %d body %d winding up at player %d, %.1f bh from them, blow in %d ticks, the picture over by %.1f bh" % [planet, 2 if two else 1, "the usual speed" if pace_ == "" else pace_, t, k, int(S.horde.mark[k]) + 1, SimWrap.sdx(S.fighters[int(S.horde.mark[k])].x, g.x) / BH, int(g.hd.at) - S.tick, rs[0]._sld_by.x / BH])
				out[k] = t
	SimCore.dispose(S)


## Two players on one picture: each finish's stop, counted as _fight counts one player's, with the player who sent it (rulings-2026-12-22.md section 16: 7 in 10 of all).
func _two_stops(S: SimState, rs: Array, fly: Dictionary, t: int, planet: int) -> void:
	var plain: bool = _plain(S, rs) and not S.fighters[1].out
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		var by: int = 0 if f.hd == null else DirHorde._tg(f, DirFinish.F_BY)
		var at: int = 0 if f.hd == null else DirHorde._tg(f, DirFinish.F_AT)
		var on: bool = SplitRig._sld_flies(f) and by % 8 in [1, 2] and (by / 8) in [DirFinish.ACROSS, DirFinish.DOWN_AWAY, DirFinish.PAST]
		if on and (not fly.has(k) or fly[k].at != at):
			if fly.has(k):
				_not_two("another finish in the same place")
			fly[k] = {"at": at, "seat": by % 8 - 1, "seen": [[], []], "x": 0.0, "y": 0.0, "z": 0.0, "down": false, "after": 0, "slid": false, "let": false, "gap": 0.0, "set": false, "t": t, "end": 0, "under": 0.0}
		if not fly.has(k):
			continue
		var u: Dictionary = fly[k]
		for e in rs[0]._sld:
			if e.k == k and e.at == u.at:
				u.let = u.let or e.let
				u.set = u.set or e.go > 0.0
				if e.ready and not u.set:
					u["why"] = _why2(S, e)
		if not u.down and on:
			u.x = f.x
			u.y = f.y
			u.z = f.z
			u.slid = f.slide > 0.0
		elif not u.down:
			u.down = true
			u.gap = absf(SimWrap.sdx(S.fighters[u.seat].x, u.x)) / BH
			u.end = t - 1
			u["near"] = [0, 1].all(func(i): return absf(SimWrap.sdx(S.fighters[i].x, u.x)) <= CamParams.SLD_ASIDE * BH and S.fighters[i].y - u.y <= CamParams.SLD_DEEP * BH)
			u.under = (S.fighters[u.seat].y - u.y) / BH
			if not u.slid:
				_not_two("didn't stop on the ground")
				fly.erase(k)
				continue
		if not plain:
			_not_two("the picture was a split's or a shot's")
			fly.erase(k)
			continue
		for i in range(2):
			u.seen[i].append(_in(rs[i].current(), u.x, u.y, u.z, 37.0)[0])
			if not u.down and u.seen[i].size() > EDGE:
				u.seen[i].pop_front()
		if u.down:
			u.after += 1
			if u.after >= EDGE:
				if u.let:
					_not_two("the player went for somebody else")
				else:
					twos.append([u.seen[0].all(func(v): return v), u.seen[1].all(func(v): return v), u.seat, u.gap, u.set, u.near])
					print("END2 planet %d, body %d sent by player %d, ticks %d to %d: %.1f bh off, %.1f under them, the two players %.1f bh apart; %s; whole %s, without the move %s" % [planet, k, u.seat + 1, u.t, u.end, u.gap, u.under, absf(SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)) / BH, "the picture set off for it" if u.set else "left alone", u.seen[0].all(func(v): return v), u.seen[1].all(func(v): return v)])
					if not u.set:
						print("LEFT2 planet %d, body %d, ticks %d to %d: %s" % [planet, k, u.t, u.end, u.get("why", "never told a stop, or let go before it")])
				fly.erase(k)


func _not_two(why_: String) -> void:
	gone_[why_] = int(gone_.get(why_, 0)) + 1


func _two_told() -> void:
	var share: Array = []
	for s in range(2):
		var l: Array = twos.filter(func(q): return q[2] == s)
		var w: int = l.filter(func(q): return q[0]).size()
		share.append(100.0 * w / maxf(l.size(), 1.0))
		print("TWO PLAYERS, sent by player %d: whole about the stop on %d of %d, %.1f in 100 (without the move %d); the stop from them, bh: middle %.1f" % [s + 1, w, l.size(), share[s], l.filter(func(q): return q[1]).size(), _mid(l.map(func(q): return q[3]))])
	var all_w: int = twos.filter(func(q): return q[0]).size()
	print("TWO PLAYERS, the gap between the two: %.1f in 100%s; not counted %s" % [absf(share[0] - share[1]), " <- MORE THAN %.0f APART: back to Game Design" % TWO_APART if absf(share[0] - share[1]) > TWO_APART else "", str(gone_)])
	var said: String = "with two players on one picture the whole body is in it about the stop on %d of %d finishes, %.1f in 100 (at least %.0f)" % [all_w, twos.size(), 100.0 * all_w / maxf(twos.size(), 1.0), TWO_LEAST]
	if long:
		print("OF ALL, two players (no row any more; the bar of 28 December): %s" % said)
		var went: Array = twos.filter(func(q): return q[4])
		var went_w: int = went.filter(func(q): return q[0]).size()
		ok(twos.size() >= 40 and 100.0 * went_w / maxf(went.size(), 1.0) >= SET_TWO, "two players: of the %d finishes the picture set off for the body is whole about the stop on %d, %.1f in 100 (at least %.0f)" % [went.size(), went_w, 100.0 * went_w / maxf(went.size(), 1.0), SET_TWO])
		var near: Array = twos.filter(func(q): return q[5])   # (the EP's bar of 29 December: of the stops within reach of both, not of all)
		var near_set: int = near.filter(func(q): return q[4]).size()
		ok(near.size() >= 20 and 100.0 * near_set / maxf(near.size(), 1.0) >= SET_ALL, "... and it set off for %d of the %d within reach of both players, %.1f in 100 (at least %.0f; at least 20 such stops)" % [near_set, near.size(), 100.0 * near_set / maxf(near.size(), 1.0), SET_ALL])
		print("OF ALL, two players (no row any more): it set off for %d of all %d, %.1f in 100; %d of them for a stop beyond the reach of one as the body stopped" % [went.size(), twos.size(), 100.0 * went.size() / maxf(twos.size(), 1.0), went.size() - near_set])
	else:
		print("WITH THE SLIDE CAMERA, bodies sliding as far as they do today (no row, the bar is the long slide's): %s" % said)


static func _mid(l: Array) -> float:
	l.sort()
	return _at(l, 0.5)


## One picture, no split and no shot, in both cameras.
static func _plain(S: SimState, rs: Array) -> bool:
	return not S.fighters[0].out and rs.all(func(r): return r.sep <= 0.0 and r.solo_kind == "" and not r.intro_active and r._poc_ok)


## Encounter's find (28 December, slide-rule probe 13) staged: once the picture is over by 2 bh and more, a pack body stands on the player's other side, 3.2 or 7 bh off, free to
## wind up the look-ahead's ticks later, then winding up for LONGS ticks (horde.json's own at both speeds). Whole in the picture on each of the last 24 ticks before the blow, or
## of a shorter wind-up, wherever the picture without the move shows it. The letting go is off, so that nothing else brings the picture back.
const LONGS: Array = [12, 12, 14, 18, 24, 26, 30, 32]
const STEP_ALL := 0.148     # Game Design, section 16: no step of the whole picture is ever over this ...
const STEP_PER := 18000     # ... and in real fights at most one over JOLT in this many ticks for each player
var leaps := {"ticks": 0, "n": 0, "told": 0, "out": 0, "steps": 0, "bare": 0, "most": 0.0}   # real fights: players' ticks, wind-ups with a player's leap in them, ticks from the leap on, how many of them out; steps over JOLT, how many of them without the move too, the widest
var _lp := {}               # ... the match in hand


## Real fights: the leaps a player makes while somebody on the far side winds up at them and the picture is over for a slide, and the steps the whole picture takes with it over (the wider of its two ways, sideways and up).
func _leaps(S: SimState, rs: Array, two: bool, t: int, planet: int) -> void:
	var at: Array = range(2 if two else 1).map(func(s): return S.fighters[s].x)
	if t == 0:
		_lp = {"at": at, "cam": [], "by": 0.0, "wind": {}}
	leaps.ticks += at.size()
	var plain: bool = _plain(S, rs)
	var by: float = rs[0]._sld_by.x
	for k in range(SimHorde.seats, S.fighters.size()):
		var g = S.fighters[k]
		var m: int = int(S.horde.mark[k])
		if g.out or g.hd == null or g.hd.phase != 3 or m < 0 or m >= at.size():
			_lp.wind.erase(k)
			continue
		var bare_: bool = plain and _in(rs[1].current(), g.x, g.y, g.z, 20.0)[0]
		if not _lp.wind.has(k):   # (one that begins outside the picture without the move is the LATE row's)
			_lp.wind[k] = 0 if bare_ or not plain else -1
		if _lp.wind[k] == 0 and plain and absf(SimWrap.sdx(_lp.at[m], at[m])) >= LEAP * BH and SimWrap.sdx(at[m], g.x) * by < 0.0 and absf(by) > 1.0:
			_lp.wind[k] = 1
			leaps.n += 1
		if _lp.wind[k] == 1 and plain:
			leaps.told += 1
			if bare_ and not _in(rs[0].current(), g.x, g.y, g.z, 20.0)[0]:
				leaps.out += 1
				print("  LEAP planet %d, %d player(s): tick %d body %d winding up is out of the picture after a leap" % [planet, at.size(), t, k])
	_lp.at = at
	if not plain or rs[0].current().cut or rs[1].current().cut:
		_lp.cam = []
	else:
		var now: Array = rs.map(func(r): return Vector3(r.current().cam_x[0], r.current().cam_y[0], r.current().cam_z[0]))
		if not _lp.cam.is_empty() and (absf(by) > 1.0 or absf(_lp.by) > 1.0):
			var w: Array = range(2).map(func(i): return maxf(absf(SimWrap.sdx(_lp.cam[i].x, now[i].x)), absf(now[i].y - _lp.cam[i].y)) * now[i].z / VW)
			leaps.most = maxf(leaps.most, w[0])
			if w[0] > JOLT:
				leaps.steps += 1
				leaps.bare += int(w[1] > JOLT)
				print("  STEP planet %d, %d player(s): tick %d the picture went %.4f of the width, %.4f without the move" % [planet, at.size(), t, w[0], w[1]])
		_lp.cam = now
	_lp.by = by


func _leaps_told() -> void:
	if leaps.n == 0:
		print("NO CHANCE  real fights: no player leapt while somebody on the far side was winding up at them with the picture over for a slide: whether they stay in it isn't told here")
	else:
		ok(leaps.out == 0, "real fights: in %d wind-ups a player leaps with the picture over for a slide: whoever winds up is out of it on %d of the %d ticks from the leap on (none)" % [leaps.n, leaps.out, leaps.told])
	ok(leaps.ticks > 5000 and leaps.steps <= maxi(1, leaps.ticks / STEP_PER), "... and with the picture over it takes %d steps over %.3f of the width in %d players' ticks (one in %d at most; %d of them without the move too; %d wind-ups with a leap)" % [leaps.steps, JOLT, leaps.ticks, STEP_PER, leaps.bare, leaps.n])
	ok(leaps.ticks > 5000 and leaps.most <= STEP_ALL, "... none of them over %.3f (the widest %.4f)" % [STEP_ALL, leaps.most])


## Staged: the picture is over for a slide, and somebody on the far side whom only the picture without the move shows begins to wind up with no notice. As the picture
## starts to come back for them the player leaps towards them (LEAPS, as a blow at somebody far off does). From that tick on they are whole in the picture.
const LEAPS := 2.6
const FROM_MIDDLE := 0.61   # where they stand in the picture as they begin, widths from its middle
func _foe_leap(size: String) -> void:
	print("STAGED LEAPS in a wind-up on the far side")
	var tried := 0
	var before := 0
	var told := 0
	var outs: Array = []
	var most := 0.0
	var ran_ := 1.0e9
	for n in range(10):
		if told >= 4 or tried >= 12:
			break
		var S: SimState = _setup(7 if n % 2 == 0 else 9, size, 40 + n)
		var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
		var rs: Array = [_rig(S, not old), _rig(S, false)]
		rs[0].sld_lets = false
		var at := -1
		var leapt := -1
		var who := -1
		var way := 1.0
		var put := 0.0
		var by_was := 0.0
		var gave := false
		var rest := 0
		for t in range(3600):
			if S.horde.over != 0 or told >= 4 or tried >= 12:
				break
			var P = S.fighters[0]
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
			var px: float = P.x
			SimCore.step(S, [_pad(S, 0, pad, t), null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			rest -= 1
			if at < 0 and rest <= 0 and _plain(S, rs) and rs[0].current() != null and rs[0]._sld.all(func(e): return e.go >= 1.0 and e.back <= 0.0):
				var fr0: SplitFrame = rs[0].current()
				if absf(rs[0]._sld_by.x) * float(fr0.cam_z[0]) / VW >= FROM_MIDDLE - 0.46:
					who = -1
					for k in range(SimHorde.seats, S.fighters.size()):
						if not S.fighters[k].out and S.fighters[k].hd != null and S.fighters[k].state != "launched" and not rs[0]._sld.any(func(e): return e.k == k):
							who = k
					if who >= 0:
						at = t
						leapt = -1
						gave = false
						tried += 1
						way = -signf(rs[0]._sld_by.x)
						put = SimWrap.wrap(float(fr0.cam_x[0]) + way * FROM_MIDDLE * VW / float(fr0.cam_z[0]))
			if at >= 0:
				var g = S.fighters[who]
				if leapt < 0 and gave:
					P.x = SimWrap.wrap(P.x + way * LEAPS * BH)
					leapt = t
					ran_ = minf(ran_, SimWrap.sdx(px, P.x) * way / BH)
				g.x = put
				g.y = P.y
				g.z = P.z
				g.vx = 0.0
				g.vy = 0.0
				S.horde.mark[who] = 0
				P.hd.phase = 2
				g.hd.phase = 3
			var drawn: float = rs[0].current().cam_x[0] if rs[0].current() != null else 0.0
			for r in rs:
				r.step(S, VW, VH, ev)
			var by: float = absf(rs[0]._sld_by.x)
			if at < 0:
				by_was = by
				continue
			var g = S.fighters[who]
			var end_: bool = leapt >= 0 and t - leapt >= 8
			if not _plain(S, rs) or leapt < 0 and t - at > 40:
				print("  leap %d says nothing: %s" % [tried, "a split or a shot of its own" if not _plain(S, rs) else "the picture never came back for them"])
				end_ = true
			else:
				var fr: SplitFrame = rs[0].current()
				var in_: bool = _in(fr, g.x, g.y, g.z, 20.0)[0]
				var bare_: bool = _in(rs[1].current(), g.x, g.y, g.z, 20.0)[0]
				gave = gave or t > at and by_was - by > 0.15 * BH
				if leapt < 0:
					before += int(not in_)
				else:
					var step_: float = absf(SimWrap.sdx(drawn, fr.cam_x[0])) * float(fr.cam_z[0]) / VW
					most = maxf(most, step_)
					if t == leapt:
						told += 1
					if bare_ and not in_:
						outs.append([tried, t - leapt])
					if t - leapt < 5:
						print("  leap %d, %d ticks after it: they stand %.3f of the width from the middle (%.3f without the move), the player %.3f; the picture went %.4f, over by %.1f bh" % [tried, t - leapt, SimWrap.sdx(fr.cam_x[0], g.x) * float(fr.cam_z[0]) / VW, SimWrap.sdx(rs[1].current().cam_x[0], g.x) * float(rs[1].current().cam_z[0]) / VW, SimWrap.sdx(fr.cam_x[0], P.x) * float(fr.cam_z[0]) / VW, step_, rs[0]._sld_by.x / BH])
			by_was = by
			if end_:
				g.hd.phase = 2
				at = -1
				rest = 60
		SimCore.dispose(S)
	ok(told >= 2 and before > 0 and ran_ >= LEAP and outs.is_empty(), "staged: the player leaps %.2f bh in a tick towards somebody winding up on the far side, %d times (at least 2, by at least %.1f): from that tick on they're whole in the picture (out on [leap, ticks after it] %s; before it on %d ticks)" % [0.0 if told == 0 else ran_, told, LEAP, str(outs), before])
	ok(told >= 2 and most <= STEP_ALL, "... and the whole picture goes %.4f of the width in a tick at most for it (line %.3f)" % [most, STEP_ALL])


var foe_only := false   # --foe-only: the staged enemies alone, the second case told tick by tick
var no_back := false    # --no-back: the slide camera as before room-back (slide-hold 27)
const LEAP := 1.0       # the second case has to have the player's own blow in it: this many body heights in a tick at least


## stands: the second enemy stays where it was put, as its speed says; the others, and without it all of them, are carried along with the player. The fight is the same one up to the second case.
func _foe(size: String, stands: bool = false) -> void:
	print("STAGED ENEMIES, %s" % ("the second one standing where it was put" if stands else "carried along with the player"))
	var put := 0.0
	var leap := 0.0
	var times := 0
	var done := 0
	var seen := [0, 0]
	var second: Array = []   # the case Game Design lets off: the ticks of its 12 it is out on, the first is 1
	var second_done := false
	var px := 0.0
	var most := 0.0       # ... the most the move went in a tick beyond the player's own movement, and the most the picture went in all, widths
	var drawn_most := 0.0
	var old_most := 0.0   # (the measure until the tenth cut: the move in all)
	for n in range(10):
		if times >= (2 if stands else LONGS.size()):
			break
		var S: SimState = _setup(7 if n % 2 == 0 else 9, size, 40 + n)
		var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
		var rs: Array = [_rig(S, not old), _rig(S, false)]
		rs[0].sld_lets = false
		var soon: int = rs[0].sld_soon
		var at := -1
		var who := -1
		var way := 1.0
		var far := 0.0
		var lost := 0
		for t in range(3600):
			if S.horde.over != 0 or times >= (2 if stands else LONGS.size()) and at < 0:
				break
			var P = S.fighters[0]
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
			SimCore.step(S, [_pad(S, 0, pad, t), null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			if at < 0 and _plain(S, rs) and absf(rs[0]._sld_by.x) > 2.0 * BH and rs[0]._sld.all(func(e): return e.go >= 1.0 and e.back <= 0.0):
				who = -1
				for k in range(SimHorde.seats, S.fighters.size()):
					if not S.fighters[k].out and S.fighters[k].hd != null and S.fighters[k].state != "launched" and not rs[0]._sld.any(func(e): return e.k == k):
						who = k
				if who >= 0:
					at = t
					lost = 0
					way = -signf(rs[0]._sld_by.x)
					far = (3.2 if times % 2 == 0 else 7.0) * BH
					times += 1
			var long_: int = LONGS[maxi(times - 1, 0)]
			if at >= 0:
				var g = S.fighters[who]
				if t == at:
					put = SimWrap.wrap(P.x + way * far)
				g.x = put if stands and times == 2 else SimWrap.wrap(P.x + way * far)
				g.y = P.y
				g.z = P.z
				g.vx = 0.0
				g.vy = 0.0
				S.horde.mark[who] = 0
				P.hd.phase = 2
				g.hd.phase = 3 if t - at >= soon else 2
				g.hd.ready = S.tick + soon - (t - at)
				if t - at < soon:
					S.horde.lane[0] = 0
			var by: Vector2 = rs[0]._sld_by
			var bare0: float = rs[1].current().cam_x[0] if rs[1].current() != null else 0.0
			var drawn0: float = rs[0].current().cam_x[0] if rs[0].current() != null else 0.0
			var went_p: float = SimWrap.sdx(px, P.x) / BH
			px = P.x
			for r in rs:
				r.step(S, VW, VH, ev)
			if at < 0:
				continue
			if not _plain(S, rs):   # (a split or a shot of its own took the picture: this one says nothing)
				print("  staged %d given up: a split or a shot after %d ticks" % [times, t - at])
				S.fighters[who].hd.phase = 2
				if times == 2:
					second.clear()
					leap = 0.0
				times -= 1
				at = -1
				continue
			var zoom: float = float(rs[0].current().cam_z[0]) / VW
			var move: float = rs[0]._sld_by.x - by.x
			var ran: float = went_p * BH - SimWrap.sdx(bare0, rs[1].current().cam_x[0])   # (how much further the player went than the picture without the move)
			var beyond: float = absf(move - clampf(ran, minf(move, 0.0), maxf(move, 0.0))) * zoom
			var whole_: float = absf(SimWrap.sdx(drawn0, rs[0].current().cam_x[0])) * zoom
			if beyond > FAST or whole_ > JOLT:
				print("  staged %d, %d ticks in: the move went %.4f of the width in a tick, %.4f of it beyond the player's own movement; the picture in all %.4f; %.1f to %.1f bh over" % [times, t - at, absf(move) * zoom, beyond, whole_, by.x / BH, rs[0]._sld_by.x / BH])
			if times == 2:
				if t > at:
					leap = maxf(leap, absf(went_p))
				if foe_only:
					var bare: float = rs[1].current().cam_x[0]
					print("  second, %d ticks in: blow %d, ran %.2f bh; enemy %.1f bh from them; over by %.2f bh; from the middle of the picture, widths: player %.3f, enemy %.3f; without the move: %.3f, %.3f" % [t - at, P.hd.at, went_p, SimWrap.sdx(P.x, S.fighters[who].x) / BH, rs[0]._sld_by.x / BH, SimWrap.sdx(rs[0].current().cam_x[0], P.x) * zoom, SimWrap.sdx(rs[0].current().cam_x[0], S.fighters[who].x) * zoom, SimWrap.sdx(bare, P.x) * zoom, SimWrap.sdx(bare, S.fighters[who].x) * zoom])
			most = maxf(most, beyond)
			drawn_most = maxf(drawn_most, whole_)
			old_most = maxf(old_most, absf(move) * zoom)
			var g = S.fighters[who]
			if t - at >= soon + maxi(0, long_ - 24) and _in(rs[1].current(), g.x, g.y, g.z, 20.0)[0]:
				seen[0] += 1
				if not _in(rs[0].current(), g.x, g.y, g.z, 20.0)[0]:
					lost += 1
					if times == 2:
						second.append(t - at - soon + 1)
			if t - at >= soon + long_ - 1:
				print("  staged %d: %.1f bh off, a wind-up of %d ticks: out on %d of its last %d" % [times, far / BH, long_, lost, mini(long_, 24)])
				if times == 2:
					second_done = true
				else:
					seen[1] += lost
				done += 1
				g.hd.phase = 2
				at = -1
	ok(done >= 8 and seen[0] >= 80 and seen[1] == 0, "staged: an enemy winds up on the player's other side while the picture is over for a slide, %d times: whole in the picture for the last 24 ticks before the blow, or all of a shorter wind-up, in all but the second (out on %d of the %d ticks the picture without the move shows it)" % [done, seen[1], seen[0]])
	print("  the second, carried along with the player, says nothing of an enemy when they leap (no row; the standing one is asked below): out on ticks %s" % str(second))
	ok(done >= 8 and most <= FAST, "... and it comes back for them by %.4f of the width in a tick at most beyond the player's own movement (line %.3f; the move in all %.4f)" % [most, FAST, old_most])
	ok(done >= 8 and drawn_most <= JOLT, "... the whole picture by %.4f in a tick at most (line %.3f; %s here: the leap has its own stage below)" % [drawn_most, JOLT, "the player goes %.2f bh in a tick in the second" % leap])


## The same with a leap of the player's own in it, looked for: at each moment the picture is over for a slide, in up to OWN_FIGHTS fights, somebody is put 7 bh off on the far side and begins a wind-up of
## 12 ticks SLD_SOON later. The first of them in which the player goes LEAP bh or more towards them in a tick, with the picture over by as much, is the stage, and it's named. None found is
## told and is no row: 58 and 66 moments on 29 December held none, and the leap set by hand (_foe_leap) is asked either way. (Until 29 December the second of _foe's eight had to hold such a leap: any change to the match took it away.) stands: they stay where they were put, as their speed says; without it they're
## carried along with the player, and only the picture's pace is asked.
const OWN_FIGHTS := 12
const LEAP_MOST := 134.0   # units in a tick: the fastest dash. A blow's flight ends on its own tick wherever its body is by then, so putting the body it goes at 7 bh off sent the player there in one tick
                           # (6.23 bh, 29 December): nothing a match does. A moment with a blow or a rush of the player's in hand isn't taken, and one with a faster tick in it is left out, and counted.
func _foe_own(size: String, stands: bool) -> void:
	var how: String = "standing where it was put" if stands else "carried along with the player"
	var tried := 0
	var fights := 0
	var left_out := 0
	var furthest := 0.0   # the most the player went towards one in a tick, in those passed over
	for n in range(OWN_FIGHTS):
		fights += 1
		var world: int = 7 if n % 2 == 0 else 9
		var S: SimState = _setup(world, size, 40 + n)
		var pad: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
		var rs: Array = [_rig(S, not old), _rig(S, false)]
		rs[0].sld_lets = false
		var soon: int = rs[0].sld_soon
		var at := -1
		var who := -1
		var way := 1.0
		var put := 0.0
		var leap := 0.0       # in this one: the first such leap, when, how far over the picture was, the picture's pace, the ticks out
		var when := -1
		var jumped := false
		var over := 0.0
		var pace_ := 0.0
		var outs: Array = []
		for t in range(3600):
			if S.horde.over != 0:
				break
			var P = S.fighters[0]
			P.hp = P.maxhp
			P.ki = maxf(P.ki, 60.0)
			var px: float = P.x
			SimCore.step(S, [_pad(S, 0, pad, t), null, null, null, null])
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			if at < 0 and P.hd.at == 0 and P.rush == null and _plain(S, rs) and absf(rs[0]._sld_by.x) > 2.0 * BH and rs[0]._sld.all(func(e): return e.go >= 1.0 and e.back <= 0.0):
				who = -1
				for k in range(SimHorde.seats, S.fighters.size()):
					if not S.fighters[k].out and S.fighters[k].hd != null and S.fighters[k].state != "launched" and not rs[0]._sld.any(func(e): return e.k == k):
						who = k
				if who >= 0:
					at = t
					way = -signf(rs[0]._sld_by.x)
					put = SimWrap.wrap(P.x + way * 7.0 * BH)
					leap = 0.0
					when = -1
					jumped = false
					pace_ = 0.0
					outs = []
					tried += 1
			if at >= 0:
				var g = S.fighters[who]
				g.x = put if stands else SimWrap.wrap(P.x + way * 7.0 * BH)
				g.y = P.y
				g.z = P.z
				g.vx = 0.0
				g.vy = 0.0
				S.horde.mark[who] = 0
				P.hd.phase = 2
				g.hd.phase = 3 if t - at >= soon else 2
				g.hd.ready = S.tick + soon - (t - at)
				if t - at < soon:
					S.horde.lane[0] = 0
			var by: float = rs[0]._sld_by.x
			var drawn: float = rs[0].current().cam_x[0] if rs[0].current() != null else 0.0
			for r in rs:
				r.step(S, VW, VH, ev)
			if at < 0:
				continue
			if not _plain(S, rs):   # (a split or a shot of its own took the picture)
				S.fighters[who].hd.phase = 2
				at = -1
				continue
			var went: float = SimWrap.sdx(px, P.x) * way / BH
			if t > at:
				jumped = jumped or absf(went) * BH > LEAP_MOST
				if not jumped:
					furthest = maxf(furthest, went)
				if when < 0 and went >= LEAP and by * way < 0.0 and absf(by) >= LEAP * BH:
					leap = went
					when = t - at
					over = absf(by) / BH
			pace_ = maxf(pace_, absf(SimWrap.sdx(drawn, rs[0].current().cam_x[0])) * float(rs[0].current().cam_z[0]) / VW)
			var g = S.fighters[who]
			if t - at >= soon and _in(rs[1].current(), g.x, g.y, g.z, 20.0)[0] and not _in(rs[0].current(), g.x, g.y, g.z, 20.0)[0]:
				outs.append(t - at - soon + 1)
			if t - at < soon + 11:
				continue
			g.hd.phase = 2
			at = -1
			left_out += int(jumped)
			if when < 0 or jumped:
				continue
			var stage: String = "fight %d on planet %d, tick %d, the %d. moment tried, %d left out for a tick over %.0f units; the player goes %.2f bh towards them %d ticks in, the picture over by %.1f bh" % [40 + n, world, t - soon - 11, tried, left_out, LEAP_MOST, leap, when, over]
			print("LEAP STAGE, %s: %s" % [how, stage])
			if stands:
				ok(outs.size() <= SECOND_MOST and outs == range(1, outs.size() + 1), "allowed by Game Design, section 16: with a leap of the player's in it, somebody 7 bh off with a wind-up of 12 ticks, %s, is out on the first %d of its 12 at most and whole from then to the blow (out on ticks %s)" % [how, SECOND_MOST, str(outs)])
			ok(pace_ <= JOLT, "... the whole picture by %.4f in a tick at most in it (line %.3f; %s)" % [pace_, JOLT, how])
			SimCore.dispose(S)
			return
		SimCore.dispose(S)
	print("NO STAGE, %s (told, no row: real play may not have the case): at %d moments in %d fights the player never goes %.1f bh or more in a tick towards somebody on the far side with the picture over by as much (%.2f at most; %d moments left out for a tick over %.0f units). The leap set by hand is asked in STAGED LEAPS" % [how, tried, fights, LEAP, furthest, left_out, LEAP_MOST])


## The camera leaves the match as it is.
func _same() -> void:
	var a: SimState = _setup(7, "medium", 5)
	var b: SimState = _setup(7, "medium", 5)
	var r: SplitRig = _rig(a, true)
	var pa: Dictionary = {"n": 0, "want": 0, "hold": 0, "stick": Vector2.ZERO, "habit": "toward", "last": 0}
	var pb: Dictionary = pa.duplicate()
	var seen := 0
	var parted := -1
	for t in range(1800):
		SimCore.step(a, [_pad(a, 0, pa, t), null, null, null, null])
		SimCore.step(b, [_pad(b, 0, pb, t), null, null, null, null])
		r.step(a, VW, VH, a.out.fx.duplicate())
		seen += int(not r._sld.is_empty())
		if parted < 0 and t % 30 == 29 and str(SimHash.stateHash(a)) != str(SimHash.stateHash(b)):
			parted = t
		for S in [a, b]:
			S.out.fx.clear()
			S.out.feed.clear()
	ok(seen > 60 and parted < 0, "the match is the same with this camera and with none (state hash every 30 of 1800 ticks; %d with a slide in hand%s)" % [seen, "" if parted < 0 else "; parted at %d" % parted])
	SimCore.dispose(a)
	SimCore.dispose(b)


## A scripted player who breaks the pack, juggles and ends every juggle along the ground, then goes for the next.
static func _pad(S: SimState, s: int, p: Dictionary, t: int) -> SimIntent:
	var i := SimIntent.new()
	var A = S.fighters[s]
	if A.out or A.hd.phase == 7:
		return i
	var k: int = S.horde.mark[s]
	if k < 0:
		return i
	var M = S.fighters[k]
	if M.out or M.hd.kind == 0:
		return i
	var dx: float = SimWrap.sdx(A.x, M.x)
	var dy: float = M.y - A.y
	var d: float = SimDetMath.hypot(dx, dy)
	if p.hold > 0:   # a held B
		p.hold -= 1
		i.sigHeld = p.hold > 0
		i.mx = p.stick.x
		i.my = p.stick.y
		return i
	if t < int(p.get("rest", 0)):   # (this one they watch)
		return i
	if d > 2.0 * BH:
		i.mx = clampf(dx / maxf(d, 1.0), -1.0, 1.0)
		i.my = clampf(dy / maxf(d, 1.0), -1.0, 1.0)
	if A.hd.at != 0 or t % 7 != s:
		return i
	if not DirHorde.broken(M):
		p.n = 0
		if d < 4.0 * BH:
			i.light = (t / 7) % 3 != 0
			i.heavy = not i.light
		return i
	if p.last != k * 100000 + S.horde.felled:
		p.last = k * 100000 + S.horde.felled
		p.n = 0
		var q: float = SimRng.keyed(int(S.game.seed), "pad", t * 2 + s)
		p.want = 1 + int(q * 3.0)
		p.habit = HABITS[int(q * 977.0) % HABITS.size()]
	if not DirHorde.jugOk(M) or d > 4.0 * BH:
		return i
	if p.n < p.want and not DirHorde._onGround(M):
		p.n += 1
		i.light = true
		return i
	var fw: float = 1.0 if dx >= 0.0 else -1.0
	p.stick = Vector2(fw, 0.0) if p.habit == "toward" else Vector2(fw * 0.8, -0.6)
	p["rest"] = t + 150 if (t / 7) % 2 == 0 else 0
	i.sig = true
	i.sigHeld = true
	p.hold = [2, 2, 14, 32][(t / 35) % 4]
	i.mx = p.stick.x
	i.my = p.stick.y
	return i


## Print only: with two players, what keeps the picture from setting off for this body on this tick. The stop told is measured from the player further from it
## and from the one higher over it, as the camera does.
func _why2(S: SimState, e) -> String:
	var far: Array = []
	var under: Array = []
	for i in range(2):
		far.append(absf(SimWrap.sdx(S.fighters[i].x, e.x)) / BH)
		under.append((S.fighters[i].y - e.y) / BH)
	var why: Array = []
	if e.no or e.let:
		why.append("let go or turned down before")
	if far.max() > CamParams.SLD_ASIDE:
		why.append("over 17 aside of %s" % ("both" if far.min() > CamParams.SLD_ASIDE else "one"))
	if under.max() > CamParams.SLD_DEEP:
		why.append("over 7 under %s" % ("both" if under.min() > CamParams.SLD_DEEP else "one"))
	if e.asked.x > e.asked.y:
		why.append("no room: needs %.1f bh, has %.1f%s" % [e.asked.x / BH, e.asked.y / BH, ", an enemy about to hit asks for it" if e.asked.x > far.max() * BH + 1.0 else ""])
	return "%s | from them %.1f and %.1f bh aside, %.1f and %.1f under" % [", ".join(why) if not why.is_empty() else "nothing of these on the last tick", far[0], far[1], under[0], under[1]]
