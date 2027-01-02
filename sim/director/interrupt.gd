class_name DirInterrupt
## Control-scheme step 3 (ADR 0008; control-rules.md sections 1, 2 and 6; docs/director/control-scheme-plan.md): what a
## fighter does inside an exchange, by an input of its own.
##  - The perfect block: a fresh guard press in the last ticks of a strike's wind-up. No damage; the attacker's string
##    ends and it staggers; the blocker's next attack is a riposte. A press outside a window locks it out for a while.
##  - The dodge-cancel: a dodge tap ends the exchange with no winner (the attacker at any time, the defender in a gap).
##  - The burst: a power tap shoves the rival away and ends the exchange. A guarding rival absorbs it.
##  - The reversal: the context button, in guard, just after a normal block: the defender's own heavy starts at once.
##  - A fully blocked string leaves its attacker behind for a few ticks: the guard's punish window.
##  - Staleness: the same attack many exchanges running winds up slower and is easier to perfect-block.
## The AI makes the same inputs by its level's numbers (DirAI.lv, data/director/ai.json). Nothing here runs in a profile
## without a perfectBlock block (the old profiles keep the parry), except the per-fighter state's bookkeeping.
##
## Per-fighter director state is f.act.dirI (integers, hashed; a granted field, sized here).

const PB_LOCK: int = 0      # S.tick until which a guard press cannot be a perfect block (the anti-mash lockout)
const REV_READY: int = 1    # S.tick from which the reversal is off cooldown
const OPEN_UNTIL: int = 2   # S.tick until which this fighter has an opening: its next attack starts at once ...
const OPEN_KIND: int = 3    # ... as OPEN_RIPOSTE, OPEN_RIPOSTE_LAUNCH or OPEN_PLAIN (a reversal, a punish)
const STALE_KEY: int = 4    # the last exchange this fighter started: weight, mode and direction
const STALE_N: int = 5      # exchanges in a row it started with that key
const BLOCKED: int = 6      # S.tick of its last normal block (the reversal's window)
const GUARDED: int = 7      # exchanges in a row it was attacked while guarding (the AI's "only guards" read)
const HIT_AT: int = 8       # S.tick it was last struck (the defender's dodge-cancel needs a gap)
const REV_TRIED: int = 9    # the exchange index in which the AI last weighed a reversal (one draw an exchange)
const LAST_START: int = 10  # the index of the last exchange it started (the queue's tie-break)
const WEIGHT_KEY: int = 11  # the weight of the last exchange it started ...
const WEIGHT_RUN: int = 12  # ... and how many it has started in a row with that weight (the AI's read of a repeated string)
const LANDED: int = 13      # strikes it has landed in the exchange now running (the earned launch)
const PHRASE_P: int = 14    # the press that started its exchange or its latest chain link, as the press log packs it
const TAKEN: int = 15       # blows it has taken unblocked in the exchange now running (a heavy "landing clean")
const LAST_END: int = 16    # how the last launch beat of its exchange ended: END_LAUNCH, END_KNOCK or END_STAY
const APPR_LEFT: int = 17  # ticks left of his approach (DirBands): the exchange starts when it reaches 0; 0 when none is on
const APPR_REQ: int = 18   # ... the press that began it: weight | (entry + 1) << 2 | its opening << 4
const APPR_TICK: int = 19  # ... and that press's tick (its place in the press log)
const TAUNT_AGE: int = 20  # ticks his far taunt has played (DirBands); 0 when none is open
const TAUNT_N: int = 21    # far taunts of his that were ignored since the two last traded blows (the guard against farming)
const AI_REACT: int = 22   # the AI's chosen answer to the rival's approach or taunt (DirBands.R_*)
const REACT_AT: int = 23   # ... and the ticks left of its reaction time
const AI_HOLD: int = 24    # the AI is holding an attack button for a charge: 1 light, 2 heavy
const GUARD_AT: int = 25   # S.tick of his last fresh guard press (two within the lockout's length start the lockout)
const BAND: int = 26       # the range band the pair is in, plus 1 (DirBands; held with hysteresis; 0 before the first tick)
const BLAST_LEFT: int = 27  # ticks left before his blast leaves (DirBlast); 0 when none is winding up
const BLAST_REQ: int = 28   # ... its weight | bolts queued behind it << 1 | a heavy's charge << 3 | the AI's charge target << 10
const BLAST_GROUP: int = 29 # the group of the volley he is firing (its first shot's id)
const BLAST_LAST: int = 30  # ... and the S.tick of its last bolt
const PB_SHOT: int = 31     # the shot his guard press marked for a perfect block: its group, or minus its id
const AI_SHOT: int = 32     # the last shot the AI weighed a perfect block against (the same key)
const BLAST_AT: int = 33    # S.tick of his last blast press
const PB_DEFL: int = 34     # ... and how many times the marked shot had been sent back when he marked it
const BURY_WAS: int = 35   # 1 while he lay buried last tick (DirBury)
const BURY_USED: int = 36  # 1 once the follow-up of this burial has been used
const SAFE_UNTIL: int = 37 # S.tick until which he is safe, just out of his crater
const BURY_AI: int = 38    # the AI rival's choice for this burial's follow-up (DirBury.AI_*)
const BUMP_AT: int = 39    # S.tick his upright slide ends early against an obstacle (DirLaunch); 0 when none
const BUMP_REQ: int = 40   # ... the obstacle's kind (1 wall, 2 heap, 3 rim) | the slide's speed in whole units a second << 4
const BAR_GROUP: int = 41  # the group of his last grouped shot a barrage counted (a split, a rain: once for the group); 0 when none
const SETUP_FRAC: int = 42 # the part of a set-up against him, in thousandths (a plain blur's ender is half of one)
const BURY_N: int = 43     # live ticks since he was buried (DirBury)
const BURY_SHOT: int = 44  # the id of the follow-up shot on its way to his crater; 0 when none
const BURY_BURST: int = 45 # 1 once the buried AI has drawn its burst for this burial
const BAR_1: int = 46      # his last three bolts that landed clean on the rival, newest first (DirBlast._barrage):
const BAR_2: int = 47      # ... each the tick it landed << 12 | its ticks of flight; 0 when none
const BAR_3: int = 48
const BAR_IMMUNE: int = 49 # S.tick until which a barrage cannot knock him back again
const BAR_GUARD: int = 50  # S.tick until which the AI holds guard against a barrage that is building on it
const BEAM_AI: int = 51    # the AI defender's plan for the beam coming at it (DirBeamPlay.AI_*)
const BEAM_FIRE: int = 52  # S.tick the beam aimed at him left
const BEAM_TRAVEL: int = 53   # the ticks his own main beam takes to reach its target; 0 when it is not on its way under the plays
const BEAM_REACH: int = 54 # ... and how far along it the target is, in whole units
const BEAM_DODGED: int = 55   # 1 once he tapped dodge inside the window of the beam coming at him
const FREE_UNTIL: int = 56 # S.tick until which the approach he starts cannot be stopped by a shot (a deflect earned it)
const CTX_SHOT: int = 57   # the shot (or volley) his context deflect is set for: its group, or minus its id; 0 when none
const CTX_DEFL: int = 58   # ... and that shot's deflect count when it was set
const SPRAY: int = 59      # his bolts' spread, in thousandths (the spray cone)
const APPR_WIND: int = 60  # the ticks of wind-up his lunge still holds before it moves (bands.lunge.windupTicks)
const N: int = 61
const END_NONE: int = -1   # LAST_END before any launch beat or launch: the exchange has sent nobody anywhere
const END_LAUNCH: int = 0
const END_KNOCK: int = 1
const END_STAY: int = 2
const NEVER: int = -100000
const OPEN_RIPOSTE: int = 1
const OPEN_RIPOSTE_LAUNCH: int = 2
const OPEN_PLAIN: int = 3
const BH: float = 75.0

