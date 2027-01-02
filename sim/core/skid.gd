class_name SimSkid
extends RefCounted
## The skid's ways out, steps 1 and 2 (Game Design, docs/design/the-skid.md §2; the core's side and what others read:
## docs/architecture/skid-ways.md). A fighter in a ground slide after a send first ploughs: nothing opens until the send's own
## wait is over, they have slid 5 body heights and the thrower has been free to act. Then LT digs them in: the ground slows
## them faster, for the brake's energy. Letting go of a dig, with their own finger, is a try: under the line they get up in a
## short even stop; at the line or faster, once a skid, their feet go (the fall), and after that nothing; in a tumble over the
## always-works speed, nothing either. A dig held to the end leaves them free on the tick they stop.
##
## `open` is whether a let-go would get them up as things stand after the tick (the rumble and the postures follow it): said as
## it opens and as it closes. An LT still held from the skid doesn't dash until it is pressed again. Presses made late in a dig
## and while getting up are kept for the tick of control: keepLife says how long, and the director's queue and stick ask it.
##
## The switch is data/fight/skid.json "enabled" (off), which SimCore.newMatch copies into S.skidOn unless the setup has its own
## "skid"; the part switch ways.enabled. Off, nothing here runs: no state, no event, nothing hashed, and the file is not in a
## replay's data hash. The physics of the dig and the stop are WorldContact's (Body.grip, Body.stopT), so its predicted journey
## follows LT. Pile-On's pack is out of it (the-skid.md §8: Pile-On last); its players are in. No draw from S.rng anywhere here.
##
## What LT is here (Controls, docs/controls/lt-on-a-skid.md): SimIntent.brakeHeld is the finger on it, whatever else is held;
## SimIntent.brakeLetGo is the layout's one tick for their own finger coming off it, on every release, thrown or not. So a
## let-go counts only while the dig is on (the skid's own state), whenever that LT was pressed: a hold from before the throw
## counts like any other. The held bit going away is never read as a let-go. The host asks sendOf for the layout.
##
## LT down also keeps blows and catches off them (the-skid.md §3): handsOff says when, and Encounter obeys it; the air brake in a
## hop between two touches gives no control back before the skid has opened (SimBrake).
##
## Step 2, each part on its own switch (skid.json takeOff.enabled and stamina.enabled, or the setup's "takeOff" and "stamina").
## The take-off (S.takeOffOn): the let-go with the stick pushed up under takeOff.speed. They hold the slide's speed on the
## ground to the leaveTick'th tick, then are free and climbing (fly). Stamina (S.staminaOn): getting out costs a lump of the
## meter (SimFlee), full at the way's line and down to half at halfAt; too little to pay is the fall, like too fast.

