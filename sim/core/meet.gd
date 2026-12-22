class_name SimMeet
extends RefCounted
## A sent body meets a building's face: Game Design's rulings-2026-12-19.md section 2 (a hit body is a projectile), as amended on
## 20 December (3c312152b); the interface is docs/architecture/projectile-meet.md. One rule for every sent body: a launched flight
## (World's brunt), a juggled send (SimJuggle) and every other send (Encounter's). Free bodies never come here: the walls stop them.
##
## decide: pure. The angle to the face first (a glance, at any energy), then the body's energy against the building's strength:
## through (energy at or above it), an embed (from embedFrom of it up, and embedLine or more into the face), a bounce (above the
## body's floor into the face), or a stop. meet: the same decision applied to the building (World's take), the body's hurt and
## the building_hit event; it moves no body, and the caller flies it on by what it returns. A building keeps what it takes
## (Building.taken): the strength a later meeting has to beat is the brunt's less it.
##
## Every speed is unboosted: a launched flight's spN, the juggle's arc speeds as they are. The switch is data/fight/meet.json
## "enabled" (off), or a setup's "meet"; S.meetOn for the match. Off, nothing here runs and a match is the same to the bit.
## Float64, the sim's own trig, no draw from S.rng.

const FILE: String = "res://data/fight/meet.json"
const TOUCH: float = 2.0   # units: a body this near the face it met is still on it
const INTO: float = 1.0e-9   # units a tick (or a second): motion into a face below this is rounding

static var _d = null
static var _hash: String = ""
static var _errors: Array = []
static var _on: bool = false
static var blind: int = 0   # tests only (meet_check --negative-control): 1, every building unbreakable (no through, no embed)


static func _ensure() -> void:
	if _d != null:
		return
	_errors = []
	var j = JSON.parse_string(FileAccess.get_file_as_string(FILE)) if FileAccess.file_exists(FILE) else null
	if not (j is Dictionary):
		_err("data/fight/meet.json is missing or not valid JSON")
		j = {}
	_d = j
	var h := SimHash.Hasher.new()
	h.text("meet")
	FighterData._canon(h, j)
	_hash = h.hex()
	if j.get("schema", "") != "fight.meet/1":
		_err("schema: expected fight.meet/1, got " + str(j.get("schema", "")))
	var on = j.get("enabled", false)
	if not (on is bool):
		_err("enabled: must be true or false, got " + str(on))
	_on = on is bool and on


static func _err(msg: String) -> void:
	_errors.append(msg)
	push_error("SimMeet: " + msg)


## The data's switch. A match's setup may set its own ("meet": true or false).
static func enabled() -> bool:
	_ensure()
	return _on


static func dataHash() -> String:
	_ensure()
	return _hash


static func errors() -> Array:
	_ensure()
	return _errors


## For a match about to start (SimCore.newMatch).
static func onFor(setup: Dictionary) -> bool:
	return setup.get("meet", enabled()) == true


static func num(k: String, dflt: float) -> float:
	_ensure()
	var v = _d.get(k, dflt)
	return float(v) if (v is float or v is int) else dflt


## A number by the body's kind (the rebound, the floor): a broken pack body's, or a fighter's.
static func byKind(k: String, f, dflt: float) -> float:
	_ensure()
	var g = _d.get(k, {})
	var v = g.get("pack" if isPack(f) else "fighter", dflt) if g is Dictionary else dflt
	return float(v) if (v is float or v is int) else dflt


static func hurtMul(k: String) -> float:
	_ensure()
	var g = _d.get("hurt", {})
	var v = g.get(k, 0.0) if g is Dictionary else 0.0
	return float(v) if (v is float or v is int) else 0.0


## A pack body (the horde's, not a seat): sent, it's a broken one.
static func isPack(f) -> bool:
	return f.hd != null and f.hd.kind != 0


## The meeting of sent body f with building b at height y (the floors it covers), coming in at vi into the face (> 0) and vp in the
## face's plane (along it and up together), units a second, unboosted; by sent it. Writes nothing. The velocity out is built by the
## caller: through, the whole velocity × throughMul (its way held); otherwise the part in the face's plane × alongMul and the face's
## outward normal × away.
static func decide(S: SimState, f, b, y: float, vi: float, vp: float, by) -> Dictionary:
	vi = maxf(0.0, vi)
	vp = maxf(0.0, vp)
	var sp: float = sqrt(vi * vi + vp * vp)
	var u: float = maxf(SimPower.speedUnit, 1.0)
	var E: float = (sp / u) * (sp / u)
	var s: float = INF if blind == 1 else maxf(WorldBrunt.strength(S, b, y) - b.taken, 1.0e-9)   # the mass to beat there, less what the building has already absorbed (rulings section 2: it keeps what it takes)
	var along: float = num("along", 0.7)
	var reb: float = byKind("rebound", f, 0.4)
	var flo: float = byKind("floor", f, 900.0)
	var tier: float = WorldBrunt.tierOf(by, f) if by != null else 1.0
	var out: Dictionary = {"outcome": "", "throughMul": 0.0, "away": 0.0, "alongMul": along, "E": E, "s": s, "ratio": E / s,
		"k": vi, "speedIn": sp, "speedOut": 0.0, "lost": 0.0, "hold": 0.0, "tier": tier, "cls": WorldBrunt.strengthClass(b)}
	var t: float = SimDetMath.sin(num("glanceDeg", 40.0) * SimMathx.PI / 180.0) / maxf(SimDetMath.cos(num("glanceDeg", 40.0) * SimMathx.PI / 180.0), 1.0e-9)
	if vi < vp * t:   # shallower than glanceDeg to the face: a glance, at any energy
		out.outcome = "glance"
		out.away = vi * reb if vi >= flo else 0.0
	elif E >= s:
		out.outcome = "through"
		out.throughMul = sqrt(1.0 - s / E)
		out.alongMul = 0.0
		out.speedOut = sp * float(out.throughMul)
		out.lost = s
		return out
	elif E >= s * num("embedFrom", 0.5) and vi >= num("embedLine", 1500.0):
		out.outcome = "embed"
		out.alongMul = 0.0
		out.lost = E
		out.hold = WorldBrunt.lodgeSecs(tier)
		return out
	elif vi >= flo:
		out.outcome = "bounce"
		out.away = vi * reb
	else:
		out.outcome = "stop"
		out.away = 0.0
	var vo: float = sqrt(float(out.away) * float(out.away) + vp * along * vp * along)
	out.speedOut = vo
	out.lost = maxf(0.0, E - (vo / u) * (vo / u))
	return out