const DATA_PATH: String = "res://data/director/interrupts.json"
const TIMING_PATH: String = "res://data/input/timing.json"
static var _data = null
static var _text: String = ""


## data/director/interrupts.json (costs, cooldowns, windows by strike class, staleness), plus Controls' perfect-block
## timing as data().timing (data/input/timing.json perfectBlock: the lockout and the assist factor).
## Brief 1 of the combat overhaul, grab and charges (Game Design, docs/design/grab-and-charges.md): one switch, interrupts.json
## grabCharge.enabled (off on main). While it is on, data() is the file with grabCharge.set merged in (each dotted path replaces the
## value it names; DirAI.skill() does the same with ai.json's grabCharge.set), and grabCharge.grab and .charge name the new rules
## (gcGrab, gcCharge). Off, data() is the file as it stands and a match is the same to the bit. A test forces it (setGrabChargeForce:
## 1 on, 0 off, -1 the data); the file's own switch is read once, at load.
static var _gcForce: int = -1
static var _gcFile: int = 0
static var _dataOn = null
static var _dataOnOf = null


static func setGrabChargeForce(v: int) -> void:
	_gcForce = v


static func grabChargeOn() -> bool:
	data()
	return _gcRaw()


static func _gcRaw() -> bool:
	return _gcFile == 1 if _gcForce < 0 else _gcForce == 1


## grabCharge.grab and .charge while the switch is on; {} while it is off.
static func gcGrab() -> Dictionary:
	return data().get("grabCharge", {}).get("grab", {}) if grabChargeOn() else {}


static func gcCharge() -> Dictionary:
	return data().get("grabCharge", {}).get("charge", {}) if grabChargeOn() else {}


## grabCharge C5 (charge.outlivesBrawl): a brawl's end doesn't end a held charge (DirBrawl._gcCarry).
static func gcOutlives() -> bool:
	return bool(gcCharge().get("outlivesBrawl", false))


## The merge: each dotted path of `set` replaces the value it names in `into`. A path whose parents don't all exist is skipped, and
## returned (the check reads them: none, as the data ships).
static func applySet(into: Dictionary, set: Dictionary) -> Array:
	var missed: Array = []
	for path in set.keys():
		if String(path).begins_with("_"):
			continue
		var ks: PackedStringArray = String(path).split(".")
		var d = into
		for k in range(ks.size() - 1):
			if not (d is Dictionary) or not d.has(ks[k]):
				d = null
				break
			d = d[ks[k]]
		if not (d is Dictionary) or not d.has(ks[ks.size() - 1]):
			missed.append(path)
			continue
		var v = set[path]
		d[ks[ks.size() - 1]] = v.duplicate(true) if (v is Dictionary or v is Array) else v
	return missed