const FILE: String = "res://data/fight/skid.json"
## The state the gameplay hash reads, only while S.skidOn (hash.gd).
const HASHED: Array = ["n", "at", "free", "down", "dig", "digT", "stopT", "fallT", "fell", "open", "noDash", "keep", "no", "upTick"]
## ... and step 2's, hashed only while S.takeOffOn or S.staminaOn, so step 1 hashes as it did.
const HASHED2: Array = ["armed", "offT", "offVx", "flyT", "sink", "openOff", "tired"]

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var on_: bool = false
static var ways: bool = false
static var minTicks: int = 8
static var maxTicks: int = 20
static var lowPower: float = 0.55
static var fullPower: float = 1.0
static var ploughBh: float = 5.0
static var throwerBlow: bool = true
static var throwerMaxT: int = 40
static var digGrip: float = 1.7
static var noEnergyShare: float = 0.5
static var upLine: float = 1200.0
static var hurtUpLine: float = 900.0
static var alwaysBelow: float = 600.0
static var stopTicks: int = 12
static var fallMul: float = 0.0
static var fallTicks: int = 20
static var forgiveTicks: int = 0
static var keepDigTicks: int = 20
static var graceTicks: int = 12
static var takeOn: bool = false
static var takeSpeed: float = 1800.0
static var stickMin: float = 0.5
static var _stickC: float = 0.0
static var _stickS: float = 0.0
static var leaveTick: int = 4
static var riseBh: float = 2.0
static var riseTick: int = 12
static var flyTicks: int = 15
static var bendRad: float = 0.0
static var stamOn: bool = false
static var priceLow: float = 40.0
static var lowTouch: float = 2000.0
static var priceHigh: float = 70.0
static var highTouch: float = 5600.0
static var getUpDiv: float = 3.0
static var halfShare: float = 0.5
static var offHalfAt: float = 900.0
static var upHalfAt: float = 600.0
static var fallShare: float = 0.5
## The tumble partway (step 3: not built here; World, VFX, Audio and Animation read these).
static var tumbleTicks: int = 30
static var tumbleHitTicks: Array = [3, 16]   # ticks of the tumble the shoulders, then the boots, hit on
static var tumbleEveryTicks: int = 40        # at most one in this many
static var tumbleMinSpeed: float = 900.0     # none started under this, the slide's speed


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var h := SimHash.Hasher.new()
	var j = FighterData._load(FILE, "fight/skid.json") if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_err("missing, or not an object")
		_d = {}
		_hash = h.hex()
		return
	_d = j
	h.text("fight/skid.json")
	FighterData._canon(h, j)
	h.text(SimBrake.dataHash())   # the dig's price (kiPerSec) and the send's power (fullSpeed) are the brake's
	_hash = h.hex()
	if not (j.get("enabled") is bool):
		_err("enabled must be true or false")
	on_ = j.get("enabled") == true
	var w: Dictionary = _obj(j, "ways")
	if not (w.get("enabled") is bool):
		_err("ways.enabled must be true or false")
	ways = w.get("enabled") == true
	var waits: Dictionary = _obj(w, "waits")
	var win: Dictionary = _obj(waits, "window")
	minTicks = _int("ways.waits.window.minTicks", win.get("minTicks"), 0)
	maxTicks = _int("ways.waits.window.maxTicks", win.get("maxTicks"), minTicks)
	lowPower = _num("ways.waits.window.lowPower", win.get("lowPower"), 0.0, 1.0)
	fullPower = _num("ways.waits.window.fullPower", win.get("fullPower"), lowPower, 2.0)
	if fullPower <= lowPower:
		_err("ways.waits.window.fullPower must be above lowPower")
		fullPower = lowPower + 1.0
	ploughBh = _num("ways.waits.ploughBh", waits.get("ploughBh"), 0.0, 1000.0)
	if not (waits.get("thrower") in ["blow", "free"]):
		_err("ways.waits.thrower must be \"blow\" or \"free\"")
	throwerBlow = waits.get("thrower") != "free"
	throwerMaxT = _int("ways.waits.throwerMaxT", waits.get("throwerMaxT"), 0)
	var dig: Dictionary = _obj(w, "dig")
	digGrip = _num("ways.dig.grip", dig.get("grip"), 1.0, 5.0)
	noEnergyShare = _num("ways.dig.noEnergyShare", dig.get("noEnergyShare"), 0.0, 1.0)
	var up: Dictionary = _obj(w, "getUp")
	upLine = _num("ways.getUp.speed", up.get("speed"), 1.0, 100000.0)
	hurtUpLine = _num("ways.getUp.hurtLegSpeed", up.get("hurtLegSpeed"), 1.0, upLine)
	alwaysBelow = _num("ways.getUp.alwaysBelow", up.get("alwaysBelow"), 0.0, hurtUpLine)
	stopTicks = _int("ways.getUp.stopTicks", up.get("stopTicks"), 1)
	var fall: Dictionary = _obj(w, "fall")
	fallMul = _num("ways.fall.upToMul", fall.get("upToMul"), 0.0, 10.0)
	fallTicks = _int("ways.fall.ticks", fall.get("ticks"), 1)
	forgiveTicks = _int("ways.fall.forgiveTicks", fall.get("forgiveTicks"), 0)
	keepDigTicks = _int("ways.keep.digTicks", _obj(w, "keep").get("digTicks"), 0)
	graceTicks = _int("ways.graceTicks", w.get("graceTicks"), 0)
	var off: Dictionary = _obj(j, "takeOff")
	if not (off.get("enabled") is bool):
		_err("takeOff.enabled must be true or false")
	takeOn = off.get("enabled") == true
	takeSpeed = _num("takeOff.speed", off.get("speed"), 1.0, 100000.0)
	var deg: float = _num("takeOff.stickDeg", off.get("stickDeg"), 0.0, 89.0)
	_stickC = SimDetMath.cos(deg * SimMathx.PI / 180.0)
	_stickS = SimDetMath.sin(deg * SimMathx.PI / 180.0)
	stickMin = _num("takeOff.stickMin", off.get("stickMin"), 0.0, 1.0)
	leaveTick = _int("takeOff.leaveTick", off.get("leaveTick"), 1)
	riseBh = _num("takeOff.riseBh", off.get("riseBh"), 0.0, 100.0)
	riseTick = _int("takeOff.riseTick", off.get("riseTick"), leaveTick)
	flyTicks = _int("takeOff.flyTicks", off.get("flyTicks"), riseTick - leaveTick + 1)
	bendRad = _num("takeOff.bendDeg", off.get("bendDeg"), 0.0, 90.0) * SimMathx.PI / 180.0
	var st: Dictionary = _obj(j, "stamina")
	if not (st.get("enabled") is bool):
		_err("stamina.enabled must be true or false")
	stamOn = st.get("enabled") == true
	var price: Dictionary = _obj(st, "takeOffPrice")
	priceLow = _num("stamina.takeOffPrice.low", price.get("low"), 0.0, 100.0)
	lowTouch = _num("stamina.takeOffPrice.lowTouch", price.get("lowTouch"), 0.0, 100000.0)
	priceHigh = _num("stamina.takeOffPrice.high", price.get("high"), priceLow, 100.0)
	highTouch = _num("stamina.takeOffPrice.highTouch", price.get("highTouch"), lowTouch + 1.0, 1000000.0)
	getUpDiv = _num("stamina.getUpDiv", st.get("getUpDiv"), 1.0, 100.0)
	halfShare = _num("stamina.halfShare", st.get("halfShare"), 0.0, 1.0)
	offHalfAt = _num("stamina.takeOffHalfAt", st.get("takeOffHalfAt"), 0.0, takeSpeed - 1.0)
	upHalfAt = _num("stamina.getUpHalfAt", st.get("getUpHalfAt"), 0.0, upLine - 1.0)
	fallShare = _num("stamina.fallShare", st.get("fallShare"), 0.0, 1.0)
	var tum: Dictionary = _obj(j, "tumble")
	tumbleTicks = _int("tumble.ticks", tum.get("ticks"), 1)
	var hits = tum.get("hitTicks")
	if hits is Array and hits.size() == 2:
		tumbleHitTicks = [_int("tumble.hitTicks", hits[0], 1), _int("tumble.hitTicks", hits[1], 1)]
		if tumbleHitTicks[0] >= tumbleHitTicks[1] or tumbleHitTicks[1] > tumbleTicks:
			_err("tumble.hitTicks must rise and stay inside tumble.ticks")
	else:
		_err("tumble.hitTicks must be two ticks")
	tumbleEveryTicks = _int("tumble.everyTicks", tum.get("everyTicks"), 1)
	tumbleMinSpeed = _num("tumble.minSpeed", tum.get("minSpeed"), 0.0, 100000.0)


