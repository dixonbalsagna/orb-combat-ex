class_name SimIntent
extends RefCounted
## Player intent, the per-tick input record a fighter acts on: the twin of intent.js (the prototype's f.in), growing into
## intent v2 (ADR 0008; docs/architecture/intent-v2.md).
##
## I1 (transport): the v2 fields sit next to today's stance, dash and charge, a superset for one slice. Nothing reads the
## new fields yet; I2 consumes them and I3 removes the three old ones. An intent is the resolved, device-independent action
## record: layouts resolve gestures before they build one, and the sim never sees a device.
## Held fields are true on every tick the action is held; edge fields on one tick.
## stance is a float like every JS number: -1, or a pressed stance 0 to 3.

## The intent schema version (the replay header's `intent`). 3 since `waited` (a press is graded at its own tick); 4 since the
## stance mask, `contextHeld` and `sigHeld` (the stances, docs/controls/lunge-control.md): replays recorded before it are refused
## rather than played back differently. 5 when stance, dash and charge leave (I3, its own later slice).
const VERSION: int = 5
## pack(): bit widths, least significant first.
const BITS: int = 54
## pack2(): the second word's width.
const BITS2: int = 31
## The target command (pack2 bits 27 to 29): one edge a tick, as the layout read it (switches.targetActions with rightStick; docs/controls/target-actions.md). 5 is the clicks' "nearest" and 6 and 7 are held for the sim, all
## unwritten until the clicks are built (docs/controls/stick-click-targeting.md): the word is widened once, now, so a later layout never changes its width again.
const TARGET_NONE: int = 0
const TARGET_PREV: int = 1
const TARGET_NEXT: int = 2
const TARGET_PARTNER: int = 3
const TARGET_CALL: int = 4
const TARGET_NEAREST: int = 5
const RING_TAP: int = 6      # D-pad Up tapped: swing the ring toward the partner once (SimRings.CMD_TAP)
const RING_LOCK: int = 7     # ... held to the hold line: the ring's lock toggles (SimRings.CMD_LOCK)
## The record's `special` values 4, 5 and 6 are taunts 1, 2 and 3: pack() writes `taunt` there when no special is pressed and unpack() gives it back as `taunt`, so nothing that reads `special` sees one.
const SPECIAL_TAUNT_1: int = 4