# ---------------------------------------------------------------------------------- one contact is one meeting
## A body that met a face and has not left it (clear of it, or past its edges, its top or its foot) slides along it: no new loss, hurt,
## event, sound or rumble. Each flight's sweep leaves the held building out and takes the motion into the face away. A new send or
## launch, a through, and leaving the face all let go; another face of the same building or another building is a new meeting.

## The face of a sweep's hit as one number: its axis (0 its ends, 1 its front and back, 2 and 3 a corner: SimBox.axis) and which side.
static func faceOf(hr: Dictionary) -> int:
	return int(hr.get("k", 0)) * 2 + (1 if float(hr.get("sg", 1.0)) > 0.0 else 0)


## After a meeting at hr on building i: the face is held, unless the body went through it.
static func hold(f, i: int, hr: Dictionary, outcome: String) -> void:
	f.meetB = -1 if outcome == "through" else i
	f.meetFace = 0 if outcome == "through" else faceOf(hr)


## The held face's outward normal in the strip: sets SimBox.nx and SimBox.nz.
static func faceNormal(S: SimState, f) -> void:
	SimBox.normal(S.buildings[f.meetB], f.meetFace >> 1, 1.0 if f.meetFace & 1 else -1.0)


## Is f, at (x, y, z), still on the face it holds? Lets go when it isn't. False when it holds none.
static func onFace(S: SimState, f, x: float, y: float, z: float) -> bool:
	if f.meetB < 0:
		return false
	var b = S.buildings[f.meetB]
	var body: Array = WorldLanes.body()
	var gy: float = WorldStructures.baseY(S, b)
	var on: bool = b.alive and y >= gy - 2.0 * float(body[1]) - TOUCH and y <= gy + WorldStructures.curH(b) + TOUCH
	if on:
		var k: int = f.meetFace >> 1
		var sg: float = 1.0 if f.meetFace & 1 else -1.0
		var dx: float = SimWrap.sdx(b.x, x)
		var dz: float = z - b.z
		for a in range(SimBox.axes(b)):
			SimBox.axis(b, a, float(body[0]), float(body[2]))
			var p: float = dx * SimBox.nx + dz * SimBox.nz
			if (absf(p * sg - SimBox.hw) > TOUCH) if a == k else (absf(p) > SimBox.hw + TOUCH):
				on = false
				break
	if not on:
		f.meetB = -1
		f.meetFace = 0
	return on


## The meeting applied: the building takes what it lost (World), the body is hurt by the outcome (Combat's: a broken pack body takes
## none), its run of throughs counts on, and the building_hit event goes out. It moves no body. side: "end", "front" or "back";
## (x, z) where on the face, at height y.
static func meet(S: SimState, f, b, y: float, vi: float, vp: float, by, side: String, x: float, z: float) -> Dictionary:
	var d: Dictionary = decide(S, f, b, y, vi, vp, by)
	if float(d.lost) > 0.0:
		WorldBrunt.take(S, f, b, y, String(d.outcome), float(d.lost))
		b.taken += float(d.lost)   # the building keeps what it took (World's strength and fall rule read it)
	if not isPack(f):
		var amt: float = 0.0
		match String(d.outcome):
			"through":
				amt = hurtMul("throughPerStrength") * float(d.s)
			"embed", "bounce", "glance":
				amt = hurtMul(String(d.outcome)) * float(d.k) * WorldBrunt.FIGHTER_DMG
		if amt > 0.0:
			SimDamage.hurt(S, f, amt, by)
	f.meetRun = f.meetRun + 1 if String(d.outcome) == "through" else 0
	var e := SimFx._ev(S, "building_hit")
	e.actor = float(S.fighters.find(f))
	e.b = float(b.idx)
	e.owner = -1.0 if by == null else float(S.fighters.find(by))   # who sent the body (Controls' rumble), -1 nobody known: a pack body knocked into a face by a send that keeps no sender
	e.text = String(d.outcome)
	e.k = float(d.k)
	e.spd = float(d.speedIn)
	e.spdOut = float(d.speedOut)
	e.amount = float(d.ratio)
	e.tier = float(d.tier)
	e.side = side
	e.n = f.meetRun
	e.cls = int(d.cls)
	e.dur = float(d.hold)
	e.x = x
	e.y = y
	e.z = z
	return d