static func enabled() -> bool:
	_ensure()
	return on_


## Step 2's two switches as the data has them.
static func takeOffEnabled() -> bool:
	_ensure()
	return takeOn


static func staminaEnabled() -> bool:
	_ensure()
	return stamOn


## ... and for one match (SimCore.newMatch): the data's, or the setup's "takeOff" and "stamina"; only with the ways on.
static func takeOffFor(S: SimState, setup: Dictionary) -> bool:
	_ensure()
	return S.skidOn and ways and setup.get("takeOff", takeOn) == true


static func staminaFor(S: SimState, setup: Dictionary) -> bool:
	_ensure()
	return S.skidOn and ways and setup.get("stamina", stamOn) == true


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## Tests only: read the file again on the next call.
static func reload() -> void:
	_d = null


## Each fighter's state for a new match (SimCore.newMatch), while the switch is on.
static func setup(S: SimState) -> void:
	_ensure()
	for f in S.fighters:
		f.skd = SimState.SkidState.new() if S.skidOn else null
		if f.skd != null:
			f.skd.n = f.launchN
		f.stm = SimFlee.newMeter() if S.staminaOn else null


# ------------------------------------------------------------------ what others read

## The send's number while this fighter is sent, else -1. The host tells Controls each tick, so a press made after the throw
## is known (a new number, sent again, starts over).
static func sendOf(f) -> int:
	return f.launchN if f.state == "launched" else -1


## Their get-up line: the speed under which letting go gets them up (lower with a battered or broken leg).
static func upSpeed(f) -> float:
	_ensure()
	return hurtUpLine if SimWounds.battered(f, SimWounds.LEGS) else upLine