var mx: float = 0.0          # the stick, -1 to 1; canonical values are k / 127 (canon())
var my: float = 0.0
var guard: bool = false      # held: guarding
var guardPress: bool = false # edge: a fresh guard press (the perfect block is judged from it)
var dodge: bool = false      # edge: the dodge; inside an exchange, the cancel
var sprint: bool = false     # held: sprinting (moving away it is Escape)
var power: bool = false      # held: the power layer, and channelling
var powerPress: bool = false # edge: the power control went down
var powerTap: bool = false   # edge: a power tap completed (released before the hold threshold)
var mode: int = -1           # -1 auto, 0 physical, 1 energy: the piece family, sent every tick
var light: bool = false      # edge: an attack request
var heavy: bool = false
var sig: bool = false
var upgrade: int = 0         # edge: 1 heavy, 2 signature, replacing this button's last request
var special: int = 0         # edge: 0 none, 1 to 3 the loadout, 4 to 6 not used here (the record carries `taunt` in those values), 7 the layout's auto pick
var taunt: int = 0           # edge: the D-pad's taunt, 0 none, 1 Left, 2 Right, 3 Down (switches.dpadTaunts). They differ in look and voice only. Packed as special 4 to 6
var context: bool = false    # edge: the context action
var transform: bool = false  # edge: the layout's transform chord completed
## Agency pass (docs/controls/agency-input.md), additive: bits 40 to 42, so every older packed intent is still valid.
var lightHeld: bool = false  # held: a light attack button is down (a hold gesture reads as light until holdStart, then heavy)
var heavyHeld: bool = false  # held: a heavy attack button is down
## Ticks (0 to 15) the oldest edge in this record waited, because the sim was frozen (hit-stop, a pausing set piece) when it was
## pressed: the layout counts its own ticks. A press is graded at S.tick - waited, its own tick, so only the first ticks of a
## freeze count as on the beat. 0 on every ordinary tick. Bits 43 to 46.
var waited: int = 0
## The stances (version 4): one bit per shoulder button, resolved by the layout (SimStance): LB 1 defensive, RB 2 energy, RT 4
## charging, LT 8 manoeuvre, 0 martial. Bits 47 to 50. A stance is exclusive until hybrids exist (LT+RB 10, LB+RB 3, LT+LB 9 are the
## reserved ones), RT dominates, and a pending transform chord changes no stance. Distinct from the legacy `stance` float below.
var stanceMask: int = 0
var contextHeld: bool = false   # held: a Context button is down (A's hold: the martial channel, the zip tackle). Bit 51
var sigHeld: bool = false       # held: a Signature button is down, on any layer (B's held reading). Bit 52
## The second word (switches.rightStick, off): the right stick's strike and the left hand's brace (docs/controls/right-hand-attacks.md section 1,
## sim/input/strike_read.gd). All neutral while the switch is off, and pack() does not carry them: pack2() does, in 27 bits of its own, so a
## replay recorded with the switch off is the same integer it always was. Directions are SCREEN directions (1 up, 2 down, 3 left, 4 right); the
## director turns them into toward and away with the fighter's facing at the throw.
var rsHeld: bool = false     # held: a strike is in the sim's hands (from its start until it is thrown or cancelled)
var rsStart: bool = false    # edge: the strike request began (the settle after the crossing)
var rsRelease: bool = false  # edge: the strike was thrown, at rsLevel
var rsCancel: bool = false   # edge: the left hand's guard or dodge ended the charge; nothing is thrown
var rsDir: int = 0           # the locked direction, 0 to 4
var rsLevel: int = 0         # 0 the quick strike, 1 to 3 the charge ladder (the level reached while held; the level thrown on the release tick)
var rsMask: int = 0          # the stance mask at the crossing tick: the layer (martial, energy, power, the guard or manoeuvre stance)
var rsAim: int = 0           # the stick's sector now, 0 to 31 (the beam's sweep)
var rsLag: int = 0           # 0 to 15: ticks the oldest strike edge waited, because the sim was frozen
var brace: bool = false      # edge: LB and a left flick set a read (the old v2 read, on the left thumb)
var braceDir: int = 0        # which read: 1 up (his heavy), 2 down (his flurry), 3 and 4 the two sides (his grab / his shot, by facing)
var targetCmd: int = 0       # edge, 0 to 7: the target action pressed this tick (TARGET_*; bits 27 to 29); two at once, the first of previous, next, partner, call; 6 and 7 are Up's ring commands (RING_*), sent only when no target command is
var targetManual: bool = false   # held (bit 30): auto-targeting is off for this player. Reserved for the stick clicks: nothing writes it yet, and the sim reads nothing of either
var dodgeHeld: bool = false  # held: the dodge control (LT) is physically down this tick (switches.dodgeHeld, off); the flight strike's take-back needs LT still held at the face press (Game Design, playable-build.md section 1)
var brakeLetGo: bool = false # edge: the player's own finger came off the brake control (LT; the dodge key; Guard on Simple and touch), never because of another button, a pause or a lost pad. The skid's get-up reads it (sim/core/skid.gd, docs/controls/lt-on-a-skid.md). Bit 42
var brakeHeld: bool = false  # held: the finger is on the brake control (LT; the dodge key; Guard on Simple and touch; or its toggle is on), WHATEVER ELSE IS HELD, thrown or not: another button, a transformation and a stagger never clear it (the stance mask loses LT to RT and LB, so the skid's dig reads this). Bit 53
# Today's fields, until I3:
var dash: bool = false
var charge: bool = false
var stance: float = -1.0


## Neutral input, exactly as control() cleared it every tick.
static func clearIntent(i: SimIntent) -> void:
	i.mx = 0.0
	i.my = 0.0
	i.guard = false
	i.guardPress = false
	i.dodge = false
	i.sprint = false
	i.power = false
	i.powerPress = false
	i.powerTap = false
	i.mode = -1
	i.light = false
	i.heavy = false
	i.sig = false
	i.upgrade = 0
	i.special = 0
	i.taunt = 0
	i.context = false
	i.transform = false
	i.lightHeld = false
	i.heavyHeld = false
	i.waited = 0
	i.brakeLetGo = false
	i.brakeHeld = false
	i.stanceMask = 0
	i.contextHeld = false
	i.sigHeld = false
	i.dash = false
	i.charge = false
	i.stance = -1.0
	clear2(i)


## The second word's fields to neutral.
static func clear2(i: SimIntent) -> void:
	i.rsHeld = false
	i.rsStart = false
	i.rsRelease = false
	i.rsCancel = false
	i.rsDir = 0
	i.rsLevel = 0
	i.rsMask = 0
	i.rsAim = 0
	i.rsLag = 0
	i.brace = false
	i.braceDir = 0
	i.dodgeHeld = false
	i.targetCmd = 0
	i.targetManual = false


