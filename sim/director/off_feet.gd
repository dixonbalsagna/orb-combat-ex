class_name DirOffFeet
extends RefCounted
## A pack body with toughness left, knocked off its feet: it flies, lies where it lands, gets up and goes back to its place (Game Design's
## docs/design/the-open-hand.md section 5, "sent, and comes back"; docs/director/body-hits.md). A hard body hit starts it, and a grab's release will.
## It's phase 5 all the while, so it takes no turn and everything that can hit a reeling body can hit it; a blow ends it and starts its own reel.
## The fall is SimFighter.drop's: no launch, so nothing it meets breaks and the landing itself hurts nothing.
## Numbers: data/fight/bodyhit.json offFeet. Float64, the sim's own trig, no draw from S.rng.

const T_OF: int = 115    # on a pack body, past the others' (horde.gd's T_ list): 1 in the air, 2 lying; 0 on its feet
const T_TOLL: int = 116  # ... the toughness its landing takes, in thousandths; 0 none
const T_WHO: int = 117   # ... the seat whose doing it was, plus 1


static func on(M) -> bool:
	return DirHorde._tg(M, T_OF) != 0


static func lying(M) -> bool:
	return DirHorde._tg(M, T_OF) == 2


## Body M flies off at (vx, vy). toll: the toughness it loses where it first lands (a grab's release; a body hit has taken its own already).
static func start(S: SimState, A, M, vx: float, vy: float, toll: float = 0.0) -> bool:
	DirHorde._spoil(S, M)   # (its swing is off; if it's off its feet already, that ends here too)
	var most: int = int(cfg().mostTicks)
	if not SimFighter.drop(S, M, most, vx, vy):
		return false
	M.hd.phase = 5
	M.hd.t = S.tick + most
	DirHorde._ts(M, T_OF, 1)
	DirHorde._ts(M, T_TOLL, int(round(toll * 1000.0)))
	DirHorde._ts(M, T_WHO, S.fighters.find(A) + 1)
	SimFx.cue(S, M, "horde_knock", "heavy", SimHorde.KINDS[M.hd.kind])   # (the fall itself is told by drop_start, drop_land and drop_end)
	return true


## Each live tick, before the reel's end is read: the landing, and getting up when its time is over. True: the landing broke it open.
static func tick(S: SimState, M) -> bool:
	if not on(M):
		return false
	if not lying(M) and M.vy <= 0.0 and M.y <= SimJuggle._surface(S, M.x, M.y, M.z) + 1.0:
		var by: int = DirHorde._tg(M, T_WHO) - 1
		var toll: float = float(DirHorde._tg(M, T_TOLL)) / 1000.0
		M.vx = 0.0
		M.vy = 0.0
		if toll > 0.0:
			M.hd.worth -= toll
			if M.hd.worth <= 0.0:
				for q in range(SimHorde.seats):
					if S.fighters[by].out:
						by = q   # (its player has left: whoever is still in)
				DirHorde._break(S, S.fighters[by], M, 1, 0, -1, PackedFloat64Array(), "landing")   # spent: it pops up where it is, open to both
				return true
		M.hd.t = S.tick + int(cfg().lieTicks)
		DirHorde._ts(M, T_OF, 2)
		if WorldWater.surfaceAt(S, M.x) > WorldTerrain.groundY(S, M.x, M.z) and M.y <= WorldWater.surfaceAt(S, M.x) + 1.0:
			SimFighter.dropEnd(S, M)   # on water it stops at the surface: it doesn't sink while it lies
	if S.tick >= M.hd.t:
		up(S, M)
	return false


## Over: it's on its feet, by itself or struck by something.
static func up(S: SimState, M) -> void:
	if not on(M):
		return
	DirHorde._ts(M, T_OF, 0)
	SimFighter.dropEnd(S, M)   # (nothing, for one whose fall is over)


static func cfg() -> Dictionary:
	return DirBodyHits.data().offFeet