## In a skid the ways out belong to: from the first touch of a send until its slide is over, hops and the get-up included.
## Not a signature's, finisher's or break's send (the air brake's rule), and not the pack's.
static func skidding(f) -> bool:
	return f.skd != null and not _pack(f) and f.state == "launched" and f.jContacts > 0 and not f.launchSpecial


## They have skidded on the ground on this send: a skip over water, or a bounce before the first slide, is not a skid yet.
static func slid(f) -> bool:
	return skidding(f) and f.skd.at >= 0


## The send's own wait is over. jT counts the ticks flown since the first touch, so asked before this tick's flight it answers
## for this tick, and asked after it, for the next.
static func waitDone(f) -> bool:
	var k = f.skd
	return k != null and k.at >= 0 and f.jT + 1 >= k.at


## They have ploughed far enough.
static func ploughed(f) -> bool:
	_ensure()
	return f.skd != null and f.slideD >= ploughBh * SimDepth.BH


## All three waits are over (the third, the thrower free to act since the send, is f.skd.free): LT can bite.
static func opened(f) -> bool:
	var k = f.skd
	return k != null and not k.no and k.free and f.state == "launched" and waitDone(f) and ploughed(f)


## A let-go would get them up as far as speed goes: the three waits over, on the ground, not flat from a fall or already
## getting out, and slow enough (under their line; in a tumble, under the always-works speed). With LT down, only once the dig
## bites: the let-go read is a dig's. A knocked-out body has no way out. The stamina's part is `show`'s and the let-go's.
static func canGetUp(f) -> bool:
	_ensure()
	return _inReach(f) and f.slide < upSpeed(f)


## ... and would take off with the stick pushed up: the same, under the take-off's speed.
static func canTakeOff(f) -> bool:
	_ensure()
	return _inReach(f) and f.slide < takeSpeed


## A take-off's full price, by their speed at the first touch (the-skid.md §2).
static func fullPrice(f) -> float:
	_ensure()
	return priceLow + (priceHigh - priceLow) * clampf((f.jV0 - lowTouch) / (highTouch - lowTouch), 0.0, 1.0)


## What a take-off costs let go at speed v: full at its line or faster, falling evenly to halfShare at offHalfAt.
static func takeOffPrice(f, v: float) -> float:
	return fullPrice(f) * _share(v, offHalfAt, takeSpeed)


## ... and a get-up: the take-off's over getUpDiv, full at the get-up's line or faster, halfShare at upHalfAt.
static func getUpPrice(f, v: float) -> float:
	return fullPrice(f) / getUpDiv * _share(v, upHalfAt, upLine)


## No blow and no catch lands on them (the-skid.md §3; Encounter's to obey, and shots are not its business): sliding or in a
## hop with LT down and not flat from a fall, getting up or taking off, and for graceTicks after a dig, a get-up, a take-off
## or a brake in a hop has given them control. The game asks only while they're sent: after control Encounter counts its own
## live ticks, which an attack ends, so the graceTicks part is read by skid_check alone.
static func handsOff(S: SimState, f) -> bool:
	var k = f.skd
	if k == null:
		return false
	_ensure()
	if k.upTick >= 0 and S.tick - k.upTick < graceTicks:
		return true
	return skidding(f) and (k.offT > 0 or (k.fallT == 0 and (k.down or k.stopT > 0)))


## How long a press they couldn't act on may wait, in ticks, for a fighter a skid has in hand, else `ticks` as it was. The
## presses of the last keepDigTicks of a dig and of the get-up are kept for the tick of control: the life starts at keepDigTicks
## while the dig bites, grows with the get-up, and on the tick of control is the two together (a dig to the stop: keepDigTicks).
static func keepLife(S: SimState, f, ticks: int) -> int:
	var k = f.skd
	if k == null:
		return ticks
	_ensure()
	if f.state == "launched":
		if k.stopT > 0:
			return keepDigTicks + stopTicks - k.stopT
		if k.offT > 0:
			return keepDigTicks + leaveTick - 1 - k.offT
		return keepDigTicks if k.dig else ticks
	if k.keep > 0 and k.upTick >= 0 and S.tick - k.upTick <= 1:
		return k.keep
	return ticks


## The air brake is giving them control back (SimBrake, before it does): in a skid's hop that is one of the ways LT frees them.
static func braked(S: SimState, f) -> void:
	if slid(f):
		f.skd.upTick = S.tick
		f.skd.keep = 0


