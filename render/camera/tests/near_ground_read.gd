extends RefCounted
## near-ground's rule (docs/camera/near-ground-view.md), counted on a drawn frame: is the picture a view from ground level? The land is read through
## CamPlaces.land_top, before anything is pressed; what the picture draws is that land held under the sight line (RenderLook.FORE_DROP), as tile_fore does.
## Read only. A check, a fight count and a replay all ask here, so they can't disagree about what the rule is.

const DEPTHS: int = 20      # places from the fighters to the lens ...
const ACROSS: int = 9       # ... and across the picture at each
const NEAR_SHARE: float = 0.05    # land in the nearer half of the way covers at most this of the height, from the bottom
const PRESSED: float = 0.25       # body heights held down that count as pressed


## Pane i of frame fr: {clear: the lens over the highest land in view between it and the fighters' line, body heights (under what CamParams.NG_CLEAR asks: low),
## low, look: degrees the fighters' ground is looked down at, near: the share of the height that land in the nearer half of the way covers, pressed: the share of
## the places read where land is held down, slab: ... in the nearer half, lens: over the fighters' ground, body heights}
static func read(S: SimState, fr: SplitFrame, i: int) -> Dictionary:
	var f: PackedFloat64Array = CamPlaces.frame_of(S)
	var bh: float = CamParams.BODY_H
	var z: float = maxf(fr.cam_z[i], 0.001)
	var dist: float = fr.vh / (2.0 * z * CamParams.TAN_HALF_FOV)
	var p: float = deg_to_rad(fr.pitch_of(i))
	var lens: float = fr.cam_y[i] + (CamParams.PLANE_Y - 0.5) * fr.vh / z + dist * sin(p)
	var back: float = dist * cos(p)      # from the line to the lens
	var two: bool = fr.shows(0) and fr.shows(1)
	var mid: float = 0.0                 # the middle of what this pane shows, in widths from the screen's
	var half_w: float = 0.5
	if two:
		mid = (-0.25 if i == 0 else 0.25) * signf(fr.n.x) if absf(fr.n.x) > 0.5 else 0.0
		half_w = 0.25 if absf(fr.n.x) > 0.5 else 0.5
	var own: float = CamPlaces.land_top(S, f, SimWrap.wrap(fr.cam_x[i] + mid * fr.vw / z), 0.0)
	var worst: float = 1.0e9
	var short: float = 1.0e9
	var pressed: int = 0
	var slab: int = 0
	var near: float = 0.0
	for a in range(ACROSS):
		var u: float = mid + half_w * (2.0 * (float(a) + 0.5) / float(ACROSS) - 1.0)
		var line: float = CamPlaces.land_top(S, f, SimWrap.wrap(fr.cam_x[i] + u * fr.vw / z), 0.0)   # where these sight lines end
		var top_y: float = 1.0
		for d in range(1, DEPTHS + 1):
			var t: float = float(d) / float(DEPTHS)
			var x: float = SimWrap.wrap(fr.cam_x[i] + u * fr.vw / z * (1.0 - t))
			var g: float = CamPlaces.land_top(S, f, x, t * back) - t * t * back * back * PI / SimConst.W
			var over: float = lens - g
			worst = minf(worst, over / bh)
			short = minf(short, over / bh - lerpf(CamParams.NG_CLEAR.x, CamParams.NG_CLEAR.y, clampf((g - own) / bh, 0.0, 1.0)))
			var cap: float = lerpf(line, lens, t) - CamParams.NG_FORE_DROP * t * back
			if g > cap + PRESSED * bh:
				pressed += 1
				if t >= 0.5:
					slab += 1
			if t >= 0.5 and t < 0.99:
				# the height on the screen of what is drawn there: the angle under level, less the tilt
				var ang: float = atan2(lens - minf(g, cap), back * (1.0 - t)) - p
				if ang < PI * 0.49:
					top_y = minf(top_y, 0.5 + tan(ang) / (2.0 * CamParams.TAN_HALF_FOV))
		near += clampf(1.0 - top_y, 0.0, 1.0) / float(ACROSS)
	return {"clear": worst, "low": short < -0.02, "look": rad_to_deg(atan2(lens - own, back)), "near": near, "lens": (lens - own) / bh,
		"pressed": float(pressed) / float(ACROSS * DEPTHS), "slab": float(slab) / float(ACROSS * (DEPTHS / 2 + 1))}


## Counts over many frames.
static func tally() -> Dictionary:
	return {"n": 0, "low": 0, "near": 0, "look": 0, "pressed": 0.0, "slab": 0.0, "least": 1.0e9}


static func add(t: Dictionary, r: Dictionary) -> void:
	t.n += 1
	t.low += 1 if r.low else 0
	t.near += 1 if r.near > NEAR_SHARE else 0
	t.look += 1 if r.look < CamParams.NG_LOOK else 0
	t.pressed += r.pressed
	t.slab += r.slab
	t.least = minf(t.least, r.clear)


static func line(t: Dictionary) -> String:
	var n: float = maxf(float(t.n), 1.0)
	return "%d pictures: lens too near the land %.1f%%, near land over %d%% of the height %.1f%%, ground seen under %d degrees %.1f%%; land still pressed %.1f%% of the places (%.1f%% in the nearer half); least clearance %.2f bh" % [
		t.n, 100.0 * t.low / n, int(100.0 * NEAR_SHARE), 100.0 * t.near / n, int(CamParams.NG_LOOK), 100.0 * t.look / n, 100.0 * t.pressed / n, 100.0 * t.slab / n, t.least]
