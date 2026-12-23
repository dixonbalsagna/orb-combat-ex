class_name DirShotDodge
## The computer's timed sidestep against seekers (Game Design, docs/design/ballistic-shots.md sections 1, 7 and 9; the EP's brief of
## 2026-11-28), under the ballistic switch (shots.json ballistic.enabled, SimShots.ballistic()): with dodgeWindowPasses off a shot that
## touches him hits, and only a late change of course beats a seeker. So, as a player does with LT:
##  - each arrival of a seeker at the computer (a bolt, an arc shot, a charged shot; a volley is one arrival, a shot sent back is a new
##    one) gets one keyed draw (shot.sidestep) at its level's dash-out chance (ai.json levels dashOut, the stand-in's M3 rates; the beam trial's step out reads it too);
##  - a second keyed draw (shot.sidestepAt) picks the tick it starts, inside its kind's window of ticks before the arrival
##    (seekerDodge.window: inside section 10's real windows from 2,400, LT and up held: the bolt 7 to 13, the charged shot 6 to 15). The arrival is
##    read as a player sees it, each tick: the shot's distance over its closing speed (eta), not the flight time solved at the fire,
##    which runs long when the computer flies at the shooter;
##  - then it holds LT's dash across the shot's line, on the upward side, for seekerDodge.holdTicks (15, the ruled dash). Already flying
##    too fast for a fresh burst (SimKick's own test: half his flat out, kick.json startBelow), it starts in its kind's fastWindow, earlier
##    (section 10: about 15 ticks of LT begun 16 to 30 out, then let go, dodges a bolt): a held course only steers round by the flight's
##    lag, and the held windows are for a fresh dash. Still well inside the 25 ticks
##    out where a seeker corrects (section 1). A step begun from near rest keeps its dash past the hold while the shot still closes
##    (up to two holds more), so its own plan doesn't fly it back into a seeker that hasn't passed (section 2: one pass); one begun flying
##    fast ends with the hold near the arrival, and its own plan's next move is a second change of course (a held one is caught).
## Only when it can act: free or charging, not stunned, not in a brawl. Off (ballistic off, or no seekerDodge block): nothing.
## State: three integers after the beam trial's on f.act.dirI (SD_UNTIL: the tick its step ends, plus 1; SD_KEY: the arrival it stepped
## out of, plus 1; SD_DIR: the dash's direction, mx and my x 1024, each offset by 2048, packed in 24 bits: the slots are 32-bit;
## SD_LEAD: 1 when it began flying fast, in fastWindow).

const SD_UNTIL: int = 0
const SD_KEY: int = 1
const SD_DIR: int = 2
const SD_LEAD: int = 3
const N: int = 4
static var _chance: float = -1.0   # tools only (shot_dodge_check): the dash-out chance forced, -1 the level's


static var _at_b: int = -1
static func _b() -> int:
	if _at_b < 0:
		_at_b = DirBeamSpace._b() + DirBeamSpace.N
	return _at_b   # after the beam trial's six


static func _g(f, k: int) -> int:
	var i: int = _b() + k
	return f.act.dirI[i] if i < f.act.dirI.size() else 0


static func _s(f, k: int, v: int) -> void:
	if f.act.dirI.size() < _b() + N:
		f.act.dirI.resize(_b() + N)
	f.act.dirI[_b() + k] = v


static func cfg() -> Dictionary:
	return DirAI.skill().get("seekerDodge", {})


static func on() -> bool:
	return SimShots.ballistic() and not cfg().is_empty()


## The level's chance to step out of an arrival (ai.json levels dashOut).
static func chance() -> float:
	return _chance if _chance >= 0.0 else float(DirAI.lv().get("dashOut", 0.0))


static func setChance(v: float) -> void:
	_chance = v