## The air brake in a hop may only slow them: the skid has not opened yet (the-skid.md §3; SimBrake asks before it gives control back).
static func holdsBrake(f) -> bool:
	return ways and slid(f) and (not opened(f) or f.skd.offT > 0)   # (nor in a take-off's ticks: that way out is taken)


## The ground's friction on them, as a multiple of its own (WorldContact's Body.grip): more while LT bites, half the extra
## with no energy.
static func grip(f) -> float:
	var k = f.skd
	if k == null:
		return 1.0
	if k.offT > 0:
		return 0.0   # taking off: the slide holds its speed until they leave it
	if not k.dig:
		return 1.0
	_ensure()
	return 1.0 + (digGrip - 1.0) * (1.0 if f.ki > 0.0 else noEnergyShare)


## The send's own wait: ticks after the first touch for a send of power p (the brake's shape, ways.waits.window).
static func window(p: float) -> int:
	var k: float = SimMathx.jclamp((p - lowPower) / (fullPower - lowPower), 0.0, 1.0)
	return int(SimMathx.jround(float(minTicks) + float(maxTicks - minTicks) * k))


# ------------------------------------------------------------------ the tick

## Each live tick, every fighter while the switch is on (SimFighter.stepFighter, after the air brake's tick and before the
## state's branch). A new send ends the last one's skid; then the skid itself; then a held LT's dash.
static func tick(S: SimState, f, dt: float) -> void:
	_ensure()
	if not ways or _pack(f):
		return
	var k = f.skd
	if k.flyT > 0 and (f.state != "free" or f.rush != null or f.stunTicks > 0 or f.hp <= 0.0):
		if f.state == "free" and f.rush == null and f.launchN == k.n:
			f.vy = SimMathx.jmin(f.vy, 0.0)   # a stagger: the flight goes on without the climb's rise
		k.flyT = 0   # something else has them: the climb is over
	if f.launchN != k.n:
		_newSend(S, f)
	if not k.armed and not _stickUp(f.input):
		k.armed = true
	_slide(S, f, dt)
	_holdDash(f)


## After the state's branch (SimFighter.stepFighter's end): `open` and `close`, as a let-go would or would not get them out,
## speed and stamina both (the-skid.md §4). `up`: a get-up; `takeoff`: a take-off, with the stick then pushed up (never while
## one held since before the throw has not been let down); `tired`: a way is near and they haven't the stamina even to get up.
static func show(S: SimState, f) -> void:
	var k = f.skd
	var v: float = f.slide
	k.open = _said(S, f, "up", canGetUp(f) and (not S.staminaOn or v < alwaysBelow or _has(f, getUpPrice(f, v))), k.open)
	if S.takeOffOn:
		k.openOff = _said(S, f, "takeoff", k.armed and canTakeOff(f) and (not S.staminaOn or _has(f, takeOffPrice(f, v))), k.openOff)
	if S.staminaOn:
		var near: bool = canTakeOff(f) if S.takeOffOn else canGetUp(f)
		k.tired = _said(S, f, "tired", near and v >= alwaysBelow and not _has(f, getUpPrice(f, v)), k.tired)


static func _said(S: SimState, f, kind: String, now: bool, was: bool) -> bool:
	if now != was:
		_event(S, f, "open" if now else "close", kind, _speed(f), _dir(f))
	return now