static func data() -> Dictionary:
	if _data == null:
		_text = FileAccess.get_file_as_string(DATA_PATH)
		_data = JSON.parse_string(_text)
		var tt: String = FileAccess.get_file_as_string(TIMING_PATH)
		var tj = JSON.parse_string(tt)
		if _data == null or tj == null:
			push_error("DirInterrupt: could not parse " + DATA_PATH + " or " + TIMING_PATH)
			_data = {}
			return _data
		_data["timing"] = tj.perfectBlock
		_text += JSON.stringify(tj.perfectBlock)
		_gcFile = 1 if bool(_data.get("grabCharge", {}).get("enabled", false)) else 0
	if _gcRaw():
		if _dataOn == null or not is_same(_dataOnOf, _data):
			_dataOn = (_data as Dictionary).duplicate(true)
			applySet(_dataOn, _data.get("grabCharge", {}).get("set", {}))
			_dataOnOf = _data
		return _dataOn
	return _data


## The text the numbers came from, for DirData.dataHash() (the replay header).
static func dataText() -> String:
	data()
	return _text


## True in a profile that has the perfect block (dynamic). The old profiles keep the parry and none of this.
static func on() -> bool:
	return not DirData.perfectBlock().is_empty()


static func _size(f) -> void:
	if f.act.dirI.size() < N:
		f.act.dirI.resize(N)
		f.act.dirI[BLOCKED] = NEVER
		f.act.dirI[GUARD_AT] = NEVER
		f.act.dirI[BLAST_AT] = NEVER
		f.act.dirI[HIT_AT] = NEVER
		f.act.dirI[REV_TRIED] = -1
		f.act.dirI[STALE_KEY] = -1
		f.act.dirI[WEIGHT_KEY] = -1


static func gi(f, k: int) -> int:
	if f.act.dirI.size() < N:
		_size(f)
	return f.act.dirI[k]


static func si(f, k: int, v: int) -> void:
	if f.act.dirI.size() < N:
		_size(f)
	f.act.dirI[k] = v


## The opening f holds now (OPEN_*), or 0.
static func opening(S: SimState, f) -> int:
	return gi(f, OPEN_KIND) if S.tick < gi(f, OPEN_UNTIL) else 0


static func _open(S: SimState, f, kind: int, ticks: int) -> void:
	si(f, OPEN_UNTIL, S.tick + ticks)
	si(f, OPEN_KIND, kind)


# ---------------------------------------------------------------- staleness and the start of an exchange

## As A's attack starts (before it is planned): its repeat count, and the defender's guard run. Returns the ticks the
## repeat adds to the wind-up (control-rules.md section 6: after `after` exchanges with the same weight, mode and
## direction, windupPerRepeat ticks for each further one, at most windupMax).
static func onStart(S: SimState, ex, weight: int, mode: int, entry: int) -> int:
	var A = ex.A
	var D = ex.D
	si(A, LAST_START, ex.n)
	si(A, LANDED, 0)
	si(D, LANDED, 0)
	si(D, TAKEN, 0)
	si(A, TAKEN, 0)
	si(A, TAUNT_N, 0)   # blows are traded: an ignored far taunt pays again
	si(D, TAUNT_N, 0)
	var pp: int = DirAlchemy.at(A, DirExchange.planTick if DirExchange.planTick >= 0 else S.tick)
	si(A, PHRASE_P, pp if pp >= 0 and (pp & 1) == mini(weight, 1) else mini(weight, 1))   # the press log's newest press, when it is this one
	si(A, LAST_END, END_NONE)
	si(D, GUARDED, gi(D, GUARDED) + 1 if ex.sD == 1.0 else 0)
	si(A, WEIGHT_RUN, gi(A, WEIGHT_RUN) + 1 if gi(A, WEIGHT_KEY) == weight else 1)
	si(A, WEIGHT_KEY, weight)
	if not on() or weight == SimAct.SIG:
		si(A, STALE_KEY, -1)
		si(A, STALE_N, 0)
		return 0
	var key: int = weight + 4 * mode + 16 * (entry + 1)
	if gi(A, STALE_KEY) == key:
		si(A, STALE_N, gi(A, STALE_N) + 1)
	else:
		si(A, STALE_KEY, key)
		si(A, STALE_N, 1)
	var st: Dictionary = data().stale
	return mini(int(st.windupMax), int(st.windupPerRepeat) * maxi(0, gi(A, STALE_N) - int(st.after)))


## The ticks a's staleness adds to its rival's perfect-block window.
static func _staleWindow(a) -> int:
	var st: Dictionary = data().stale
	return mini(int(st.windowMax), int(st.windowPerRepeat) * maxi(0, gi(a, STALE_N) - int(st.after)))


# ---------------------------------------------------------------- the perfect block

## The window, in ticks before contact, in which f's fresh guard press perfect-blocks a strike of this class: the
## class's window (by the exchange's weight for an opener and a blast), times the assist, less two ticks for a
## one-armed guard, plus the class's early tolerance. -1 when the class has no window.
static func _window(f, cls: String, heavy: bool) -> float:
	var pb: Dictionary = data().perfectBlock
	if not pb.windows.has(cls):
		return -1.0
	var w = pb.windows[cls]
	var ticks: float = float(w.heavy if heavy else w.light) if w is Dictionary else float(w)
	if SimAct.assisted(f, "perfectBlockAssist"):
		ticks *= float(data().timing.assistFactor)
	if SimWounds.broken(f, SimWounds.ARMS):
		ticks -= float(pb.oneArmedOff)
	return ticks + float(pb.early.get(cls, pb.early["default"]))