## Each tick of the computer's input (DirAI.aiInput, before its own plan): True while it sidesteps a seeker, its input set.
static func aiSidestep(S: SimState, f, i) -> bool:
	if not on() or f.ai == null:
		return false
	var until: int = _g(f, SD_UNTIL)
	if until > S.tick:
		_press(f, i)
		return true
	if until != 0 and _g(f, SD_LEAD) == 0 and S.tick < until + 2 * int(cfg().get("holdTicks", 15)) and _coming(S, f):
		_press(f, i)
		return true   # the dash goes on until the shot passes
	if until != 0:
		_s(f, SD_UNTIL, 0)
	if (f.state != "free" and f.state != "charging") or f.stunTicks > 0 or DirBrawl.inBrawl(S, f) or DirBeamMove._g(f, DirBeamMove.M_AIT) != 0:
		return false   # (the last: it's charging a beam, armoured, and goes on: a dash lets its stick go, which would fire the beam at the stage it has)
	var slot: int = S.fighters.find(f)
	var win: Dictionary = cfg().get("window", {})
	for sh in S.shots:
		if sh.dead or sh.fresh or sh.mode != SimShots.SEEK or sh.tgt != slot or sh.owner == slot or not win.has(sh.kind):
			continue
		var lead: bool = SimDetMath.hypot(f.vx, f.vy) >= SimKick.startBelow * SimShots.flatOut(S, f)   # too fast for a fresh burst
		var w: Array = cfg().get("fastWindow", {}).get(sh.kind, win[sh.kind]) if lead else win[sh.kind]
		var left: int = eta(f, sh)
		var base: int = ((sh.group if sh.group != 0 else 1000000 + sh.id) * 16 + (sh.deflected & 15))   # one arrival: a volley once, a shot sent back anew
		if _g(f, SD_KEY) == base + 1 or left < int(win[sh.kind][0]):
			continue   # stepped out of already, or too late to change course (the ruled window's end, flying fast or not)
		var idx: int = base * 8 + slot
		if SimRng.keyed(int(S.game.seed), "shot.sidestep", idx) >= chance():
			continue
		var at: int = int(w[0]) + int(floor(SimRng.keyed(int(S.game.seed), "shot.sidestepAt", idx) * float(int(w[1]) - int(w[0]) + 1)))
		if left > at:
			continue
		var v: float = SimDetMath.hypot(sh.vx, sh.vy)
		var mx: float = -sh.vy / v if v > 0.0 else 0.0
		var my: float = sh.vx / v if v > 0.0 else 1.0
		if my < 0.0:
			mx = -mx
			my = -my   # across its line, on the upward side
		_s(f, SD_KEY, base + 1)
		_s(f, SD_LEAD, 1 if lead else 0)
		_s(f, SD_DIR, (int(round(mx * 1024.0)) + 2048) * 4096 + (int(round(my * 1024.0)) + 2048))
		_s(f, SD_UNTIL, S.tick + int(cfg().get("holdTicks", 15)))
		SimEvents.feed(S, f.name + " SIDESTEPS", "a " + sh.kind + " " + str(left) + " ticks out: LT across its line" + (", early (flying fast)" if lead else ""))
		_press(f, i)
		return true
	return false


## The arrival it stepped out of still closes on him: a live seeker of that arrival (SD_KEY) whose distance still falls.
static func _coming(S: SimState, f) -> bool:
	var slot: int = S.fighters.find(f)
	for sh in S.shots:
		if sh.dead or sh.mode != SimShots.SEEK or sh.tgt != slot:
			continue
		if ((sh.group if sh.group != 0 else 1000000 + sh.id) * 16 + (sh.deflected & 15)) + 1 == _g(f, SD_KEY) and eta(f, sh) < (1 << 20):
			return true
	return false


## The ticks until sh reaches f as he sees it: its distance to his centre over its closing speed (the shot's velocity less his, along
## the line between them). A shot not closing reads as far off.
static func eta(f, sh) -> int:
	var dx: float = SimWrap.sdx(sh.x, f.x)
	var dy: float = (f.y + SimShots.chest) - sh.y
	var d: float = SimDetMath.hypot(dx, dy)
	if d <= 0.0:
		return 0
	var close: float = ((sh.vx - f.vx) * dx + (sh.vy - f.vy) * dy) / d / SimShots.TPS   # units a tick
	if close <= 0.0:
		return 1 << 20
	return int(ceil(d / close))


static func _press(f, i) -> void:
	var d: int = _g(f, SD_DIR)
	i.mx = float((d >> 12) - 2048) / 1024.0
	i.my = float((d & 4095) - 2048) / 1024.0
	i.dash = true
	i.sprint = true
