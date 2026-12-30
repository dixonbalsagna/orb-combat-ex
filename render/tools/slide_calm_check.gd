extends SceneTree
## The fast-view calm (PaneWorld._town_run) and the slide camera's own move (PaneWorld.slide_at): the same move of the view is calmed when the fighter makes it and not when the slide camera does, and of both
## together only the fighter's part counts, as a vector. The view is moved by hand on a match that stands still, a tick a picture, so nothing but the move differs between the rows.
## --counted: the slide camera's move isn't told apart, as before: rows 2 to 6 must fail.
##   godot --headless --path . --script res://render/tools/slide_calm_check.gd [-- --counted]

const TICKS: int = 40
## The slide camera's pan on planet 4 as Camera's film has it (ticks 2507 to 2536; its totals are the film's, the ticks between them filled in evenly): pixels a tick on the fighters' line, the picture 1280 wide; 336 in all, 15 to 21 at its fastest. Then it rests for longer than the calm is held.
const PAN: Array = [2, 4, 7, 10, 13, 15, 17, 15, 16, 17, 18, 19, 20, 21, 17, 15, 15, 16, 14, 13, 12, 10, 9, 7, 5, 4, 2, 1, 1, 1]
const REST: int = 150
var main: Node
var pw: PaneWorld
var bad: int = 0
var counted: bool = false
var rests: Array = []   # the hold's clock after each picture of the last _each, s, at the two depths (PaneWorld._town_rest)


func _initialize() -> void:
	counted = "--counted" in OS.get_cmdline_user_args()
	var vpn := SubViewport.new()
	vpn.size = Vector2i(1280, 720)
	root.add_child(vpn)
	main = load("res://render/main.tscn").instantiate()
	main.manual = true
	vpn.add_child(main)
	_run.call_deferred()


func _say(ok: bool, what: String) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1


## The calm in every picture, one a tick: before each the fighter's side has moved the view by his[k] and the slide camera by own[k].
func _each(his: Array, own: Array) -> Array:
	var host: SimHost = main.host
	var t0: int = host.ticks
	var x: float = host.camera_x(1.0)
	var at: Vector3 = pw.cam_rig.position
	pw._town_t = NAN
	pw._town_x = [0, 0.0, 0.0, 0.0]
	pw.slide_at = Vector3.ZERO
	var out: Array = []
	rests = []
	var a := Vector3.ZERO
	var b := Vector3.ZERO
	for k in range(his.size()):
		a += his[k]
		b += own[k]
		host.ticks = t0 + k
		pw.cam_rig.position = Vector3(at.x, at.y + a.y + b.y, at.z + a.z + b.z)
		pw.slide_at = Vector3.ZERO if counted else b
		out.append(pw._town_run(host, 0.0, SimWrap.wrap(x + a.x + b.x)))
		rests.append(Vector2(pw._town_rest[0], pw._town_rest[1]))
	host.ticks = t0
	pw.cam_rig.position = at
	pw.slide_at = Vector3.ZERO
	return out


## The most of it in TICKS pictures, each side at an even pace.
func _calm(his: Vector3, own: Vector3) -> Vector2:
	var h: Array = []
	var o: Array = []
	h.resize(TICKS)
	o.resize(TICKS)
	h.fill(his)
	o.fill(own)
	return _most(_each(h, o))


## The last picture of the pan in which the hold's clock stood at 0, at each depth (-1: in none).
static func _last_zero(all: Array) -> Vector2i:
	var out := Vector2i(-1, -1)
	for k in range(PAN.size()):
		for z in range(2):
			if all[k][z] == 0.0:
				out[z] = k
	return out


static func _most(all: Array) -> Vector2:
	var out := Vector2.ZERO
	for v in all:
		out = out.max(v)
	return out