## The pending beat f could perfect-block now, or null: a strike on f whose class has a window and whose wind-up is in
## its last ticks (plus the attacker's staleness); or, for the defender of a signature, the fire beat.
static func _windowBeat(S: SimState, ex, f):
	if ex == null:
		return null
	if ex.kind == "sig":
		if f != ex.D or ex.branch != "" or not DirData.beamAtFire():
			return null
		for b in ex.beats:
			if not b.done and b.op == "beamFire":
				var left: float = (b.t - ex.t) * DirData.TICKS_PER_SEC
				return b if left <= _window(f, "beam" if DirBeamPlay.on() else "heavy", true) + 0.5 and not b.args.get("perfect", false) else null
		return null
	var role: String = "A" if f == ex.A else "D"
	var allowed: bool = false
	# (the classes with a window are the keys of interrupts.json perfectBlock.windows)
	for b in ex.beats:
		if b.done or b.op != "strike" or b.args.d != role or b.args.o == null or b.args.get("sure", false):
			continue   # (a riposte and a reversal's heavy can't be blocked: melee-press-feel.md section 9f)
		if not allowed:
			if not DirData.allows(ex, "perfect_block"):
				return null   # (asked once there is a strike to ask it for: with none, the answer is null either way)
			allowed = true
		var cls: String = String(b.args.o.get("class", ""))
		var w: float = _window(f, cls, ex.kind == "heavy")
		if w < 0.0 or b.args.o.get("perfect", false):
			continue
		w += float(_staleWindow(ex.A if b.args.a == "A" else ex.D))
		w += float(SimForms.blockWiden(S, f))   # forms: a Trial form's wider perfect-block window (0 otherwise)
		var left2: float = (b.t - ex.t) * DirData.TICKS_PER_SEC
		if left2 <= w + 0.5:
			return b
		return null   # the next strike with a window has not reached it yet
	return null


## True when a strike on f is visibly winding up: the exchange's next strike on him with a perfect-block window lands
## within the longest wind-up (a heavy's), or a signature aimed at him is in its tell.
static func _windupShowing(ex, f) -> bool:
	if ex == null:
		return false
	if ex.kind == "sig":
		return f == ex.D and ex.branch == ""
	var role: String = "A" if f == ex.A else "D"
	var longest: float = float(DirData._prof().tempo.get("heavyWindup", 20.0))
	for b in ex.beats:
		if b.done or b.op != "strike" or b.args.d != role or b.args.o == null:
			continue
		if _window(f, String(b.args.o.get("class", "")), ex.kind == "heavy") < 0.0:
			continue
		return (b.t - ex.t) * DirData.TICKS_PER_SEC <= longest + 0.5
	return false


## A fresh guard press by f. Inside a window, and not locked out, it marks the strike: the block resolves when the
## strike lands. Outside a window, or during the lockout, it (re)starts the lockout. The guard itself is unaffected.
static func guardPress(S: SimState, f) -> bool:
	if not on():
		return false
	var b = _windowBeat(S, S.dirS.ex, f)
	var assist: bool = SimAct.assisted(f, "perfectBlockAssist")
	var last: int = gi(f, GUARD_AT)
	si(f, GUARD_AT, S.tick)
	if b == null and not (S.tick < gi(f, PB_LOCK) and not assist) and DirBlast.mark(S, f):
		return true   # a shot inside its window: the block resolves when it arrives (DirBlast.hit)
	if b != null and S.tick < gi(f, PB_LOCK) and not assist:
		DirExchange.refused(S, f, "block_lockout")   # it would have been a perfect block: the anti-mash lockout held it
	if b == null or (S.tick < gi(f, PB_LOCK) and not assist):
		# The lockout starts only when the press came during a visible wind-up and missed its window, or when two guard
		# presses come within the lockout's length of each other (agency-pass.md section 11, 3b). A single press with no
		# wind-up showing starts nothing: raising a guard as a rival flies in must not cost the perfect block.
		var lock: int = int(data().timing.antiMashLockout)
		if not assist and (_windupShowing(S.dirS.ex, f) or DirBlast.incoming(S, f) or S.tick - last <= lock):   # a shot on its way is a wind-up he can see
			si(f, PB_LOCK, S.tick + lock)
		return false
	if b.op == "beamFire":
		b.args["perfect"] = true
	else:
		b.args.o["perfect"] = true
	DirCamIntent.read(S, f, S.dirS.ex, b)   # the camera-intent feed: who wins the read
	return true