## The take-off's climb (the-skid.md §2), SimFighter.stepFighter's flight while flyT runs, in place of the stick's: the slide's
## speed along the ground, riseBh up by riseTick (fast at first, easing out), and the stick's up and down bending the path
## bendDeg at most, down as well: pushed down they fly lower than the rise, never into the ground. Charge and dash aren't read. `o`: the one they face, as in flight; `x0`, `y0`, `z0`: where the tick found them.
static func fly(S: SimState, f, o, dt: float, x0: float, y0: float, z0: float) -> void:
	var k = f.skd
	var dx: float = SimWrap.sdx(f.x, o.x)
	if absf(dx) > 20.0:
		f.face = 1.0 if dx > 0.0 else -1.0
	var rise: int = riseTick - leaveTick + 1   # ticks of climbing, the leave tick the first
	var n: int = flyTicks - k.flyT + 1
	k.flyT -= 1
	var h: float = _risen(n, rise)
	var h0: float = _risen(n - 1, rise)
	var a: float = bendRad * SimMathx.jclamp(f.input.my, -1.0, 1.0)
	var lift: float = absf(k.offVx) * SimDetMath.sin(a)
	f.vx = k.offVx * SimDetMath.cos(a)
	f.vy = lift + (h - h0) / dt
	if S.depthOn:   # no stick steers depth: a velocity there dies away as in any flight
		var ease: float = 1.0 - SimDetMath.pow(0.0008, dt)
		f.vz += (0.0 - f.vz) * ease
		f.vzX += (0.0 - f.vzX) * ease
	if S.wellOn:
		f.x = SimWrap.wrap(f.x + (f.vx + SimWell.drawX(S, f)) * dt)
		f.y += (f.vy + SimWell.drawY(S, f)) * dt
	else:
		f.x = SimWrap.wrap(f.x + f.vx * dt)
		f.y += f.vy * dt
	# Ground that rises into the climb lifts them with it: they keep the height over it that this path has, which is the rise's
	# own, less what the stick has bent it down.
	k.sink -= SimMathx.jmin(lift, 0.0) * dt
	var keep: float = SimMathx.jmax(0.0, h - k.sink)
	var g: float = SimFighter.floorFor(S, f, f.x, f.z, y0, x0, z0) + keep
	if f.y < g:
		f.y = g
	if keep <= 0.0 and f.vy < 0.0:
		f.vy = 0.0   # skimming the ground
	if f.y > SimConst.CEILING:
		f.y = SimConst.CEILING
		f.vy = 0.0
	if k.flyT == 0:
		f.vy = lift   # the climb is over: only the bend goes on into free flight


static func _risen(n: int, over: int) -> float:
	var t: float = clampf(float(n) / float(over), 0.0, 1.0)
	return riseBh * SimDepth.BH * (1.0 - (1.0 - t) * (1.0 - t))


static func _newSend(S: SimState, f) -> void:
	var k = f.skd
	if k.dig:
		_digOff(S, f, "hit", _dir(f))
	if k.open:   # still under the last send's number
		k.open = false
		_event(S, f, "close", "up", _speed(f), _dir(f))
	if k.openOff:
		k.openOff = false
		_event(S, f, "close", "takeoff", _speed(f), _dir(f))
	if k.tired:
		k.tired = false
		_event(S, f, "close", "tired", _speed(f), _dir(f))
	k.n = f.launchN
	k.at = -1
	k.free = false
	k.stopT = 0
	k.fallT = 0
	k.fell = false
	k.keep = 0
	k.no = f.launchSpecial
	k.upTick = -1
	k.down = false
	k.armed = false
	k.offT = 0
	k.flyT = 0


## From the send on it watches whether the thrower has been free. While they slide on the ground and the skid is open: LT held
## digs, whenever it was pressed, and a let-go with the dig on is read against their speed on that tick (the edge arrives on
## every release, thrown or not: only the dig being on lets it count). Under way, a get-up runs itself (WorldContact counts it down), and after a fall they
## are flat for its ticks, LT ignored.
static func _slide(S: SimState, f, dt: float) -> void:
	var k = f.skd
	if f.state != "launched":   # the skid is over, or there is none
		k.down = false
		if k.dig:
			_digOff(S, f, "end", _dir(f))
		k.stopT = 0
		k.fallT = 0
		k.offT = 0
		return
	if k.no:
		return
	var i: SimIntent = f.input
	var held: bool = i.brakeHeld
	k.down = held
	if k.offT > 0:   # taking off: LT is ignored, and they leave on the tick this runs out
		if f.hp <= 0.0:
			k.offT = 0   # knocked out on the way: no way out, and the slide runs on
			return
		k.offT -= 1
		if k.offT == 0:
			_leave(S, f)
		return
	if f.slide > 0.0 and k.at < 0:   # the first tick on the ground: the skid has started, and the send's own wait is set
		k.at = window(SimBrake.power(f, f.jV0))
	if not k.free and k.at >= 0 and (_throwerFree(S, f) or f.jT + 1 >= throwerMaxT):   # (the third wait, once a skid; a thrower tied up elsewhere counts from tick throwerMaxT)
		k.free = true
	var flat: bool = k.fallT > 0
	if flat:   # LT is ignored
		k.fallT -= 1
	if f.slide <= 0.0:   # in the air: a hop, or not down yet
		k.stopT = 0   # a get-up ends if the ground is taken from under them (a drop over a body height)
		if k.dig:
			_digOff(S, f, "air", _dir(f))
		return
	if k.stopT > 0 or flat or not opened(f):   # getting up, flat, or still ploughing
		return
	if i.brakeLetGo and k.dig:   # their own finger, off a dig
		var bit: int = k.digT
		_digOff(S, f, "released", _dir(f))
		_letGo(S, f, bit)
		return
	if not held or i.brakeLetGo:
		if k.dig:
			_digOff(S, f, "released", _dir(f))
		return
	if not k.dig:
		k.dig = true
		k.digT = 0
		_event(S, f, "dig_on", "held", f.slide, _dir(f))
	k.digT += 1
	f.ki = SimMathx.jmax(0.0, f.ki - SimBrake.kiPerSec * dt)