func _run() -> void:
	await process_frame
	main.started = true
	main.ui_hud.opts["reduce_flashing"] = true
	main.start_match(12345, {"p1": false, "p2": false}, {"horde": false, "planet": 7, "touch": 3, "intro": "skip"})   # planet-gen: through main.start_match
	while main.host.loading() or not main._build_queue.is_empty():
		main.frame(1.0 / 60.0)
	for k in range(120):
		main.frame(1.0 / 60.0)
	RenderSeeThrough.calm = true
	pw = main.pane
	var ppu: float = 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * (pw.cam_rig.position.z - RenderLook.CALM_FAST_Z.x))   # pixels to a unit behind the line, the picture 720 high
	var v: float = 2.0 * RenderLook.CALM_FAST.y / ppu   # twice what the full calm asks
	print("     reduced flashing %s, %.3f px to a unit behind the line, the view goes %.1f units a tick" % [PaneWorld.flash_calm, ppu, v])
	var pan := Vector3(v, 0.0, 0.0)
	var one: Vector2 = _calm(pan, Vector3.ZERO)
	_say(one.x > 0.9 and one.y > 0.9, "1. a view that goes that fast after a fighter is calmed: %s" % one)
	var two: Vector2 = _calm(Vector3.ZERO, pan)
	_say(two == Vector2.ZERO, "2. ... and not when the slide camera goes as fast: %s" % two)
	var three: Vector2 = _calm(pan, -pan)
	_say(three.is_equal_approx(one), "3. the fighter one way and the slide camera the other, so the picture stands: his part counts, %s" % three)
	var four: Vector2 = _calm(0.4 * pan, 0.6 * pan)
	var his: Vector2 = _calm(0.4 * pan, Vector3.ZERO)
	_say(maxf(absf(four.x - his.x), absf(four.y - his.y)) <= 0.0001, "4. both the same way: as much as his part alone, %s against %s" % [four, his])
	var five: Vector2 = _calm(Vector3.ZERO, Vector3(0.0, 0.3 * v, 0.02 * pw.cam_rig.position.z))
	_say(five == Vector2.ZERO, "5. the slide camera climbs and draws back: %s" % five)
	# 6: the film's pan, and the time the calm would be held after it: it never comes on for the pan, and never more than the fighter's own going by may bring, too slow for a calm or fast enough.
	# That's as strong as it has been without the pan so far, held for CALM_FAST_HOLD_S from his last tick, then going out at CALM_FAST_OUT_S. Not picture by picture: at an even pace the last bit of a sum says on which
	# tick the hold's clock starts for the last time (want >= goal), in today's game too, so two runs may let go some ticks apart
	var on_line: float = 360.0 / (tan(deg_to_rad(pw.cam_rig.fov) * 0.5) * pw.cam_rig.position.z)
	var pan_by: Array = []
	for k in range(PAN.size() + REST):
		pan_by.append(Vector3(float(PAN[k]) / on_line if k < PAN.size() else 0.0, 0.0, 0.0))
	for px in [0.0, 6.0, 18.0]:
		var goes: Array = []
		var none: Array = []
		for k in range(pan_by.size()):
			goes.append(Vector3(px / on_line if k < PAN.size() else 0.0, 0.0, 0.0))
			none.append(Vector3.ZERO)
		var with_pan: Array = _each(goes, pan_by)
		var with_rest: Array = rests
		var bare: Array = _each(goes, none)
		var held: int = PAN.size() + ceili(RenderLook.CALM_FAST_HOLD_S / SimConst.DT) + 1   # the first picture in which it has to go out
		var most := Vector2.ZERO
		var over: float = 0.0   # ... over what he may have
		var apart: float = 0.0  # ... over the same picture without the pan: told, not judged
		var at: int = 0
		for k in range(bare.size()):
			most = most.max(bare[k])
			var out_by: float = float(maxi(k - held, 0)) * SimConst.DT / RenderLook.CALM_FAST_OUT_S
			for z in range(2):
				over = maxf(over, with_pan[k][z] - maxf(most[z] - out_by, 0.0))
				if with_pan[k][z] - bare[k][z] > apart:
					apart = with_pan[k][z] - bare[k][z]
					at = k
		print("     the fighter at %.0f px: furthest over the same picture without the pan at tick %d, by %.4f: %s against %s, the hold's clock %s s against %s s; it started for the last time at tick %s against %s" % [px, at, apart, with_pan[at], bare[at], with_rest[at], rests[at], _last_zero(with_rest), _last_zero(rests)])
		_say(over <= 0.0001 and (px > 0.0 or _most(with_pan) == Vector2.ZERO), "6. the film's pan, the fighter at %.0f px a tick: the calm is %.4f over what his own going by may bring, over %d ticks (%s at most, %s without the pan)" % [px, over, bare.size(), _most(with_pan), _most(bare)])
	print("SLIDE CALM: %s" % ("all passed" if bad == 0 else "%d check(s) failed" % bad))
	quit(0 if bad == 0 else 1)