## The marked strike lands: a's strike is perfect-blocked by d (DirMelee.strike calls this in place of the hit).
static func perfectBlock(S: SimState, ex, a, d, o: Dictionary) -> void:
	var pb: Dictionary = DirData.perfectBlock()
	var c: Dictionary = data().perfectBlock
	if DirBrawl.isBrawl(ex) and DirBrawl.cfg().has("perfectBlock"):
		# Inside a brawl it resolves in place (melee-press-feel.md section 9f): he staggers where he is, the blocker has
		# the riposte, and the brawl goes on.
		var sep: bool = String(o.get("class", "")) == "heavy"   # a turned heavy or ender: a heavy riposte separates them
		d.ki = SimMathx.jmin(100.0, d.ki + float(c.ki))
		SimClock.hold(S, float(c.stopTicks) / DirData.TICKS_PER_SEC, a, d)
		SimFx.cue(S, d, "perfect_block", "", "")
		SimFx.ring(S, a.x + a.face * 30.0, a.y + 34.0, 700.0, "#9fe0ff", 0.4, 10.0)
		SimFx.banner(S, "PERFECT BLOCK", "#9fe0ff", 0.8)
		SimEvents.feed(S, d.name + " PERFECT BLOCK", a.name + " staggers in place; the next attack is a riposte" + (" (a heavy separates them)" if sep else ""))
		SimFx.parry(S, d, a)   # the mood and Pride read it as a parry
		DirBrawl.perfectBlocked(S, ex, a, d, o, sep)
		return
	_takeOver(ex)
	DirBrawl.over(S, ex, "perfect_block")
	ex.loser = S.fighters.find(a)
	d.ki = SimMathx.jmin(100.0, d.ki + float(c.ki))
	a.stunTicks = maxi(a.stunTicks, int(pb.staggerTicks))
	a.rush = null
	SimClock.hold(S, float(c.stopTicks) / DirData.TICKS_PER_SEC, a, d)
	var cls: String = String(o.get("class", ""))
	var launch: bool = cls == "heavy" or cls == "ender" or (ex.kind == "heavy" and not DirBrawl.isBrawl(ex))   # in a brawl the blow's own class says it
	_open(S, d, OPEN_RIPOSTE_LAUNCH if launch else OPEN_RIPOSTE, int(pb.riposteTicks))
	SimFx.cue(S, d, "perfect_block", "", "")
	SimFx.ring(S, a.x + a.face * 30.0, a.y + 34.0, 700.0, "#9fe0ff", 0.4, 10.0)
	SimFx.banner(S, "PERFECT BLOCK", "#9fe0ff", 0.8)
	SimEvents.feed(S, d.name + " PERFECT BLOCK", a.name + " staggers; the next attack is a riposte" + (" that launches" if launch else ""))
	SimFx.parry(S, d, a)   # the mood and Pride read it as a parry
	if d.ai != null and S.rng.next() < DirAI.lv().riposte:
		DirAlchemy.log(S, d, SimAct.HEAVY if launch else SimAct.LIGHT, d.act.mode)
		SimAct.push(d, SimAct.HEAVY if launch else SimAct.LIGHT, d.act.mode, 0, S.tick)


## The defender of a signature perfect-blocked the fire beat: a DEFLECT (DirBeam.opBeamFire). No damage, no stagger, no riposte.
static func deflect(S: SimState, d) -> void:
	d.ki = SimMathx.jmin(100.0, d.ki + float(data().perfectBlock.ki))
	SimFx.cue(S, d, "perfect_block", "", "")
	SimFx.banner(S, "DEFLECT", "#9fe0ff", 0.8)


## The exchange is taken over: nothing pending runs, the chain window is shut, and it ends this tick.
static func _takeOver(ex) -> void:
	for b in ex.beats:
		b.done = true
	ex.ext = null
	ex.cancel = true


# ---------------------------------------------------------------- once a live tick, before the beats

## The inputs of the tick, in the ruled order: perfect block, reversal, dodge-cancel, burst, the defender before the
## attacker. An input that comes after a takeover on the same tick is not charged.
static func tick(S: SimState) -> void:
	_bareAt = S.tick
	_bare = 0
	if S.game.ko != null or not on():
		return
	var ex = S.dirS.ex
	var order: Array = [ex.D, ex.A] if ex != null else S.fighters
	var fr: Array = DirGrapple.freeOf(S, order)   # in a catch or a clinch his presses are the grapple's, and only a burst breaks it
	for f in fr:
		if _human(f) and f.input.guardPress:
			guardPress(S, f)
	for f in fr:
		if f.input.context and f.stunTicks <= 0 and (f.ai != null or _human(f)):
			DirBlast.context(S, f)   # outside an exchange: a mine with the energy family held, the context deflect on a held guard
	# No press is silent (the HUD marks the cell): a cell with no move yet says so. RT with X, Y or A reaches the intent
	# as `special`, which nothing reads. A with no guard held, outside the energy family, has no reading either.
	for f in fr:
		if not _human(f):
			continue
		var cell: String = ""
		var bare: bool = f.input.context and bareA(S, ex, f)
		if bare:
			_bare |= 1 << S.fighters.find(f)   # told to the grapple before a reversal below changes what there is to reverse
		if f.input.special >= 1 and f.input.special <= 3:
			cell = EMPTY_CELLS[f.input.special - 1]
		elif f.input.context and (not f.input.guard or bare) and f.act.mode != 1 and DirGrapple.press(S, f):
			pass   # near, a grab; anywhere else, the taunt (docs/design/stick-lands.md)
		elif f.input.context and (not f.input.guard or bare) and f.act.mode != 1 and not DirGrapple.takesA(S, f):   # in a brawl, A is the grapple's
			cell = "a"
		if cell != "":
			SimFx.cue(S, f, "press_ack", "empty", cell)
			S.out.fx[S.out.fx.size() - 1].n = S.tick
	if ex != null:
		_aiBlocks(S, ex)
	var taken: bool = false
	for f in fr:
		if not taken and _human(f) and f.input.context and f.input.guard:
			taken = reversal(S, ex, f)
			# press.padAnswers: an A that does nothing here says why. Just after a block: the reversal can't be paid for, or is
			# in its wait. With no reversal to make, a shot coming at one in a brawl or an exchange of his can't be deflected.
			if not taken and DirBlast.padAnswers(f):
				if _revOpen(S, ex, f):
					if not _canReverse(S, ex, f):
						DirExchange.refused(S, f, "cooling" if S.tick < gi(f, REV_READY) else "no_energy")
				elif ex != null and (f == ex.A or f == ex.D) and DirBlast.incomingFor(S, f) != null:
					DirExchange.refused(S, f, "locked")
	for f in fr:
		if not taken and _human(f) and f.input.dodge:
			taken = dodgeCancel(S, ex, f)
	for f in order:
		if taken or not _human(f):
			continue
		var threatened: bool = ex != null and (f == ex.D or S.tick - gi(f, HIT_AT) <= int(data().burst.threatTicks))
		if _canBurst(S, f) and SimAct.wantsBurst(f, f.input, threatened):
			taken = burst(S, f)