## The release of a dig, read against their speed, the stick and the stamina (the-skid.md §2). `bit`: the ticks that dig had
## bitten.
static func _letGo(S: SimState, f, bit: int) -> void:
	var k = f.skd
	var v: float = f.slide
	var up: float = upSpeed(f)
	var d: float = _dir(f)
	if _rolling(f):   # a tumble still fast: letting go is switched off (no fall, no price)
		_event(S, f, "let_go", "tumble", v, d)
		return
	var off: bool = S.takeOffOn and k.armed and _stickUp(f.input)   # they asked to take off
	var offCost: float = takeOffPrice(f, v) if S.staminaOn else 0.0
	var upCost: float = getUpPrice(f, v) if S.staminaOn else 0.0
	if off and v < takeSpeed and (not S.staminaOn or _has(f, offCost)):
		k.offT = leaveTick - 1
		k.offVx = d * v * f.launchT
		_event(S, f, "let_go", "takeoff", v, d, float(k.offT))
		_pay(S, f, "takeoff", offCost, d)
		SimDir.leaves(S, f)   # no hands on them, and a chase ends here
		if k.offT == 0:
			_leave(S, f)
	elif v < up and (not S.staminaOn or v < alwaysBelow or _has(f, upCost)):   # (too little for a take-off and slow enough: up)
		k.stopT = stopTicks
		_event(S, f, "let_go", "up", v, d)
		_event(S, f, "get_up", "", v, d, float(stopTicks))
		_pay(S, f, "up", upCost, d)
	elif fallMul > 0.0 and v >= up * fallMul:   # only with a limit set
		_event(S, f, "let_go", "hand", v, d)
	elif k.fell:   # one fall a skid
		_event(S, f, "let_go", "spent", v, d)
	elif bit <= forgiveTicks:
		_event(S, f, "let_go", "forgiven", v, d)
	else:   # too fast, or too tired
		k.fell = true
		k.fallT = fallTicks
		_event(S, f, "let_go", "fall", v, d)
		_event(S, f, "fall", "", v, d, float(fallTicks))
		_pay(S, f, "fall", fallShare * (offCost if off else upCost), d)


## The price, paid at once from the meter, at most what's there. Nothing and no event with stamina off.
static func _pay(S: SimState, f, why: String, cost: float, d: float) -> void:
	if S.staminaOn:
		_event(S, f, "paid", why, SimFlee.spend(S, f, cost), d)


## The take-off's last tick on the ground: the journey ends where they leave it (WorldContact.takeOffEnd), and they're free.
static func _leave(S: SimState, f) -> void:
	var v: float = absf(f.skd.offVx) / f.launchT
	var d: float = _dir(f)
	WorldContact.takeOffEnd(S, f)
	_gone(S, f, v, d)


## Control at the take-off's leave: the grace, the kept presses and the climb.
static func _gone(S: SimState, f, v: float, d: float) -> void:
	var k = f.skd
	k.offT = 0
	k.down = false
	k.upTick = S.tick
	k.keep = keepDigTicks + leaveTick - 1
	_event(S, f, "stop", "takeoff", v, d)
	if f.hp > 0.0:   # (what the slide still had to deal can be the last of them)
		k.flyT = flyTicks
		k.sink = 0.0
		_event(S, f, "take_off", "", v, d, float(flyTicks))


## An LT still held from the skid doesn't dash until it is pressed again.
static func _holdDash(f) -> void:
	var k = f.skd
	if not f.input.brakeHeld:
		k.noDash = false
		return
	if slid(f):
		k.noDash = true
	if k.noDash:
		f.input.dash = false