## Overwrite every field of dst from src, as humanInput overwrote f.in for a human fighter.
static func applyIntent(dst: SimIntent, src: SimIntent) -> void:
	dst.mx = src.mx
	dst.my = src.my
	dst.guard = src.guard
	dst.guardPress = src.guardPress
	dst.dodge = src.dodge
	dst.sprint = src.sprint
	dst.power = src.power
	dst.powerPress = src.powerPress
	dst.powerTap = src.powerTap
	dst.mode = src.mode
	dst.light = src.light
	dst.heavy = src.heavy
	dst.sig = src.sig
	dst.upgrade = src.upgrade
	dst.special = src.special
	dst.taunt = src.taunt
	dst.context = src.context
	dst.transform = src.transform
	dst.lightHeld = src.lightHeld
	dst.heavyHeld = src.heavyHeld
	dst.waited = src.waited
	dst.brakeLetGo = src.brakeLetGo
	dst.brakeHeld = src.brakeHeld
	dst.stanceMask = src.stanceMask
	dst.contextHeld = src.contextHeld
	dst.sigHeld = src.sigHeld
	dst.dash = src.dash
	dst.charge = src.charge
	dst.stance = src.stance
	dst.rsHeld = src.rsHeld
	dst.rsStart = src.rsStart
	dst.rsRelease = src.rsRelease
	dst.rsCancel = src.rsCancel
	dst.rsDir = src.rsDir
	dst.rsLevel = src.rsLevel
	dst.rsMask = src.rsMask
	dst.rsAim = src.rsAim
	dst.rsLag = src.rsLag
	dst.brace = src.brace
	dst.braceDir = src.braceDir
	dst.dodgeHeld = src.dodgeHeld
	dst.targetCmd = src.targetCmd
	dst.targetManual = src.targetManual


## The whole record as one integer (54 bits; the sim keeps it as one integer and only the replay's JSON splits it, so it may pass what a JSON number holds): mx and my as 8 bits each (k + 127 for k / 127), mode + 1 in
## 2 bits, upgrade in 2, special in 3, twelve single bits, then today's stance + 1 in 3 bits, dash and charge, then the
## agency fields lightHeld and heavyHeld in bits 40 and 41, brakeLetGo in bit 42 (Escape's until intent version 5, so no record of this version had it set), waited in 43 to 46, then stanceMask in 47 to 50, contextHeld in 51
## sigHeld in 52 and brakeHeld in 53. Replays
## and, later, rollback carry this integer; equal canonical intents are equal integers.
static func pack(i: SimIntent) -> int:
	var p: int = _q(i.mx) | (_q(i.my) << 8) | ((clampi(i.mode, -1, 1) + 1) << 16) | (clampi(i.upgrade, 0, 2) << 18) | (_specialBits(i) << 20)
	var b: int = 23
	for on in [i.guard, i.guardPress, i.dodge, i.sprint, i.power, i.powerPress, i.powerTap, i.light, i.heavy, i.sig, i.context, i.transform]:
		if on:
			p |= 1 << b
		b += 1
	p |= (clampi(int(i.stance), -1, 3) + 1) << 35
	if i.dash:
		p |= 1 << 38
	if i.charge:
		p |= 1 << 39
	if i.lightHeld:
		p |= 1 << 40
	if i.heavyHeld:
		p |= 1 << 41
	if i.brakeLetGo:
		p |= 1 << 42
	p |= clampi(i.waited, 0, 15) << 43
	p |= (i.stanceMask & 15) << 47
	if i.contextHeld:
		p |= 1 << 51
	if i.sigHeld:
		p |= 1 << 52
	if i.brakeHeld:
		p |= 1 << 53
	return p


## The special field as the record carries it: the special pressed, or, with none, the taunt as 4 to 6.
static func _specialBits(i: SimIntent) -> int:
	var sp: int = clampi(i.special, 0, 7)
	if sp == 0 and i.taunt > 0:
		return SPECIAL_TAUNT_1 + clampi(i.taunt, 1, 3) - 1
	return sp


## The stick as 0 to 254: the nearest k / 127, k from -127 to 127.
static func _q(v: float) -> int:
	return clampi(int(floor(v * 127.0 + 0.5)), -127, 127) + 127