## press.padAnswers (DirBlast.padAnswers): whether a player's A on a held guard has nothing to do there, no block to
## reverse and no shot coming to deflect. It is then a plain A. A block just taken is something to do even when the
## reversal can't be paid for, or is still in its wait: that A says why, and never grabs.
static func bareA(S: SimState, ex, f) -> bool:
	if not DirBlast.padAnswers(f) or not f.input.guard or f.act.mode == 1:
		return false
	return not _revOpen(S, ex, f) and DirBlast.incomingFor(S, f) == null


## bareA as this tick's interrupts read it, for the grapple's read of the same press inside a brawl (scratch, not state).
static func bareNow(S: SimState, f) -> bool:
	return _bareAt == S.tick and (_bare & (1 << S.fighters.find(f))) != 0


static var _bareAt: int = -1
static var _bare: int = 0


const EMPTY_CELLS: Array = ["x", "y", "a"]   # the cells of `special` 1 to 3: RT with X, Y, A


static func _human(f) -> bool:
	return f.ai == null and f.act.v2 and f.stunTicks <= 0


## The AI's perfect block: once for each strike with a window, one draw against R5's rate for the state it holds
## (plus heavyAdd against a heavy or an ender), times its level's share (moveset-rules.md section 11(g)). The idle training dummy never
## perfect-blocks a B heavy (DirBrawl.idleDummy: perfectVsHeavy).
static func _aiBlocks(S: SimState, ex) -> void:
	if ex.kind == "sig":
		return
	for f in [ex.D, ex.A]:
		if f.ai == null or f.stunTicks > 0 or DirGrapple.holds(f):
			continue
		var b = _windowBeat(S, ex, f)
		if b == null or b.args.o.get("weighed", false):
			continue
		if (b.t - ex.t) * DirData.TICKS_PER_SEC > 6.5:
			continue   # it presses well inside the window, not in the early tolerance
		b.args.o["weighed"] = true
		var lv: Dictionary = DirAI.lv()
		var st: int = int(f.ai.st)
		var r5: Dictionary = DirAI.skill().perfectBlock
		var p: float = float(r5.guard) if st == 1 else (float(r5.press) if st == 0 else 0.0)
		var cls: String = String(b.args.o.get("class", ""))
		if p > 0.0 and ((cls == "heavy") if DirBrawl.isBrawl(ex) else (cls != "opener" or ex.kind == "heavy")):
			p += float(r5.heavyAdd)
		var chance: float = p * float(lv.perfectBlockMul) * (float(lv.get("brawl", {}).get("perfectMul", 1.0)) if DirBrawl.isBrawl(ex) else 1.0)
		# A heavy it sees, a B wound in the open (brawl-second-pass.md section 14): its level's own share.
		if DirBrawl.isBrawl(ex) and int(b.args.get("bk", -1)) == DirBrawl.BIG and lv.get("brawl", {}).has("perfectVsHeavy"):
			chance = float(lv.brawl.perfectVsHeavy)
		if DirBrawl.isBrawl(ex) and lv.get("brawl", {}).has("perfectVsMash") and bool(DirBrawl.la().get("answer", {}).get("enabled", false)) and DirBrawl.mashing(S, ex.A if f == ex.D else ex.D):
			chance = maxf(chance, float(lv.brawl.perfectVsMash))   # 10-26 item 21: a mash is readable, so its level answers it
		if DirBrawl.isBrawl(ex) and int(b.args.get("bk", -1)) == DirBrawl.BIG and DirBrawl.idleDummy(f, ex.A if f == ex.D else ex.D, "perfectVsHeavy"):
			chance = 0.0   # the idle training dummy (ai.json idleDummy, Game Design, 2026-11-23): a held charge always connects in practice; the draw stays, so the stream doesn't shift
		if p > 0.0 and S.rng.next() < chance:
			guardPress(S, f)


# ---------------------------------------------------------------- the dodge-cancel