## WorldContact's end of a journey (`how` its Body.end, `d` its direction): true when the skid ends with them free (got up, or
## dug all the way to the stop), not down.
static func ended(S: SimState, f, how: String, d: float) -> bool:
	var k = f.skd
	if k == null:
		return false
	var got: bool = how == "up"
	var dug: bool = k.dig
	if k.dig:
		_digOff(S, f, "end", d)
	k.stopT = 0
	k.fallT = 0
	if k.offT > 0:   # the skid ended before the tick they were to leave on: run out, they leave from here
		if how == "water" or how == "wall" or f.hp <= 0.0:   # into the sea or a wall, or knocked out: no take-off
			k.offT = 0
			return false
		_gone(S, f, absf(k.offVx) / f.launchT, d)
		return true
	if not (got or (dug and (how == "stop" or how == "tumble"))):
		return false
	k.upTick = S.tick
	k.keep = keepDigTicks + (stopTicks if got else 0)
	_event(S, f, "stop", "up" if got else "dug", 0.0, d)
	return true


## The thrower can act: out of the exchange or the recovery that sent them, and not staggered; and, as the data reads it
## ("blow", Game Design's), with no exchange running and the director's pause after the launch over, so a blow of theirs
## could land again. The whole pause, whoever threw: it is the computer's (a person's press is let through sooner,
## DirPress), and what Combat counted. "free" reads them as on their own again. A send with no thrower has none to wait for.
static func _throwerFree(S: SimState, f) -> bool:
	var by = f.launchBy
	if by == null or by == f:
		return true
	return by.stunTicks <= 0 and (by.state == "free" or by.state == "charging") and not (throwerBlow and (SimDir.exOf(S) != null or S.dirS.cool > 0.0))


## A tumble too fast for a let-go to do anything.
static func _rolling(f) -> bool:
	return f.tumbleT >= 0 and f.slide >= alwaysBelow


static func _digOff(S: SimState, f, why: String, d: float) -> void:
	f.skd.dig = false
	_event(S, f, "dig_off", why, _speed(f), d)


## Their speed for an event: the slide's, or in the air the flight's with the launch's traversal factor divided out.
static func _speed(f) -> float:
	return f.slide if f.slide > 0.0 else SimDetMath.hypot(f.vx / SimMathx.jmax(1.0, f.launchT), f.vy)


static func _event(S: SimState, f, text: String, kind: String, v: float, d: float, dur: float = 0.0) -> void:
	SimFx.skid(S, f, text, kind, v, d, f.skd.n, dur)


static func _dir(f) -> float:
	return 1.0 if f.vx >= 0.0 else -1.0


## The stick pushed up for a take-off: takeOff.stickDeg or more above level, and pushed at least stickMin.
static func _stickUp(i: SimIntent) -> bool:
	return i.my > 0.0 and i.mx * i.mx + i.my * i.my >= stickMin * stickMin and i.my * _stickC >= absf(i.mx) * _stickS


## Their hands are in the ground, or could be: the three waits over, on the ground, not flat or already getting out, not in a
## tumble too fast, alive, and with LT down only once the dig bites.
static func _inReach(f) -> bool:
	var k = f.skd
	if not ways or not skidding(f) or k.stopT > 0 or k.fallT > 0 or k.offT > 0 or f.slide <= 0.0 or not opened(f):
		return false
	return not _rolling(f) and f.hp > 0.0 and (not k.down or k.dig)


static func _has(f, price: float) -> bool:
	return SimFlee.meterOf(f).wind >= price


static func _share(v: float, halfAt: float, line: float) -> float:
	return halfShare + (1.0 - halfShare) * clampf((v - halfAt) / (line - halfAt), 0.0, 1.0)


static func _pack(f) -> bool:
	return f.hd != null and f.hd.kind != 0


static func _obj(d: Dictionary, key: String) -> Dictionary:
	var v = d.get(key, {})
	if not (v is Dictionary):
		_err(key + " must be an object")
		return {}
	return v


static func _num(where: String, x, lo: float, hi: float) -> float:
	if not (x is float or x is int) or float(x) < lo or float(x) > hi:
		_err(where + ": a number from %s to %s" % [str(lo), str(hi)])
		return lo
	return float(x)


static func _int(where: String, x, lo: int) -> int:
	if not (x is float or x is int) or float(x) != floor(float(x)) or float(x) < float(lo):
		_err(where + ": a whole number, %d or more" % lo)
		return lo
	return int(x)


static func _err(msg: String) -> void:
	_errors.append("fight/skid.json: " + msg)
	if not FighterData.quiet:
		push_error("SimSkid: fight/skid.json: " + msg)
