class_name ChaseStrip
extends RefCounted
## SCRATCH (Performance and Platform, 2026-12-21): the partner strip forced open on a timetable, for docs/perf/partner-strip-scene.md, as Camera corrected it. In the bench's
## scratch tree only (hook-strip.mjs). --strip=<arm>: "shut" (never opens), "still" (today's build under Reduce flashing) and "live" (only the strip's `still` differs).
## Every arm: a network PC's one picture (net_seat 0), the rig's own partner tick replaced, your own strips off, no landscape shot, the ground's fill pinned, Reduce
## flashing left at its default. The strip opens at tick 600 and every 20 s after, for 5 s.

const EVERY: int = 1200
const AT: int = 600
const SEC: float = 5.0

static var arm: String = ""


static func setup(main) -> void:
	if arm == "":
		return
	RenderTileField.steady_fill = true
	main.split_rig.net_seat = 0
	main.split_rig.test_human_slot = 0
	main.split_rig.partner_inset = true
	main.split_rig.landscape = false
	main.split_rig.panel_mode = "off"
	print("chase_strip: arm %s, reduce flashing %s" % [arm, main.host.vfx.flashes.reduced])


## Every frame: the main camera and whether the flash register refused the strip, for the reader to drop what differs between arms.
static func frame(main) -> void:
	var f = main.split_frame
	if f != null:
		ChaseT.s["k_camx"] = int(f.cam_x[0])
		ChaseT.s["k_camy"] = int(f.cam_y[0])
		ChaseT.s["k_camz"] = int(float(f.cam_z[0]) * 10000.0)
	ChaseT.s["k_blocked"] = 1 if main.compositor != null and main.compositor.get("_panel_blocked") == true else 0


## In place of the rest of the rig's partner tick. Forced through its own _pi_open, so size, place and framing are the shipped ones.
static func tick(rig, S, P, p: int) -> void:
	if arm == "shut" or S.tick % EVERY != AT or not rig._pn.is_empty():
		return
	var side: int = 1 if SimWrap.sdx(float(S.fighters[rig.net_seat].x), float(P.x)) >= 0.0 else -1
	rig._pi_open(["timing", "awesome", 3, null, P], "awesome", 0 if rig._top_band_fits() else 1, side, false, p)
	rig._pn["dur"] = SEC
	print("chase_strip: opened at tick %d, partner %d away" % [S.tick, int(absf(SimWrap.sdx(float(S.fighters[rig.net_seat].x), float(P.x))))])