static func dodgeCancel(S: SimState, ex, f) -> bool:
	if ex == null:
		return DirBands.cancel(S, f)   # his own approach: nothing had started, so it costs nothing
	if ex.kind == "sig" or (f != ex.A and f != ex.D) or DirExchange.finisherPlanned(ex) or DirBury.diving(S, f):
		return false
	if DirBrawl.isBrawl(ex) and (ex.branch != "" or DirBrawl.sureAgainst(ex, f) or DirBrawl.open(S, f) or f.input.mx * SimMathx.jsign(SimWrap.sdx(f.x, (ex.D if f == ex.A else ex.A).x)) >= -SimAct.awayDead):
		return false   # in a brawl a dodge leaves only with the stick away (melee-press-feel.md section 2)
	var c: Dictionary = data().dodgeCancel
	# The attacker's cancel is free until his first wind-up starts (agency-pass.md section 1): he was flown in by the
	# director and may call it off. It still starts the short gap between dodges.
	var free: bool = c.get("freeBeforeWindup", false) and f == ex.A and ex.combo <= 1.0 and _beforeWindup(ex)
	if (not free and f.ki < float(c.ki)) or f.act.dodgeCool > 0 or f.state == "launched" or f.state == "down":
		return false
	if (f == ex.D or DirBrawl.isBrawl(ex)) and S.tick - gi(f, HIT_AT) < int(c.gapTicks):
		return false   # the defender cancels only in a gap between strikes, never in hit-stun
	if free:
		f.act.dodgeCool = int(c.freeGapTicks)
	else:
		f.ki -= float(c.ki)
		f.act.dodgeCool = int(c.cooldownTicks)
	_takeOver(ex)
	DirBrawl.gcBy(S, f)   # grabCharge C5: his own boost-away ends his charge
	DirBrawl.over(S, ex, "left")
	DirBrawl.gcClear()
	ex.loser = -1
	ex.A.rush = null
	ex.D.rush = null
	dash(f, ex.D if f == ex.A else ex.A, float(c.dash))
	SimFx.afterimage(S, f)
	SimFx.cue(S, f, "dodge_cancel", "", "")
	SimEvents.feed(S, f.name + " DODGE-CANCEL", "the exchange ends with no winner")
	return true


## The cancel's dash: in the held direction, or away from the rival o when none is held.
static func dash(f, o, speed: float) -> void:
	var mx: float = f.input.mx
	var my: float = f.input.my
	if mx == 0.0 and my == 0.0:
		mx = -SimDamage.jor(SimMathx.jsign(SimWrap.sdx(f.x, o.x)), f.face)   # no direction held: away from the rival
	var l: float = SimDetMath.hypot(mx, my)
	f.vx = mx / l * speed
	f.vy = my / l * speed


## True until the exchange's first wind-up starts: its wind beat is still pending.
static func _beforeWindup(ex) -> bool:
	for b in ex.beats:
		if b.op == "wind":
			return not b.done
	return false


# ---------------------------------------------------------------- the burst

static func _canBurst(S: SimState, f) -> bool:
	var c: Dictionary = data().burst
	var ex = S.dirS.ex
	if f.ki < float(c.ki) or f.act.burstCool > 0 or (f.state == "launched" and not DirRally.burstInFlight(S, f)) or DirRally.burstHeld(S, f) or (f.state == "down" and not DirBury.canBurst(f)):   # buried, he bursts out once the follow-up's time is over
		return false
	return ex == null or (ex.kind != "sig" and not DirExchange.finisherPlanned(ex) and not DirBury.diving(S, f) and not DirBrawl.doubling(ex))   # a burst cannot escape a dive on its way


## f bursts: a shove all round. A rival holding guard absorbs it and f staggers (the bait). Otherwise a rival in
## range is pushed away, and an exchange between them ends with no winner. No damage.
static func burst(S: SimState, f) -> bool:
	if not _canBurst(S, f):
		return false
	var c: Dictionary = data().burst
	var ex = S.dirS.ex
	var o = SimRoster.opp(S, f)
	f.ki -= float(c.ki)
	f.act.burstCool = int(c.cooldownTicks)
	DirBrawl.gcOwnAction(S, f, "a burst")   # grabCharge C5: his own burst ends a charge he holds outside a brawl
	DirBury.burstOut(S, f)   # a buried fighter's burst throws him out of his crater
	DirRally.burstOut(S, f)   # 23d: it breaks his daze, and ends a rally's flight
	SimFx.ring(S, f.x, f.y + 34.0, float(c.rangeBh) * BH * 2.0, f.aura, 0.5, 14.0, 0.0, SimFx.slotOf(S, f))
	if o.input.guard and o.stunTicks <= 0:
		f.stunTicks = maxi(f.stunTicks, int(c.baitStaggerTicks))
		SimFx.cue(S, f, "burst_absorbed", "", "")
		SimEvents.feed(S, f.name + " BURST", o.name + " was guarding and absorbs it; " + f.name + " staggers")
		DirBrawl.gcClear()   # (no brawl end read the burst's mark)
		return false
	var dx: float = SimWrap.sdx(f.x, o.x)
	if absf(dx) <= float(c.rangeBh) * BH and absf(o.y - f.y) <= float(c.rangeBh) * BH and o.state != "launched":
		o.rush = null
		o.vx = SimDamage.jor(SimMathx.jsign(dx), f.face) * float(c.pushSpeed)   # a shove, never a send (Combat, ADR 0015): with the walls on it stops at a building as a walked push does (the contact), no slam, no stagger, whatever pushSpeed (walls_check W8)
	if ex != null:
		_takeOver(ex)
		DirBrawl.over(S, ex, "burst")
		ex.loser = -1
		ex.A.rush = null
		ex.D.rush = null
	DirBrawl.gcClear()   # grabCharge C5: the burst's mark (gcOwnAction) was read by the brawl's end, or there was none
	SimFx.cue(S, f, "burst", "", "")
	SimEvents.feed(S, f.name + " BURST", "a shove; no damage, no winner")
	return true


## A chain reaches its next link: the AI defender, or a Simple-layout slot that pressed nothing, bursts out at its link.
static func onChainLink(S: SimState, ex) -> void:
	if not on():
		return
	var D = ex.D
	var at: int = int(DirAI.lv().burstAtLink) if D.ai != null else (int(data().burst.autoLink) if SimAct.assisted(D, "autoBurst") else 0)
	if at > 0 and int(ex.combo) >= at:
		burst(S, D)


