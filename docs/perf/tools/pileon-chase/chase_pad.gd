extends RefCounted
## The Pile-On chase's two pads (Performance and Platform, 2026-12-10). A function of the match's state and the tick, so a re-run of a tick presses the same.
## Seat 0 flies one way round the planet flat out, climbing and diving, and turns back every FLIP ticks; it strikes whoever is on it now and then (a strike is what
## sends a body and swings the ring). Seat 1 (the other PC's player) follows seat 0 and strikes on its own beat. No draw from the match's random stream.

const FLIP: int = 1500      # ticks flying one way before turning round
const RISE: int = 420       # ticks of one climb and dive


static func intent(S: SimState, seat: int, t: int) -> SimIntent:
	var i := SimIntent.new()
	i.mode = 0
	var a = S.fighters[seat]
	if a.out or a.ai != null:
		return i
	var way: float = 1.0 if int(t / FLIP) % 2 == 0 else -1.0
	var phase: int = (t + seat * 97) % RISE
	var up: float = 1.0 if phase < 100 else (-1.0 if phase >= 210 and phase < 300 else 0.0)
	if seat == 0:
		i.mx = way
		i.my = up
		i.dash = (t % 240) < 150
	else:
		var lead = S.fighters[0]
		var dx: float = SimWrap.sdx(a.x, lead.x)
		i.mx = 1.0 if dx > 300.0 else (-1.0 if dx < -300.0 else way)
		i.my = clampf((lead.y - a.y) / 400.0, -1.0, 1.0)
		i.dash = absf(dx) > 1200.0
	var beat: int = (t + seat * 41) % 180
	if beat == 90 or beat == 100 or beat == 110:
		i.light = true
	elif beat == 150 and seat == 0:
		i.heavy = true
	return i