## The record a packed integer stands for, or null if p is not a valid packed intent (a field out of its range, or bits
## above the record).
static func unpack(p: int) -> SimIntent:
	if p < 0 or (p >> BITS) != 0:
		return null
	var qx: int = p & 0xFF
	var qy: int = (p >> 8) & 0xFF
	var md: int = (p >> 16) & 3
	var up: int = (p >> 18) & 3
	var st: int = (p >> 35) & 7
	if qx > 254 or qy > 254 or md > 2 or up > 2 or st > 4:
		return null
	var i := SimIntent.new()
	i.mx = float(qx - 127) / 127.0
	i.my = float(qy - 127) / 127.0
	i.mode = md - 1
	i.upgrade = up
	var sp: int = (p >> 20) & 7
	if sp >= SPECIAL_TAUNT_1 and sp < SPECIAL_TAUNT_1 + 3:
		i.taunt = sp - SPECIAL_TAUNT_1 + 1
	else:
		i.special = sp
	i.guard = ((p >> 23) & 1) == 1
	i.guardPress = ((p >> 24) & 1) == 1
	i.dodge = ((p >> 25) & 1) == 1
	i.sprint = ((p >> 26) & 1) == 1
	i.power = ((p >> 27) & 1) == 1
	i.powerPress = ((p >> 28) & 1) == 1
	i.powerTap = ((p >> 29) & 1) == 1
	i.light = ((p >> 30) & 1) == 1
	i.heavy = ((p >> 31) & 1) == 1
	i.sig = ((p >> 32) & 1) == 1
	i.context = ((p >> 33) & 1) == 1
	i.transform = ((p >> 34) & 1) == 1
	i.stance = float(st - 1)
	i.dash = ((p >> 38) & 1) == 1
	i.charge = ((p >> 39) & 1) == 1
	i.lightHeld = ((p >> 40) & 1) == 1
	i.heavyHeld = ((p >> 41) & 1) == 1
	i.brakeLetGo = ((p >> 42) & 1) == 1
	i.waited = (p >> 43) & 15
	i.stanceMask = (p >> 47) & 15
	i.contextHeld = ((p >> 51) & 1) == 1
	i.sigHeld = ((p >> 52) & 1) == 1
	i.brakeHeld = ((p >> 53) & 1) == 1
	return i


## The second word as one integer (31 bits): rsHeld, rsStart, rsRelease, rsCancel in bits 0 to 3, rsDir in 4 to 6, rsLevel in 7 and 8, rsMask in
## 9 to 12, rsAim in 13 to 17, rsLag in 18 to 21, brace in 22, braceDir in 23 to 25, dodgeHeld in 26, targetCmd in 27 to 29, targetManual in 30. 0 for a record with none of it, which is every record while
## switches.rightStick is off.
static func pack2(i: SimIntent) -> int:
	var p: int = 0
	if i.rsHeld:
		p |= 1
	if i.rsStart:
		p |= 2
	if i.rsRelease:
		p |= 4
	if i.rsCancel:
		p |= 8
	p |= clampi(i.rsDir, 0, 4) << 4
	p |= clampi(i.rsLevel, 0, 3) << 7
	p |= (i.rsMask & 15) << 9
	p |= clampi(i.rsAim, 0, 31) << 13
	p |= clampi(i.rsLag, 0, 15) << 18
	if i.brace:
		p |= 1 << 22
	p |= clampi(i.braceDir, 0, 4) << 23
	if i.dodgeHeld:
		p |= 1 << 26
	p |= clampi(i.targetCmd, 0, 7) << 27
	if i.targetManual:
		p |= 1 << 30
	return p


## Read a second word into i. False (and i untouched) if p is not a valid second word.
static func unpack2(p: int, i: SimIntent) -> bool:
	if p < 0 or (p >> BITS2) != 0:
		return false
	var d: int = (p >> 4) & 7
	var bd: int = (p >> 23) & 7
	if d > 4 or bd > 4:
		return false
	i.rsHeld = (p & 1) != 0
	i.rsStart = (p & 2) != 0
	i.rsRelease = (p & 4) != 0
	i.rsCancel = (p & 8) != 0
	i.rsDir = d
	i.rsLevel = (p >> 7) & 3
	i.rsMask = (p >> 9) & 15
	i.rsAim = (p >> 13) & 31
	i.rsLag = (p >> 18) & 15
	i.brace = ((p >> 22) & 1) != 0
	i.braceDir = bd
	i.dodgeHeld = ((p >> 26) & 1) != 0
	i.targetCmd = (p >> 27) & 7
	i.targetManual = ((p >> 30) & 1) != 0
	return true


## The canonical form of an intent: what a replay or a peer would reproduce (the stick on its 1 / 127 grid). The host or
## the recorder passes this to the sim, so a recorded match and a live one read the same bits. The second word goes through pack2 the same way.
static func canon(i: SimIntent) -> SimIntent:
	var c: SimIntent = unpack(pack(i))
	var p2: int = pack2(i)
	if p2 != 0:
		unpack2(p2, c)
	return c