# ---------------------------------------------------------------- the reversal and the punish window

## True when the attacker's last blow in this exchange was blocked: a blocked string opens no chain window (a chain
## follows a hit), and its attacker is left behind instead (onEnd).
static func lastBlowBlocked(S: SimState, ex) -> bool:
	var t0: int = S.tick - int(ex.t * DirData.TICKS_PER_SEC + 0.5) - 1
	return on() and gi(ex.D, BLOCKED) >= t0 and gi(ex.D, BLOCKED) == gi(ex.D, HIT_AT)


## d took a normal block (DirMelee.strike). The AI weighs its reversal once an exchange (R4's rates at medium).
static func onBlock(S: SimState, ex, d) -> void:
	si(d, BLOCKED, S.tick)
	if not on() or d.ai == null or (not DirBrawl.revDue(S, d) if DirBrawl.isBrawl(ex) else (d != ex.D or gi(d, REV_TRIED) == ex.n)):
		return
	si(d, REV_TRIED, ex.n)
	if not _canReverse(S, ex, d):
		return
	var rv: Array = DirAI.lv().reversal
	var patient: bool = d.act.guardSince >= 0 and S.tick - d.act.guardSince >= int(data().reversal.patientTicks) and d.ki > 25.0
	if S.rng.next() < float(rv[0] if patient else rv[1]):
		reversal(S, ex, d)


static func _cost(S: SimState, f) -> float:
	var c: Dictionary = data().reversal
	return float(c.kiPatient) if f.act.guardSince >= 0 and S.tick - f.act.guardSince >= int(c.patientTicks) else float(c.ki)


static func _canReverse(S: SimState, ex, f) -> bool:
	return _revOpen(S, ex, f) and S.tick >= gi(f, REV_READY) and f.ki >= _cost(S, f)


## A block of his that the reversal could answer, paid for or not.
static func _revOpen(S: SimState, ex, f) -> bool:
	if ex == null or DirBrawl.doubling(ex) or (f != ex.D and not (DirBrawl.isBrawl(ex) and f == ex.A)) or not DirData.allows(ex, "reversal") or DirBury.diving(S, f):
		return false
	return S.tick - gi(f, BLOCKED) <= int(data().reversal.afterBlockTicks)


## The guard-cancel counter: the attacker's string ends, and after a short turn the defender's own heavy starts at once,
## planned against the attacker as it then stands (it has no press of its own: its queue is dropped).
static func reversal(S: SimState, ex, f) -> bool:
	if not _canReverse(S, ex, f):
		return false
	var c: Dictionary = data().reversal
	f.ki -= _cost(S, f)
	si(f, REV_READY, S.tick + int(c.cooldownTicks))
	if DirBrawl.isBrawl(ex) and DirBrawl.cfg().has("reversal"):
		# Inside a brawl it resolves in place (melee-press-feel.md section 9f): his heavy lands as a brawl heavy, the
		# attacker staggers where he is, and the brawl goes on.
		var who = ex.D if f == ex.A else ex.A
		DirBrawl.reversed(S, ex, f, who)
		SimFx.cue(S, f, "reversal", "", "")
		SimFx.banner(S, "REVERSAL", "#ffd45a", 0.8)
		SimEvents.feed(S, f.name + " REVERSAL", "guard-cancel: its heavy lands in place")
		SimFx.parry(S, f, who)   # the mood reads it as it reads the perfect block (section 9f)
		return true
	_takeOver(ex)
	DirBrawl.over(S, ex, "reversal")
	ex.loser = -1
	var att = ex.D if f == ex.A else ex.A   # the fighter whose blow he blocked (in a brawl either may reverse)
	SimAct.clear(att)
	att.stunTicks = maxi(att.stunTicks, int(c.delayTicks) + int(c.landTicks))
	f.stunTicks = maxi(f.stunTicks, int(c.delayTicks))
	_open(S, f, OPEN_PLAIN, int(c.delayTicks) + int(c.landTicks))
	SimAct.clear(f)
	DirAlchemy.log(S, f, SimAct.HEAVY, f.act.mode)
	SimAct.push(f, SimAct.HEAVY, f.act.mode, 0, S.tick)
	SimFx.cue(S, f, "reversal", "", "")
	SimFx.banner(S, "REVERSAL", "#ffd45a", 0.8)
	SimEvents.feed(S, f.name + " REVERSAL", "guard-cancel: its own heavy starts")
	return true


## An exchange ends (DirExchange.endEx). A string that was blocked to its end leaves its attacker behind: it cannot act
## for behindTicks, and the guard has that long to start an attack at once. The AI takes it by its level's rate.
static func onEnd(S: SimState, ex) -> void:
	if not on() or ex.cancel or S.game.ko != null or not ex.tag.begins_with("PRESSURE"):
		return
	var n: int = int(data().blockedString.behindTicks)
	ex.A.stunTicks = maxi(ex.A.stunTicks, n)
	_open(S, ex.D, OPEN_PLAIN, n)
	var lv: Dictionary = DirAI.lv()
	if ex.D.ai != null and S.rng.next() < float(lv.punish):
		var pw: int = SimAct.HEAVY if S.rng.next() < float(lv.punishHeavy) else SimAct.LIGHT
		DirAlchemy.log(S, ex.D, pw, ex.D.act.mode)
		SimAct.push(ex.D, pw, ex.D.act.mode, 0, S.tick)
