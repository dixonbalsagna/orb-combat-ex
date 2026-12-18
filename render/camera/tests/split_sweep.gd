extends SceneTree
## Split sweep: the scripted test of the dynamic split screen (docs/camera/split-screen.md section 15). It poses the
## two fighters by hand, like render/tools/seam_sweep.gd, steps the rig at 60 Hz, reads the frame at 144 Hz (the rate
## that would show a pop) and checks what the design promises:
##   - separations from 0 to 0.998 of the antipode, out and back, through the seam: one split, one merge, no chatter;
##   - the swap at the antipode in both directions, and a jitter around it that must not flip;
##   - the pass-through flip at large height difference, and its dead band;
##   - jitter around the split and merge lines;
##   - a dissolve merge, a slam (a scripted rush that ends in contact), and its feint;
##   - launches at the measured p10, p50, p90 and maximum speeds, landing near (merge) and far (split);
##   - a respected transformation, a tier-up push, the fold, solo-against-AI with the split off, a hard cut;
##   - real AI matches (seeds below), where the comfort limits and the mode-change gaps are checked on live data;
##   - determinism: every scenario twice gives the same digest, and the sim's gameplay hash is unchanged by the rig.
## Per frame: every sample point belongs to a rendered pane; the divider, anchors and cameras move within the
## limits of CamParams; a fighter sits inside its pane and, at rest, inside UI's clear zone.
##
## Usage (from the repo root):
##   godot --headless --path . --script res://render/camera/tests/split_sweep.gd [-- --seeds=3,10,17 --ticks=3600 --size=1280x720]
## Exit 0 on success, 1 on failure.
##   godot --path . --script res://render/camera/tests/split_sweep.gd -- --render [--shots=DIR] [--size=1280x720]
## (a window, not --headless) also draws the composite of stand-in panes (SplitTestPane) for the transition scenarios,
## reads the pixels back at 144 Hz and checks the picture: no frame-to-frame spike beyond an authored cut (a pop or a
## flicker at the divider would show as one), and saves frames around each transition to DIR.

const DISPLAY_HZ: float = 144.0
const GRID_X: int = 32
const GRID_Y: int = 18
const ESCAPE_OFF: int = 6   # ticks outside the picture an escaping fighter (2,500 to 5,000 u/s) may have in 3 s
const TOL: float = 1.03   # slack on the comfort limits (interpolation at 144 Hz between ticks)
const REPLAYED: Array = ["out and back dy=0", "antipode right", "antipode left", "pass-through", "slam", "slam feint", "launch far 10816", "launch up and down 10816", "transformation", "panel signature", "panel modes"]
const SPIKE: float = 4.0   # a frame-to-frame picture change this many times its neighbours' is a pop

var vw: float = 1280.0
var vh: float = 720.0
var seeds: Array = [3, 10, 17]
var match_ticks: int = 3600
const FULL_TICKS: int = 36000   # ten minutes
const BOUNCE_SEEDS: int = 8     # the bounce row of a full-length match: from its own seed until one bounces, at most this many seeds (_bounce_seek)
var fails: Array = []
var checks: int = 0
var frames_checked: int = 0
var stats: Dictionary = {}
var digest_acc: int = 0

# per-run tracking, reset by _begin()
var _S: SimState
var _rig: SplitRig
var _tick: int = 0
var _prev_disp: SplitFrame = null
var _prev_g: Array = [Vector2.ZERO, Vector2.ZERO]
var _prev_modes: Array = []
var _label: String = ""
var _sigma_changes: int = 0
var _last_sigma: int = 1
var _swings: int = 0
var _last_swing_on: bool = false
var _mode_seq: Array = []
var _slam_frames: int = 0
var _max: Dictionary = {}
var _disp_t: float = 0.0
var _allow_cut_frames: int = 0
var _last_trans_t: float = -9.0
var _offscreen_t: Array = [0.0, 0.0]
var _maxv: Dictionary = {}
var render_mode: bool = false
var dump_label: String = ""
var dump_from: int = 0
var dump_to: int = 0
var shots_dir: String = ""
var only: String = ""
var merge_look_on: bool = false   # --merge-lookahead runs every row with the merge lookahead on (off is the shipped default)
var launch_hold_on: bool = false   # --launch-hold runs every row with the launch rule on (off is the shipped default)
var budget_on: bool = true   # --budget=off runs every row with the travel budget switched off (the shipped default)
var _clear_prev: SplitFrame = null   # the last tick's frame, for the foreground's clear[i] rules
var _clear_grow_tick: Array = [-1000, -1000]
var _clear_miss: Array = [0, 0]
var _clear_gap: Array = [0.0, 0.0]
var _clear_cp: Array = [Vector2.ZERO, Vector2.ZERO]
var _clear_cp_ok: Array = [false, false]
var _trav_prev: SplitFrame = null   # the last tick's frame, for the travel budget's check
var _trav_cuts: int = 0
var _launch_off_max: int = 0   # the longest run of ticks the launched fighter was off his pane's screen in a flight
var _jolt_trace_seed: int = -1
var _jolt_t0: float = 0.0
var _jolt_t1: float = 0.0
var _jolts: Array = []
var _scan_rush_t: float = -9.0
var _scan_zip_until: float = -9.0   # a zip's window (the cue to 0.4 s after its end), for the jolt classes
var _rushes: Array = []
var _scan_prev: SplitFrame = null
var _scan_rel: Array = [Vector2.ZERO, Vector2.ZERO]
var _scan_abs: Array = [Vector2.ZERO, Vector2.ZERO]
var _scan_ok: Array = [false, false]   # the pane was measured last tick too (the first tick after a gap has no velocity to compare)
var _scan_sig: Dictionary = {}
var _scan_fx: Array = [Vector2.ZERO, Vector2.ZERO]
var _contact: Dictionary = {}
var _beamcues: Dictionary = {}
var _bn: Array = []             # bounces being watched: how far the fighter moves in the world and on the screen after one
var _bn_done: Array = []
var _big_ts: Array = []          # times of big events in a match (a beam's fire or outcome, a transformation, a clash, a building's first hit)
var _dip_ts: Array = []          # the times of the brightness dips in a match (safety cuts, a rush's cut back, the intro's end)
var _dips_seen: int = 0
var _intro_ref: Array = []
var _jr: Array = [null, null]            # a launched fighter's journey in progress, by victim slot
var _jr_done: Array = []                 # the journeys that ended, for the match's summary
var _jr_lay: UiLayout = null             # UI's layout, to ask whether it would draw an edge pointer
var _punch_seen_t: float = -9.0
var view: SplitView
var stand_in: SplitTestMain
var _queue: Array = []
var _record: bool = false
var render_spikes: Dictionary = {}
var trace_seed: int = -1
var trace_t0: float = 0.0
var trace_t1: float = 0.0


func _initialize() -> void:
	WorldPin.arena()   # GW1b: the staged rows play the hand-made arena they were built on (data/biomes/world.json mode is planet now); the real matches play the planet (_real_match)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seeds="):
			seeds = Array(a.substr(8).split(",")).map(func(s): return int(s))
		elif a == "--render":
			render_mode = true
		elif a.begins_with("--split-line="):
			SplitRig.split_line_default = a.substr(13)   # every rig the sweep makes plays the player's split line
		elif a.begins_with("--dump="):
			var dp: PackedStringArray = a.substr(7).split(":")
			dump_label = dp[0]
			dump_from = int(dp[1])
			dump_to = int(dp[2])
		elif a.begins_with("--jolts="):
			var jp: PackedStringArray = a.substr(8).split(":")
			_jolt_trace_seed = int(jp[0])
			_jolt_t0 = float(jp[1])
			_jolt_t1 = float(jp[2])
		elif a == "--budget=off":
			budget_on = false
		elif a == "--launch-hold":
			launch_hold_on = true
		elif a == "--merge-lookahead":
			merge_look_on = true
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--shots="):
			shots_dir = a.substr(8)
		elif a.begins_with("--trace="):
			var tp: PackedStringArray = a.substr(8).split(":")
			trace_seed = int(tp[0])
			trace_t0 = float(tp[1])
			trace_t1 = float(tp[2])
		elif a.begins_with("--ticks="):
			match_ticks = int(a.substr(8))
		elif a.begins_with("--size="):
			var wh: PackedStringArray = a.substr(7).split("x")
			vw = float(wh[0])
			vh = float(wh[1])
	_run.call_deferred()


func _run() -> void:
	print("Split sweep  %dx%d%s" % [int(vw), int(vh), "  (with the composite)" if render_mode else ""])
	if render_mode:
		DisplayServer.window_set_size(Vector2i(int(vw), int(vh)))
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		root.size = Vector2i(int(vw), int(vh))
		stand_in = SplitTestMain.new()
		view = SplitView.new()
		root.add_child(view)
		view.size = Vector2(vw, vh)
		view.attach(stand_in)
		await process_frame
	var W: float = SimConst.W
	var H: float = SimConst.HALF
	var bh: float = CamParams.BODY_H
	var m: float = CamParams.HYST_M * W
	# 1. Out and back: separation from 0 to 0.998 of the antipode across the seam, level and with a height difference.
	await _scenario("out and back dy=0", func(): return _out_and_back(0.0), {"splits": 1, "merges": 1})
	for dy in [2000.0, -2000.0]:
		# a height difference this large keeps the fighters small however close they are: split throughout
		await _scenario("out and back dy=%d" % int(dy), func(): return _out_and_back(dy), {"merges": 0, "swings": 0})
	# 2. The antipode, both ways: B passes it going right, then going left (a swap each time), and a jitter that must not flip.
	await _scenario("antipode right", func(): return _antipode(1.0, 0.0), {"swings": 1, "sigma_changes": 1})
	await _scenario("antipode right reduced motion", func(): return _antipode(1.0, 0.0, true), {"swings": 1, "sigma_changes": 1})
	await _scenario("antipode left", func(): return _antipode(-1.0, 0.0), {"swings": 1, "sigma_changes": 1})
	await _scenario("antipode there and back", func(): return _antipode_round_trip(), {"swings": 2, "sigma_changes": 2})
	await _scenario("antipode jitter 0.5 m", func(): return _antipode_jitter(0.5 * m), {"swings": 0, "sigma_changes": 0})
	await _scenario("antipode jitter 3 m", func(): return _antipode_jitter(3.0 * m), {"max_flips_per_second": 1})
	# 3. Pass-through at large height difference.
	await _scenario("pass-through", func(): return _pass_through(4000.0, 0.0), {"swings": 1, "sigma_changes": 1})
	await _scenario("pass-through dead band", func(): return _pass_through(4000.0, 0.5 * CamParams.HYST_M0), {"swings": 0, "sigma_changes": 0})
	# 4. Jitter around the split and merge lines.
	await _scenario("split line jitter", func(): return _line_jitter(0.90, 1.10, CamParams.R_SPLIT), {"max_changes_per_second": 1.3})
	# 5. Merges and the slam.
	await _scenario("slam", func(): return _slam(false), {"slams": 1})
	await _scenario("slam off", func(): return _slam(false, true), {"slams": 0})
	await _scenario("slam feint", func(): return _slam(true), {"slams": 0})
	# 6. Launches.
	for sp in [1677.0, 10816.0, 26718.0, 45606.0]:
		await _scenario("launch far %d" % int(sp), func(): return _launch(sp, 20000.0), {"end_mode": "split"})
	for sp2 in [26718.0, 45606.0]:
		await _scenario("launch split %d" % int(sp2), func(): return _launch(sp2, 20000.0, false, 9000.0), {})
	await _scenario("launch up and down 10816", func(): return _launch(10816.0, 0.0, true), {"end_mode": "merged"})
	# 7. Cinematics and options.
	await _scenario("transformation", func(): return _transformation(), {})
	await _scenario("tier-up push", func(): return _tier_push(), {})
	await _scenario("fold", func(): return _fold(), {})
	await _scenario("angle shot", func(): return _angle_shot(), {})
	await _scenario("power-up angle", func(): return _power_up_angle(), {})
	await _scenario("takeover divider eased", func(): return _takeover_eased(), {})
	await _scenario("slam door whip", func(): return _slam_whip(), {})
	await _scenario("sell push", func(): return _sell_row(), {})
	await _scenario("rally follow", func(): return _rally_row(false), {})
	await _scenario("rally turn", func(): return _rally_row(true), {})
	await _scenario("rally grab holds the size", func(): return _rally_grab(), {})
	await _scenario("landscape shot", func(): return _landscape(false), {})
	await _scenario("landscape shot let go by a hit", func(): return _landscape(true), {})
	await _scenario("arena turn, one view", func(): return _arena_turn(600.0), {})
	await _scenario("arena turn, split", func(): return _arena_turn(9000.0), {})
	await _scenario("solo follow", func(): return _solo_follow(), {})
	await _scenario("hard cut", func(): return _hard_cut(), {})
	await _scenario("shake per pane", func(): return _shake_panes(), {})
	for row in [[750.0, "foreground"], [-600.0, "front street"], [-1650.0, "mid row"], [-2850.0, "back row"]]:
		await _scenario("depth %s one view" % row[1], func(): return _depth(float(row[0]), 600.0), {})
		await _scenario("depth %s split" % row[1], func(): return _depth(float(row[0]), 9000.0), {})
	for pitch in [11.0, 49.0]:
		for row in [[-600.0, "front street"], [-2025.0, "block row 2"]]:
			await _scenario("depth %s at pitch %d one view" % [row[1], int(pitch)], func(): return _depth(float(row[0]), 600.0, float(pitch)), {})
			await _scenario("depth %s at pitch %d split" % [row[1], int(pitch)], func(): return _depth(float(row[0]), 9000.0, float(pitch)), {})
	# The dolly (docs/camera/city-in-depth.md section 6): a pair in the middle or back street is drawn at plane size.
	await _scenario("dolly off is inert", func(): return _dolly_drift(90.0, -1012.0, false), {})
	await _scenario("dolly drift 1.2 bh a second to the middle street", func(): return _dolly_drift(90.0, -1012.0, true), {})
	await _scenario("dolly drift 1.2 bh a second to the back street", func(): return _dolly_drift(90.0, -2025.0, true), {})
	await _scenario("dolly sidestep 4 bh a second", func(): return _dolly_sidestep(), {})
	await _scenario("dolly pair at a crossing", func(): return _dolly_crossing(), {})
	await _scenario("dolly launch across a street", func(): return _dolly_launch(), {})
	for on in [false, true]:
		await _scenario("dolly near facade %s" % ("cap" if on else "free"), func(): return _dolly_near(bool(on)), {})
	await _scenario("launch spike that dies", func(): return _launch_profile(7000.0, 5.0 / 60.0, 1200.0, 1.0, false, false), {})
	await _scenario("launch fast then slow", func(): return _launch_profile(9000.0, 0.4, 1000.0, 1.0, true, false), {})
	await _scenario("launch fast then slow with the merge zoom limit", func(): return _launch_profile(9000.0, 0.4, 1000.0, 1.0, true, true), {})
	await _scenario("launch short with the merge zoom limit", func(): return _launch_profile(3000.0, 0.3, 500.0, 0.5, false, true), {})
	for kind in ["walk", "tag", "launched", "split"]:
		await _scenario("many bodies %s" % kind, func(): return _many_row(String(kind)), {})
	await _scenario("beam struggle framing off", func(): return _struggle_row(false), {})
	await _scenario("beam struggle framing on", func(): return _struggle_row(true), {})
	await _scenario("beam struggle build and release", func(): return _struggle_build(), {})
	for lh in [[6600.0, 13200.0, true], [6600.0, 13200.0, false], [9000.0, 18000.0, true], [3000.0, 6000.0, true]]:
		await _scenario("launch hold %s %d u/s" % ["on" if bool(lh[2]) else "off", int(lh[0])], func(): return _launch_hold_run(float(lh[0]), float(lh[1]), bool(lh[2])), {})
	for ln in [2, 3, 5]:
		await _scenario("stage chain of %d" % int(ln), func(): return _stage_chain(int(ln)), {})
	for lv in ["one view", "split", "reduced", "over a shot"]:
		await _scenario("last stand %s" % lv, func(): return _last_stand(lv), {})
	for iv in ["full", "humans", "reduced", "skip"]:
		await _scenario("intro %s" % iv, func(): return _intro_run(iv), {})
	await _scenario("panel signature", func(): return _panel_basic(), {})
	await _scenario("panel ration and priority", func(): return _panel_ration(), {})
	for rv in [["long rush", 6000.0, 20, false], ["short rush", 700.0, 14, false], ["long rush reduced", 6000.0, 20, true], ["very fast rush", 18000.0, 15, false]]:
		await _scenario("rush %s" % rv[0], func(): return _rush_run(float(rv[1]), int(rv[2]), bool(rv[3])), {})
	await _scenario("incoming closing", func(): return _incoming_closing(), {})
	await _scenario("rush charge", func(): return _rush_run(6000.0, 20, false, true), {})
	for bv in [["drift", false, true], ["drift across the seam", true, true], ["drift across the seam, the fighters' midpoint", true, false]]:
		await _scenario("brawl %s" % bv[0], func(): return _brawl_drift(bool(bv[1]), bool(bv[2])), {})
	await _scenario("double hit", func(): return _double_hit_run(), {})
	for tc in [["refused by the register", false], ["reduced flashing", true]]:
		await _scenario("transformation calm, %s" % tc[0], func(): return _shot_transform_calm(bool(tc[1])), {})
	for gv in [["fast", 100.0, false, false], ["fast, reduced flashing", 100.0, false, true], ["fast, reduced motion", 100.0, true, false], ["slow", 20.0, false, false]]:
		await _scenario("scroll governor %s" % gv[0], func(): return _scroll_gov_run(float(gv[1]), bool(gv[2]), bool(gv[3])), {})
	for spd in [2500.0, 3500.0, 4500.0, 5000.0]:
		for red in [false, true]:
			await _scenario("escape %d %s" % [int(spd), "reduced" if red else "normal"], func(): return _escape(spd, red), {})
	for zv in [["home", false, 0.0, "home", "", "done", false], ["far side", false, 0.0, "far", "over", "done", false], ["point over", false, 0.0, "point", "over", "done", false],
			["point under", false, 0.0, "point", "under", "done", false], ["home at 49 degrees", false, 49.0, "home", "", "done", false],
			["far side at 49 degrees", false, 49.0, "far", "over", "done", false], ["home across the seam", false, 0.0, "home", "", "done", true],
			["far side across the seam", false, 0.0, "far", "over", "done", true], ["home, split closing", true, 0.0, "home", "", "done", false],
			["far side, split closing at 49 degrees", true, 49.0, "far", "over", "done", false], ["caught", false, 0.0, "home", "", "caught", false],
			["shot down", false, 0.0, "home", "", "shot", false], ["outrun", false, 0.0, "home", "", "outrun", false]]:
		await _scenario("zip %s" % zv[0], func(): return _zip_run(bool(zv[1]), float(zv[2]), String(zv[3]), String(zv[4]), String(zv[5]), bool(zv[6])), {})
	for lv in [["zip one view", false, 0.0, true, false], ["zip one view at 49 degrees unheld", false, 49.0, false, false], ["zip one view unheld", false, 0.0, false, false], ["one way one view", false, 0.0, true, true], ["one way split", true, 0.0, true, true], ["one way one view at 49 degrees", false, 49.0, true, true]]:
		await _scenario("lunge %s" % lv[0], func(): return _lunge_run(bool(lv[1]), float(lv[2]), bool(lv[3]), bool(lv[4])), {})
	await _scenario("panel clash beams", func(): return _panel_clash_beams(), {})
	await _scenario("panel beam plays", func(): return _panel_beam_plays(), {})
	await _scenario("panel event and beam are one", func(): return _panel_dedupe(), {})
	await _scenario("panel riposte", func(): return _panel_riposte(), {})
	for fl in [[0.156, 0], [0.19, 0], [0.209, 1], [0.269, 1]]:
		await _scenario("panel floor %.3f" % float(fl[0]), func(): return _panel_floor(float(fl[0]), int(fl[1])), {})
	await _scenario("panel modes", func(): return _panel_modes(), {})
	await _scenario("panel reduced flashing", func(): return _panel_reduced_flashing(), {})
	await _scenario("anchor report slew", func(): return _anchor_report(), {})
	for pose in [[400.0, 0.0], [400.0, 700.0], [1500.0, 1200.0], [400.0, 2000.0], [6000.0, 0.0], [1500.0, 3500.0]]:
		await _scenario("panel band dx %d dy %d" % [int(pose[0]), int(pose[1])], func(): return _panel_band_pose(float(pose[0]), float(pose[1])), {})
	for wk in [["right", 1, false], ["left", -1, false], ["none", 0, false], ["reduced motion", 1, true]]:
		await _scenario("shot winner in the wreckage, %s" % wk[0], func(): return _shot_wreck(int(wk[1]), bool(wk[2])), {})
	await _scenario("shot transformation full", func(): return _shot_transform_full(), {})
	for pref in [0.0, 3.0, 10.0]:
		await _scenario("shot transformation low angle, zoom setting %d" % int(pref), func(): return _shot_transform_limit(pref), {})
	await _scenario("shot transformation short", func(): return _shot_transform_short(), {})
	await _scenario("shot live transformation step", func(): return _shot_live_step(), {})
	await _scenario("shot world pause pull-out", func(): return _shot_world_pause(), {})
	await _scenario("shot finisher", func(): return _shot_finisher(), {})
	await _scenario("shot crippling cut-in and cooldown", func(): return _shot_cripple(), {})
	await _scenario("shot building smash cut-in", func(): return _shot_smash(), {})
	await _scenario("shot beam struggle push", func(): return _shot_clash(), {})
	await _scenario("hybrid hold and cut (launch_follow hold)", func(): return _hybrid(1, 20000.0), {})
	await _scenario("hybrid keeps the computer in a pane", func(): return _hybrid(1, 8000.0, "auto"), {})
	await _scenario("hybrid launched human chases", func(): return _hybrid_chased(), {})
	await _scenario("hybrid two humans split", func(): return _hybrid(2, 20000.0), {})
	_static_equals_reference()
	await _projection_matches_the_rig()
	# 8. Real AI matches (and a few with a human fighter idle, or a raised camera), then the determinism of the sim.
	for seed in seeds:
		_real_match(int(seed))
	for k in range(mini(3, seeds.size())):
		_real_match(int(seeds[k]), 1 - (k % 2), 0.0)
	if not seeds.is_empty():
		_real_match(int(seeds[0]), -1, 49.0)
		# Matches now run 7 to 10 minutes: one full-length match flat and one raised, and one with a human slot, to the KO
		# or ten minutes (QA found three defects only after 230 s).
		_real_match(int(seeds[seeds.size() - 1]), -1, 0.0, FULL_TICKS)
		# The three full rows on seeds[0] are pinned to the dash off too (GW1a: with the 9 November data the same budget cooldown loses a
		# fighter for 1.2 s in each; with the budget off, as the game ships it, he isn't lost). docs/camera/pending/gw1a-pins-2/README.md
		_real_match(int(seeds[0]), -1, 49.0, FULL_TICKS, -1, {"dash": false})
		_real_match(int(seeds[mini(1, seeds.size() - 1)]), 1, 0.0, FULL_TICKS)
		_real_match(int(seeds[0]), -1, 0.0, FULL_TICKS, 0, {"dash": false})
		_real_match(int(seeds[0]), -1, 0.0, FULL_TICKS, 2, {"dash": false})
		# Pinned to the dash off (the model stays on): this row runs with the travel budget on, the sweep's own switch (the game ships it
		# off). With the dash, a fighter in free flight at 9,500 units a second outruns the budget's travel cap: three travel cuts in a quarter
		# of a second as the split opens, then the budget's one-second cooldown leaves him out of his pane for 1.2 s. Off the game's path; the
		# budget's handling of a flier that fast is parked for after GW1a.
		_real_match(int(seeds[mini(1, seeds.size() - 1)]), -1, 49.0, FULL_TICKS, 2, {"dash": false})
	_intro_real()
	_intro_composed_all()
	_intro_resize_all()
	_opening_default()
	_crossing_start(0)
	_crossing_start(72)
	_sim_unchanged()
	print("frames checked  %d, checks %d" % [frames_checked, checks])
	for k in stats:
		print("%-34s %s" % [k, str(stats[k])])
	if fails.is_empty():
		print("\nsplit sweep passed")
	else:
		for f in fails.slice(0, 30):
			print("FAIL  " + f)
		print("\nsplit sweep FAILED (%d)" % fails.size())
	quit(0 if fails.is_empty() else 1)


# ------------------------------------------------------------------------------------------------ scenario runner

## Run a scenario twice (determinism) and check its expectations. The scenario returns a Dictionary of counts.
func _scenario(label: String, body: Callable, expect: Dictionary) -> void:
	if only != "" and not label.contains(only):
		return
	_record = render_mode and label in REPLAYED
	var r1: Dictionary = _run_once(label, body)
	_record = false
	if render_mode and not _queue.is_empty():
		await _replay(label)
	var r2: Dictionary = _run_once(label, body)
	_check(r1["digest"] == r2["digest"], "%s: two runs differ (digest %s vs %s)" % [label, r1["digest"], r2["digest"]])
	for k in expect:
		var want = expect[k]
		match k:
			"splits", "merges", "swings", "sigma_changes", "slams":
				_check(int(r1[k]) == int(want), "%s: %s = %d, want %d" % [label, k, int(r1[k]), int(want)])
			"end_mode":
				_check(r1["end_mode"] == want, "%s: ended in %s, want %s" % [label, r1["end_mode"], want])
			"max_flips_per_second":
				_check(float(r1["max_flips_per_second"]) <= float(want), "%s: %.2f flips a second, limit %.2f" % [label, r1["max_flips_per_second"], want])
			"max_changes_per_second":
				_check(float(r1["max_changes_per_second"]) <= float(want), "%s: %.2f mode changes a second, limit %.2f" % [label, r1["max_changes_per_second"], want])
	stats[label] = "splits %d merges %d swings %d slams %d, %s" % [r1["splits"], r1["merges"], r1["swings"], r1["slams"], r1["modes"]]


func _run_once(label: String, body: Callable) -> Dictionary:
	_begin(label)
	var out: Dictionary = body.call()
	return _finish(out)


func _begin(label: String) -> void:
	_label = label
	if _S != null:
		SimCore.dispose(_S)
	_S = SimCore.createSim()
	SimCore.newMatch(_S, 1, {"p1": true, "p2": true}, {"horde": false})   # a duel: a setup that names no "horde" plays a Pile-On in Orb's state
	for f in _S.fighters:
		f.vx = 0.0
		f.vy = 0.0
		f.rot = 0.0
		f.state = "free"
		f.hidden = false
	_rig = SplitRig.new()
	_rig.flash_bundle = false   # the rows set the pieces they test; the shipped default (the bundle under reduced flashing) has its own row
	_rig.travel_budget = budget_on
	_rig.launch_hold = launch_hold_on
	_rig.merge_lookahead = merge_look_on
	_tick = 0
	_trav_prev = null
	_clear_prev = null
	_clear_grow_tick = [-1000, -1000]
	_clear_miss = [0, 0]
	_clear_gap = [0.0, 0.0]
	_clear_cp_ok = [false, false]
	_prev_disp = null
	_sigma_changes = 0
	_swings = 0
	_last_swing_on = false
	_mode_seq = []
	_slam_frames = 0
	_max = {}
	_disp_t = 0.0
	digest_acc = 0
	_allow_cut_frames = 0
	_last_trans_t = -9.0
	_probe_max = 0.0
	_onset_dev = 0.0
	_launch_off_max = 0
	_onset_scroll = 0.0
	_offscreen_t = [0.0, 0.0]


func _finish(out: Dictionary) -> Dictionary:
	var splits: int = 0
	var merges: int = 0
	var was_split: bool = false
	var last: String = ""
	var change_times: Array = []
	for mc in _rig.mode_change_times():
		change_times.append(float(mc))
	var seq: Array = []
	for ms in _mode_seq:
		var mode: String = ms
		var split_like: bool = mode in ["split", "opening", "swing", "slam", "solo"] and mode != "merged"
		if split_like != was_split:
			if split_like:
				splits += 1
			else:
				merges += 1
			was_split = split_like
		if mode != last:
			seq.append(mode)
			last = mode
	out["splits"] = splits
	out["merges"] = merges
	out["swings"] = _swings
	out["sigma_changes"] = _sigma_changes
	out["slams"] = _slam_frames
	out["digest"] = str(digest_acc)
	out["end_mode"] = _mode_seq[-1] if not _mode_seq.is_empty() else ""
	out["modes"] = " ".join(PackedStringArray(seq))
	# flips (orientation changes) and mode changes per second, over the busiest second
	out["max_flips_per_second"] = _max_per_second(out.get("flip_times", []))
	out["max_changes_per_second"] = _max_per_second(change_times)
	return out


func _max_per_second(times: Array) -> float:
	var best: int = 0
	for i in range(times.size()):
		var n: int = 0
		for j in range(i, times.size()):
			if float(times[j]) - float(times[i]) < 1.0:
				n += 1
		best = maxi(best, n)
	return float(best)


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		fails.append(msg)


## One sim tick of a posed scenario: advance the clock, step the rig, then look at the frame at 144 Hz.
func _tick_rig(events: Array = []) -> void:
	_S.T += SplitRig.DT
	_S.tick += 1
	_S.dt = SplitRig.DT
	_rig.step(_S, vw, vh, events)
	_tick += 1
	_watch()


func _watch() -> void:
	_ft_prev = _ft_cur.duplicate()
	_fz_prev = _fz_cur.duplicate()
	for i in range(2):
		_ft_cur[i] = Vector2(_S.fighters[i].x, _S.fighters[i].y)
		_fz_cur[i] = float(_S.fighters[i].z)
	if _tick <= 1:
		_ft_prev = _ft_cur.duplicate()
		_fz_prev = _fz_cur.duplicate()
	var t_prev: float = float(_tick - 1) * SplitRig.DT
	var t_cur: float = float(_tick) * SplitRig.DT
	while _disp_t <= t_cur - 1e-9:
		var alpha: float = clampf((_disp_t - t_prev) / SplitRig.DT, 0.0, 1.0) if _tick > 1 else 1.0
		var fr: SplitFrame = _rig.frame(alpha)
		_frame_checks(fr, _rig.current(), alpha)
		if _record:
			_queue.append([fr, _fpos(0, alpha), _fpos(1, alpha)])
		_disp_t += 1.0 / DISPLAY_HZ
	var cur: SplitFrame = _rig.current()
	_travel_scan(cur)
	_clear_scan(cur)
	_mode_seq.append(cur.mode)
	if cur.sigma != _last_sigma:
		_sigma_changes += 1
		_last_sigma = cur.sigma
	var on: bool = cur.swing >= 0.0
	if on and not _last_swing_on:
		_swings += 1
	_last_swing_on = on
	if cur.slam:
		_slam_frames += 1
	digest_acc = _fold_digest(digest_acc, cur)


func _fold_digest(acc: int, f: SplitFrame) -> int:
	var v: Array = [f.sep, f.e, f.theta, f.c.x, f.c.y, f.cam_x[0], f.cam_y[0], f.cam_z[0], f.cam_x[1], f.cam_y[1], f.cam_z[1], f.anchor[0].x, f.anchor[1].y, f.feather]
	for x in v:
		acc = (acc * 1099511628211 + int(round(float(x) * 1000.0))) & 0x7FFFFFFFFFFFFFFF
	return acc


# ------------------------------------------------------------------------------------------------ per-frame checks

## A fighter as the host draws it: interpolated between the last two ticks, x along the shortest arc.
func _fz(i: int, alpha: float) -> float:
	return lerpf(_fz_prev[i], _fz_cur[i], alpha)


func _fpos(i: int, alpha: float) -> Vector2:
	var a: Vector2 = _ft_prev[i]
	var b: Vector2 = _ft_cur[i]
	return Vector2(SimWrap.wrap(a.x + SimWrap.sdx(a.x, b.x) * alpha), lerpf(a.y, b.y, alpha))


func _frame_checks(fr: SplitFrame, cur: SplitFrame, alpha: float = 1.0) -> void:
	frames_checked += 1
	var S := _S
	# 1. every sample point belongs to a rendered pane
	var owned: Array = [0, 0]
	for gy in range(GRID_Y):
		for gx in range(GRID_X):
			var p := Vector2((gx + 0.5) / GRID_X * vw, (gy + 0.5) / GRID_Y * vh)
			var w1: float = fr.weight1(p)
			owned[0 if w1 < 0.5 else 1] += 1
			if w1 < 0.999 and not bool(fr.active[0]):
				_fail_once("cover0", "%s: point %s belongs to pane 0, which is not rendered (mode %s)" % [_label, p, fr.mode])
			if w1 > 0.001 and not bool(fr.active[1]):
				_fail_once("cover1", "%s: point %s belongs to pane 1, which is not rendered (mode %s)" % [_label, p, fr.mode])
	# 1b. a fighter whose pane has a real share of the screen is on screen, inside that pane
	for i in range(2):
		var share: float = float(owned[i]) / float(GRID_X * GRID_Y)
		# A single shot on one fighter (a launch follow, a KO dolly) leaves the other out of frame by design.
		# A shot on one fighter (a launch, a cut-in), its ease back to the pair (solo_w), and an expanded pane (e) leave the
		# other fighter out of the picture by design.
		var pinned: bool = _rig.time - float(_rig._rush_pin_t[i]) < 0.3   # a long rush's pane waits at the arrival point: the rusher is off it by design
		var excluded: bool = pinned or (_rig.solo_kind != "" and _rig.solo_slot != i) or (_rig._ov_kind != "" and _rig._ov_slot != i) or _rig.solo_w > 0.001 or fr.e > 0.001
		# A pair that has just passed each other and whose split opens before the flip can happen (the flip waits for the
		# dwell, for them to stop being merge-close and for the panes to be one view or full apart) opens with the old sides.
		excluded = excluded or ((fr.mode == "opening" or fr.mode == "closing") and _rig.orientation_pending())
		# A launch the rule does not follow (docs/camera/buildings-in-frame.md section 7) leaves his pane by design while the pane holds
		# and pans; its own rows bound the return after landing (one cut).
		excluded = excluded or (_rig.launch_hold and int(_rig._lh[i]) != 0)
		if share < 0.15 or not bool(fr.active[i]) or excluded:
			_offscreen_t[i] = 0.0
			continue
		var fpp: Vector2 = _fpos(i, alpha)
		var pp: Vector2 = fr.screen_pos(i, fpp.x, fpp.y + CamParams.CHEST, _fz(i, alpha))
		var w1i: float = fr.weight1(pp)
		var inside: bool = pp.x >= 0.0 and pp.x <= vw and pp.y >= 0.0 and pp.y <= vh and (w1i >= 0.5 if i == 1 else w1i < 0.5)
		if inside or i == _rig._brink_win:   # the struggle's winner at the brink is off the edge by design (feel.md step 5)
			_offscreen_t[i] = 0.0
		else:
			_offscreen_t[i] += 1.0 / DISPLAY_HZ
			_note("fighter_off_pane_s", _offscreen_t[i])
			# A fighter may be off his pane's screen for as long as the travel budget's cut takes (TRAVEL_WAIT for a fling the
			# camera cannot catch up with, and a little for the tick it is made in): 0.30 s was the rigid follow's bound. The fold's
			# wide shot is an authored transition.
			if _offscreen_t[i] > (0.60 if _label == "fold" else CamParams.TRAVEL_WAIT + 0.6):
				_fail_once("offscreen", "%s: fighter %d has been out of its pane for %.2f s (mode %s) at t=%.2f pos %s sep %.3f e %.2f solo %s/%.2f slam %d u %.0f sigma %d/%d n %s" % [_label, i, _offscreen_t[i], fr.mode, float(_tick) / 60.0, pp, fr.sep, fr.e, _rig.solo_kind, _rig.solo_w, _rig._slam_slot, fr.held_u, fr.sigma, _rig.sigma_u, fr.n])
	# 2. the fighter sits in its pane at rest, and in UI's clear zone
	if fr.mode == "split" and fr.swing < 0.0 and fr.e < 0.001:
		for i in range(2):
			var a: Vector2 = fr.anchor[i]
			var w1: float = fr.weight1(a)
			var mine: float = w1 if i == 1 else 1.0 - w1
			if mine < 0.999:
				_fail_once("anchor_pane", "%s: fighter %d anchor %s is not in its own pane (weight %.2f)" % [_label, i, a, mine])
			if a.x < 0.045 * vw or a.x > 0.955 * vw or a.y < 0.179 * vh or a.y > 0.801 * vh:
				_fail_once("clear", "%s: fighter %d anchor %s is outside the clear zone" % [_label, i, a])
			var head: float = a.y - (CamParams.BODY_H * 0.5 + CamParams.BODY_H * 1.0) * fr.cam_z[i]
			if head < 0.0:
				_fail_once("headroom", "%s: fighter %d has less than a body height of headroom" % [_label, i])
	# The visible half-plane (Rendering culls on it): every sampled point a pane shows lies inside its plane.
	for gy in range(3):
		for gx in range(5):
			var pt: Vector2 = Vector2(vw * (0.05 + 0.225 * gx), vh * (0.1 + 0.4 * gy))
			var w1p: float = fr.weight1(pt)
			for i in range(2):
				var wi: float = w1p if i == 1 else 1.0 - w1p
				if wi > 0.001:
					var hp: Dictionary = fr.visible_half_plane(i)
					var inside: bool = hp.has("all") or (hp.has("n") and Vector2(hp["n"]).dot(pt) >= float(hp["d"]))
					if not inside:
						_fail_once("visplane", "%s: pane %d shows %s but its visible half-plane excludes it (%s)" % [_label, i, str(pt), str(hp)])
	# 3. limits between consecutive display frames
	if _prev_disp != null and not cur.cut:
		var dt: float = 1.0 / DISPLAY_HZ
		var moved_cut: bool = _allow_cut_frames > 0
		var slam_now: bool = fr.mode == "slam" or _prev_disp.mode == "slam"
		var trans: bool = fr.mode in ["opening", "closing", "swing", "solo", "slam"] or _prev_disp.mode in ["opening", "closing", "swing", "solo", "slam"]
		# a transition's tail (the slew limiter finishing a large zoom change) counts as part of it for a second
		if trans:
			_last_trans_t = _disp_t
		trans = trans or _disp_t - _last_trans_t < 1.0
		for i in range(2):
			if not bool(fr.active[i]) or not bool(_prev_disp.active[i]):
				continue
			var dz: float = absf(log(fr.cam_z[i]) - log(_prev_disp.cam_z[i])) / dt
			var zlim: float = CamParams.ZOOM_RATE_TRANS if (trans or fr.mode == "merged") else CamParams.ZOOM_RATE
			_note("zoom_rate", dz)
			if _rig._punch_t >= 0.0:
				_punch_seen_t = _disp_t
			var punching: bool = _disp_t - _punch_seen_t < 0.2
			if not slam_now and not moved_cut and dz > zlim * TOL + 0.3 * (CamParams.TIER_PUSH if _push_active() else 0.0) + (2.0 * CamParams.LIVE_PUNCH / CamParams.LIVE_PUNCH_LEN if punching else 0.0):
				_fail_once("zoom", "%s: pane %d zoom rate %.2f e-folds a second (limit %.2f) at t=%.2f mode %s sep %.3f e %.2f solo_w %.2f" % [_label, i, dz, zlim, float(_tick) / 60.0, fr.mode, fr.sep, fr.e, _rig.solo_w])
			var da: float = (fr.anchor[i] - _prev_disp.anchor[i]).length() / vw * (60.0 / DISPLAY_HZ)
			var seen: bool = fr.sep > 0.02 and _prev_disp.sep > 0.02
			if seen:
				_note("anchor_step", da)
			if seen and not slam_now and not moved_cut and da > CamParams.ANCHOR_STEP_TRANS * TOL:
				_fail_once("anchor_move", "%s: pane %d anchor moved %.3f of the width in a tick at t=%.2f mode %s/%s sep %.3f solo %s" % [_label, i, da, float(_tick) / 60.0, _prev_disp.mode, fr.mode, fr.sep, _rig.solo_kind])
		var dc: float = (fr.c - _prev_disp.c).length() / vw * (60.0 / DISPLAY_HZ)
		var divider_seen: bool = bool(fr.active[1]) and bool(_prev_disp.active[1]) and fr.line_alpha > 0.0 and _prev_disp.line_alpha > 0.0
		if divider_seen:
			_note("divider_step", dc)
		if divider_seen and not slam_now and not moved_cut and dc > CamParams.DIVIDER_STEP * TOL:
			_fail_once("divider", "%s: the divider moved %.3f of the width in a tick at t=%.2f mode %s/%s sep %.3f c %s -> %s" % [_label, dc, float(_tick) / 60.0, _prev_disp.mode, fr.mode, fr.sep, str(_prev_disp.c), str(fr.c)])
		var dth: float = absf(angle_difference(_prev_disp.theta, fr.theta)) / dt
		if divider_seen:
			_note("divider_deg_per_s_outside_swing", rad_to_deg(dth) if (fr.swing < 0.0 and _prev_disp.swing < 0.0) else 0.0)
		if divider_seen and fr.swing < 0.0 and _prev_disp.swing < 0.0 and not slam_now and not moved_cut and dth > CamParams.TILT_RATE_MAX * TOL * 1.5:
			_fail_once("tilt", "%s: the divider turned %.0f degrees a second outside a swing at t=%.2f mode %s/%s sep %.3f theta %.3f -> %.3f" % [_label, rad_to_deg(dth), float(_tick) / 60.0, _prev_disp.mode, fr.mode, fr.sep, _prev_disp.theta, fr.theta])
		# the fighter's offset from its anchor must not jump
		for i in range(2):
			if not bool(fr.active[i]) or not bool(_prev_disp.active[i]) or fr.mode == "merged" or _rig.time - float(_rig._rush_pin_t[i]) < 0.3:
				continue
			var fp: Vector2 = _fpos(i, alpha)
			var g: Vector2 = fr.screen_pos(i, fp.x, fp.y + CamParams.CHEST, _fz(i, alpha)) - fr.anchor[i]
			if _prev_g_valid[i]:
				var step_px: float = (g - _prev_g[i]).length() / vw * (60.0 / DISPLAY_HZ)
				# A pop is a camera step the fighter did not make: judge frames where the fighter itself hardly moved.
				var fmove: float = (Vector2(SimWrap.sdx(_prev_fpos[i].x, fp.x), fp.y - _prev_fpos[i].y)).length() * fr.cam_z[i] / vw
				# (a fighter the pane has lost, more than a screen from his anchor, is not seen to move: the travel budget's cut
				# is what brings him back)
				var calm: bool = fmove < 0.004 and absf(g.x) < vw and absf(g.y) < vh
				var plain: bool = fr.mode in ["split", "merged"] and _prev_disp.mode in ["split", "merged"] and fr.swing < 0.0
				if calm and plain:
					_note("camera_step_when_calm", step_px)
					if step_px > CamParams.ANCHOR_STEP * TOL:
						print("  DBG %s t=%.3f i=%d mode %s/%s sep %.3f prev_g %s g %s cam_x %.1f fx %.1f cam_z %.4f anchor %s prev_anchor %s fmove %.5f" % [_label, _disp_t, i, fr.mode, _prev_disp.mode, fr.sep, _prev_g[i], g, fr.cam_x[i], fp.x, fr.cam_z[i], fr.anchor[i], _prev_disp.anchor[i], fmove])
						_fail_once("calm_step", "%s: fighter %d moved %.3f of the width against its anchor while it barely moved" % [_label, i, step_px])
	if _allow_cut_frames > 0:
		_allow_cut_frames -= 1
	_prev_disp = fr
	for i in range(2):
		var fp2: Vector2 = _fpos(i, alpha)
		_prev_fpos[i] = fp2
		_prev_g[i] = fr.screen_pos(i, fp2.x, fp2.y + CamParams.CHEST, _fz(i, alpha)) - fr.anchor[i]
		_prev_g_valid[i] = bool(fr.active[i])


var _prev_g_valid: Array = [false, false]
var _prev_fpos: Array = [Vector2.ZERO, Vector2.ZERO]
var _probe_max: float = 0.0
var _onset_dev: float = 0.0
var _onset_scroll: float = 0.0
var _fz_prev: Array = [0.0, 0.0]
var _fz_cur: Array = [0.0, 0.0]
var _ft_prev: Array = [Vector2.ZERO, Vector2.ZERO]
var _ft_cur: Array = [Vector2.ZERO, Vector2.ZERO]
var _failed_once: Dictionary = {}


func _push_active() -> bool:
	return _rig._push[0] >= 0.0 or _rig._push[1] >= 0.0


func _fail_once(key: String, msg: String) -> void:
	checks += 1
	var k: String = _label + "|" + key
	if not _failed_once.has(k):
		_failed_once[k] = true
		fails.append(msg)


## What the foreground is told to open (clear[i], docs/camera/city-in-depth.md sections 2 and 3), in every row: on a tick that is
## not a cut for the pane, an edge of the rectangle grows by at most CLEAR_GROW of the width and narrows by at most CLEAR_SHRINK, and
## only when no edge has grown for CLEAR_HOLD seconds (so a stand and a sink are never within a second of each other); sigma
## moves by at most 1 / CLEAR_SINK a second up and 1 / CLEAR_STAND down; the rectangle holds his chest while he is on the screen;
## a cut frame says cut for every shown pane.
func _clear_scan(cur: SplitFrame) -> void:
	var prev: SplitFrame = _clear_prev
	_clear_prev = cur
	for i in range(2):
		if not bool(cur.active[i]) or cur.clear[i].is_empty():
			continue
		var c: Dictionary = cur.clear[i]
		var f = _S.fighters[i]
		if cur.cut:
			_check(bool(c.get("cut", false)), "%s: pane %d's clear[] did not say cut on a cut frame" % [_label, i])
			continue
		var r: Rect2 = c["rect"]
		if r.size == Vector2.ZERO:
			continue
		var chest: Vector2 = cur.screen_pos(i, f.x, f.y + CamParams.CHEST, float(f.z))
		var inside_screen: bool = chest.x >= 0.0 and chest.x <= vw and chest.y >= 0.0 and chest.y <= vh and (cur.weight1(chest) >= 0.5 if i == 1 else cur.weight1(chest) < 0.5)
		# The rectangle grows at a bounded rate, so it may trail a chest that jumps or outruns it; it must be closing the
		# gap at that rate: more ticks behind than 4 plus the widest gap of the streak over the rate is a fault.
		var grown: Rect2 = r.grow(2.0)
		var reg: Rect2 = c.get("region", Rect2(Vector2.ZERO, Vector2(vw, vh)))
		var rate: float = maxf(CamParams.CLEAR_GROW * reg.size.x, 1.0)
		var chest_step: float = (chest - Vector2(_clear_cp[i])).length() if bool(_clear_cp_ok[i]) else 0.0
		_clear_cp[i] = chest
		_clear_cp_ok[i] = true
		if inside_screen and not grown.has_point(chest) and chest_step >= 0.75 * rate:
			pass   # he outruns the rectangle's own growth rate: it trails him by design until he slows or the camera catches up
		elif inside_screen and not grown.has_point(chest):
			var gap: float = maxf(maxf(grown.position.x - chest.x, chest.x - grown.end.x), maxf(grown.position.y - chest.y, chest.y - grown.end.y))
			_clear_miss[i] += 1
			_clear_gap[i] = maxf(float(_clear_gap[i]), gap)
			var allowed: int = 4 + int(ceil(float(_clear_gap[i]) / rate))
			if _clear_miss[i] > allowed:
				_fail_once("clear_holds", "%s: pane %d's clear rectangle %s has not held his chest %s for %d ticks (widest gap %.0f px, at most %d) at t=%.2f s" % [_label, i, str(r), str(chest), _clear_miss[i], float(_clear_gap[i]), allowed, float(_tick) / 60.0])
		else:
			_clear_miss[i] = 0
			_clear_gap[i] = 0.0
		if bool(c.get("cut", false)):   # the pane's own jump (it opens, or its picture is cut): the rectangle starts again
			_clear_grow_tick[i] = _tick
			continue
		if prev == null or prev.clear[i].is_empty() or bool(prev.cut) or not bool(prev.active[i]):
			continue
		var pr: Rect2 = prev.clear[i]["rect"]
		if pr.size == Vector2.ZERO:
			continue
		var gmax: float = CamParams.CLEAR_GROW * vw * 1.02 + 0.5
		var smax: float = CamParams.CLEAR_SHRINK * vw * 1.02 + 0.5
		var grew: bool = false
		for e in [[pr.position.x, r.position.x, -1.0], [pr.end.x, r.end.x, 1.0], [pr.position.y, r.position.y, -1.0], [pr.end.y, r.end.y, 1.0]]:
			var dgrow: float = (float(e[1]) - float(e[0])) * float(e[2])   # outward is positive
			if dgrow > 0.001:
				grew = true
				if dgrow > gmax:
					_fail_once("clear_grow", "%s: pane %d's clear rectangle grew by %.1f px in a tick (bound %.1f) at t=%.2f s" % [_label, i, dgrow, gmax, float(_tick) / 60.0])
			elif dgrow < -0.001:
				if -dgrow > smax:
					_fail_once("clear_shrink", "%s: pane %d's clear rectangle narrowed by %.1f px in a tick (bound %.1f) at t=%.2f s" % [_label, i, -dgrow, smax, float(_tick) / 60.0])
				if _tick - int(_clear_grow_tick[i]) < int(CamParams.CLEAR_HOLD * 60.0) - 1:
					_fail_once("clear_hold", "%s: pane %d's clear rectangle narrowed %d ticks after it last grew (the hold is %d) at t=%.2f s" % [_label, i, _tick - int(_clear_grow_tick[i]), int(CamParams.CLEAR_HOLD * 60.0), float(_tick) / 60.0])
		if grew:
			_clear_grow_tick[i] = _tick
		var ds: float = float(c["sigma"]) - float(prev.clear[i]["sigma"])
		if ds > 1.0 / (CamParams.CLEAR_SINK * 60.0) * 1.05 + 1e-6 or -ds > 1.0 / (CamParams.CLEAR_STAND * 60.0) * 1.05 + 1e-6:
			_fail_once("clear_sigma", "%s: pane %d's sigma moved by %.4f in a tick at t=%.2f s" % [_label, i, ds, float(_tick) / 60.0])


## The travel budget (docs/camera/split-screen.md section 24h), in every row: on a tick that is not a cut, a pane that has a real
## share of the screen in both frames does not change its picture by more than TRAVEL_MAX of the width, from its camera's step
## at its zoom and half of its zoom's change. A cut-in's camera (an overlay) is a shot of its own and is not held to it.
func _travel_scan(cur: SplitFrame) -> void:
	var prev: SplitFrame = _trav_prev
	_trav_prev = cur
	if not _rig.travel_budget or prev == null or cur.cut or prev.vw != cur.vw or _rig._ov_kind != "" or _rig.intro_active or _rig.fold_active or _rig._lg_slot >= 0 or _rig._lg_rel:
		return   # a cut-in's camera is a shot of its own, and so is a composed intro (not in the required clips: Tools' note in 24h)
	var b: float = CamParams.TRAVEL_MAX_REDUCED if (_rig.reduced_motion or _rig.flash_reduced) else CamParams.TRAVEL_MAX
	for i in range(2):
		if not bool(cur.active[i]) or not bool(prev.active[i]):
			continue
		if _share(cur, i) < 0.2 or _share(prev, i) < 0.2:
			continue
		var dx: float = SimWrap.sdx(prev.cam_x[i], cur.cam_x[i])
		var dy: float = cur.cam_y[i] - prev.cam_y[i]
		var t: float = sqrt(dx * dx + dy * dy) * cur.cam_z[i] / vw + 0.5 * absf(log(cur.cam_z[i] / prev.cam_z[i]))
		_note("travel_per_tick", t)
		if t > b * 1.02:
			_fail_once("travel", "%s: pane %d's picture changed by %.3f of the width in a tick at t=%.2f s (budget %.3f; mode %s, solo %s)" % [_label, i, t, float(_tick) / 60.0, b, cur.mode, _rig.solo_kind])


func _note(key: String, v: float) -> void:
	_max[key] = maxf(float(_max.get(key, 0.0)), v)
	var k: String = "max " + key
	if v > float(_maxv.get(k, 0.0)):
		_maxv[k] = v
		stats[k] = "%.4f  (%s, t=%.2f s)" % [v, _label, float(_tick) / 60.0]


# ------------------------------------------------------------------------------------------------ posing helpers

func _pose(ax: float, ay: float, bx: float, by: float) -> void:
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	A.x = SimWrap.wrap(ax)
	A.y = ay
	B.x = SimWrap.wrap(bx)
	B.y = by


func _seed_rig() -> void:
	_rig.reset(_S, vw, vh)
	_watch_first()
	_last_sigma = _rig.sigma_shown
	_prev_g_valid = [false, false]


func _watch_first() -> void:
	_tick = 1
	_clear_prev = null   # a re-seeded rig starts its rectangles again
	_prev_disp = null    # ... and its display frames: a re-seed is a new match (a cut), not a move of the camera
	_trav_prev = null    # ... and the travel scan's (a row that seeds twice compared its second flight with the first one's end)
	_clear_grow_tick = [-1000, -1000]
	_clear_miss = [0, 0]
	_disp_t = float(_tick) * SplitRig.DT
	_mode_seq.append(_rig.current().mode)


# ------------------------------------------------------------------------------------------------ scenarios

## Separation 0 to 0.998 of the antipode and back, across the seam.
func _out_and_back(dy: float) -> Dictionary:
	var W: float = SimConst.W
	var ax: float = W - 3000.0
	_pose(ax, 40.0, ax + 40.0, 40.0 + dy)
	_seed_rig()
	for _i in range(90):
		_tick_rig()
	var secs: float = 30.0 if render_mode else 100.0
	var n: int = int(secs * 60.0)
	var top: float = 0.998 * SimConst.HALF
	for k in range(n):
		# out over the first half, back over the second
		var q: float = float(k) / float(n / 2) if k < n / 2 else 2.0 - float(k) / float(n / 2)
		var sep: float = 40.0 + (top - 40.0) * q * q
		_pose(ax, 40.0, ax + sep, 40.0 + dy)
		_tick_rig()
	for _i in range(200):
		_tick_rig()
	return {}


## B moves through the antipode. dir +1: B keeps going right (u increases through HALF); -1: the other way.
func _antipode(dir: float, wobble: float, reduced: bool = false) -> Dictionary:
	_rig.reduced_motion = reduced
	var H: float = SimConst.HALF
	var ax: float = 30000.0
	var span: float = 12000.0
	var start_u: float = dir * (H - span)
	_pose(ax, 200.0, ax + start_u, 200.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var n: int = 600
	for k in range(n):
		var u: float = dir * (H - span + 2.0 * span * float(k) / float(n))
		_pose(ax, 200.0, ax + u, 200.0)
		_tick_rig()
	for _i in range(200):
		_tick_rig()
	return {}


func _antipode_round_trip() -> Dictionary:
	var H: float = SimConst.HALF
	var ax: float = 30000.0
	var span: float = 12000.0
	_pose(ax, 200.0, ax + H - span, 200.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var n: int = 400
	for k in range(n):
		_pose(ax, 200.0, ax + H - span + 2.0 * span * float(k) / float(n), 200.0)
		_tick_rig()
	for _i in range(150):
		_tick_rig()
	for k in range(n):
		_pose(ax, 200.0, ax + H + span - 2.0 * span * float(k) / float(n), 200.0)
		_tick_rig()
	for _i in range(200):
		_tick_rig()
	return {}


## Separation wobbling by +-amp around the antipode.
func _antipode_jitter(amp: float) -> Dictionary:
	var H: float = SimConst.HALF
	var ax: float = 30000.0
	_pose(ax, 200.0, ax + H - 8000.0, 200.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var flips: Array = []
	var last: int = _rig.sigma_shown
	for k in range(1800):
		var u: float = H + amp * sin(0.05 * maxf(0.0, float(k - 100))) - (1.0 - clampf(float(k) / 100.0, 0.0, 1.0)) * 8000.0
		_pose(ax, 200.0, ax + u, 200.0)
		_tick_rig()
		if _rig.sigma_u != last:
			flips.append(float(_tick) / 60.0)
			last = _rig.sigma_u
	return {"flip_times": flips}


## Fighters at a large height difference passing each other (separation through zero), with a dead band of `amp`.
func _pass_through(dy: float, amp: float) -> Dictionary:
	var ax: float = 40000.0
	_pose(ax, 100.0, ax + 3000.0, 100.0 + dy)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var n: int = 600
	for k in range(n):
		var q: float = float(k) / float(n)
		var u: float = 3000.0 - 6000.0 * q if amp == 0.0 else amp * sin(q * 40.0) + 3000.0 * (1.0 - clampf(float(k) / 120.0, 0.0, 1.0)) * (1.0 if k < 120 else 0.0)
		_pose(ax, 100.0, ax + u, 100.0 + dy)
		_tick_rig()
	for _i in range(200):
		_tick_rig()
	return {}


## The separation oscillates +-10% around the split line (in the r metric), slowly and fast.
func _line_jitter(lo: float, hi: float, r_line: float) -> Dictionary:
	var ax: float = 30000.0
	# the separation at which r = r_line (level, tier 1)
	var z: float = r_line * vh / CamParams.BODY_H
	var d_line: float = vw / z - CamParams.FIT_MARGIN_X
	_pose(ax, 40.0, ax + d_line * 0.5, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	for k in range(2400):
		var s: float = d_line * (lo + (hi - lo) * (0.5 + 0.5 * sin(float(k) * 0.12)))
		_pose(ax, 40.0, ax + s, 40.0)
		_tick_rig()
	return {}


func _slam(feint: bool, off: bool = false) -> Dictionary:
	_rig.slam_off = off   # the switch of section 15: no door, the ordinary merge, under reduced flashing
	_rig.flash_reduced = off
	var ax: float = 50000.0
	var sep: float = 5000.0
	_pose(ax, 40.0, ax + sep, 40.0)
	_seed_rig()
	for _i in range(150):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	_check(_rig.split_wanted and _rig.sep > 0.99, "%s: not split before the rush" % _label)
	# A rushes at B for 0.6 s, the way stepRush does: a fraction dt / remaining of the gap each tick.
	var r := SimState.Rush.new()
	r.tgt = B
	r.off = -A.face * 60.0
	r.end = _S.T + 0.6
	A.rush = r
	var ticks: int = 0
	while A.rush != null and ticks < 100:
		var rem: float = r.end - _S.T
		var tx: float = B.x + r.off
		if feint and ticks == 12:
			A.rush = null
			break
		if rem <= SplitRig.DT:
			A.x = SimWrap.wrap(tx)
			A.rush = null
		else:
			A.x = SimWrap.wrap(A.x + SimWrap.sdx(A.x, tx) * SplitRig.DT / rem)
		_tick_rig()
		ticks += 1
		if A.rush == null:
			break
	_allow_cut_frames = 0
	for _i in range(150):
		_tick_rig()
	if not feint:
		_check(_rig.sep <= 0.001, "%s: still two panes after the slam" % _label)
	else:
		_check(_rig.sep >= 0.99, "%s: the feint left the panes open" % _label)
	return {}


## The launched fighter's offset from where the camera means him to be, in screen widths (the lag bound's number).
func _probe(slot: int) -> void:
	var cur: SplitFrame = _rig.current()
	var f = _S.fighters[slot]
	var pi: int = 1 if cur.shows(1) else 0
	var off: float = (cur.screen_pos(pi, f.x, f.y + CamParams.CHEST, float(f.z)) - cur.anchor[slot]).length() / vw
	_probe_max = maxf(_probe_max, off)


func _launch(speed: float, dist: float, vertical: bool = false, gap: float = 500.0) -> Dictionary:
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + gap, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var B = _S.fighters[1]
	B.state = "launched"
	if vertical:
		# straight up and back down in 0.6 s, so the landing is beside the other fighter
		var T: float = 0.6
		var n: int = int(T * 60.0)
		for k in range(n):
			var t: float = float(k) * SplitRig.DT
			B.y = 40.0 + speed * t * (1.0 - t / T)
			B.vy = speed * (1.0 - 2.0 * t / T)
			_tick_rig()
		B.y = 40.0
		B.vy = 0.0
	else:
		var flight: float = clampf(dist / maxf(speed, 1.0), 0.2, 6.0)
		B.vx = dist / flight
		var n2: int = int(flight * 60.0)
		var pcam: int = 1 if _rig.current().shows(1) else 0
		var cam_p: float = _rig.current().cam_x[pcam]
		var off_run: int = 0
		for k in range(n2):
			B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
			_tick_rig()
			if _on_screen(_rig.current(), 1):
				off_run = 0
			else:
				off_run += 1
				_launch_off_max = maxi(_launch_off_max, off_run)
			# The first ticks of the flight are the onset (his velocity steps from rest): the re-frame limiter eases the camera
			# (it moves at most SCROLL_CAP of the width a tick) and lets him drift to CAP_LAG; after CAP_MAX ticks
			# the lag bound's 0.20 holds.
			var cur_l: SplitFrame = _rig.current()
			if k < CamParams.CAP_MAX + 1:
				_onset_dev = maxf(_onset_dev, (cur_l.screen_pos(1 if cur_l.shows(1) else 0, B.x, B.y + CamParams.CHEST, float(B.z)) - cur_l.anchor[1]).length() / vw)
			cam_p = cur_l.cam_x[pcam]
			if k >= CamParams.CAP_MAX + 4:
				_probe(1)
	B.state = "down"
	B.vx = 0.0
	for _i in range(360):
		_tick_rig()
	if not vertical and speed >= CamParams.LAUNCH_MIN_SPEED:
		# A flight the travel budget can follow keeps him within the lag bound; one it cannot is waited out (the HUD's edge arrow
		# points at him) and the pane cuts to him, after TRAVEL_WAIT of his being gone. So: he is never off his pane's
		# screen for longer than that wait and the cut's own latency, and the pane does not cut more often than the rule says.
		var flight_s: float = clampf(dist / maxf(speed, 1.0), 0.2, 6.0)
		var max_off: int = int((CamParams.TRAVEL_WAIT + 0.6 + (5.0 if _rig.launch_hold else 0.0)) * 60.0)
		_check(_launch_off_max <= max_off, "%s: the launched fighter was off his pane's screen for %d ticks of one flight (bound %d)" % [_label, _launch_off_max, max_off])
		var max_cuts: int = 2 * (int(ceil(flight_s / CamParams.TRAVEL_COOL)) + 1)   # two panes, each at most once in TRAVEL_COOL
		_check(_rig.travel_cuts <= max_cuts, "%s: %d cuts for the travel budget in a %.1f s flight (bound %d)" % [_label, _rig.travel_cuts, flight_s, max_cuts])
		_check(_rig.lag_cuts == 0, "%s: %d safety cuts in a launch" % [_label, _rig.lag_cuts])
		stats["lag bound " + _label] = "worst %.3f of the width, off the screen at most %d ticks, whips %d, safety cuts %d, budget cuts %d, ticks held back %d" % [_probe_max, _launch_off_max, _rig.lag_whips, _rig.lag_cuts, _rig.travel_cuts, _rig.travel_limited]
	return {}


## A launch too fast to follow (docs/camera/buildings-in-frame.md section 7): B flung along the street at `speed`, `dist` units.
## With the rule on and the speed over the threshold the pane holds its frame, then pans to him at no more than LH_STEP a tick
## (one cut at the landing, none in the air, no safety cut); he is back on his pane's screen a few seconds after landing; at a speed under the
## threshold the rule does nothing. Off: the numbers are reported for comparison.
func _launch_hold_run(speed: float, dist: float, on: bool) -> Dictionary:
	_rig.launch_hold = on
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 500.0, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var B = _S.fighters[1]
	B.state = "launched"
	var flight: float = clampf(dist / maxf(speed, 1.0), 0.2, 6.0)
	B.vx = dist / flight
	var n: int = int(flight * 60.0)
	var prev: Vector3 = Vector3.ZERO
	var prev_pane: int = -1
	var max_travel: float = 0.0
	var max_all: float = 0.0
	var max_all_k: int = -1
	var cuts: int = 0
	var off_run: int = 0
	var off_max: int = 0
	var back_at: int = -1
	var total: int = n + 480
	for k in range(total):
		if k < n:
			B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		elif k == n:
			B.state = "down"
			B.vx = 0.0
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var pc: int = 1 if cur.shows(1) else 0
		var cam: Vector3 = Vector3(cur.cam_x[pc], cur.cam_y[pc], cur.cam_z[pc])
		if cur.cut:
			cuts += 1
		elif prev_pane == pc:
			var dx: float = SimWrap.sdx(prev.x, cam.x)
			var dy: float = cam.y - prev.y
			var tr: float = sqrt(dx * dx + dy * dy) * cam.z / vw + 0.5 * absf(log(cam.z / maxf(prev.z, 0.0001)))
			# the rule's own bound is read while it is on (holding or panning): the onset and the landing are other rules'
			if int(_rig._lh[pc]) != 0:
				max_travel = maxf(max_travel, tr)
			max_all = maxf(max_all, tr)
			if tr >= max_all:
				max_all_k = k
		prev = cam
		prev_pane = pc
		if _on_screen(cur, 1):
			if k >= n and back_at < 0:
				back_at = k - n
			off_run = 0
		else:
			off_run += 1
			off_max = maxi(off_max, off_run)
	var thr: float = CamParams.LH_SPEED * 1.1 + 0.002
	if on and speed * (CamParams.LAUNCH_FLOOR * vh / CamParams.BODY_H) / 60.0 / vw > CamParams.LH_SPEED:
		_check(_rig.launch_holds >= 1 and _rig.launch_pans + _rig.launch_hold_cuts >= 1, "%s: the rule did not engage (holds %d, pans %d, cuts %d)" % [_label, _rig.launch_holds, _rig.launch_pans, _rig.launch_hold_cuts])
		_check(max_travel <= thr, "%s: the picture moved %.4f of the width in a tick with the rule on (bound %.4f)" % [_label, max_travel, thr])
		# the first frame, and one cut when he has landed far from the held frame (none in the air)
		_check(_rig.lag_cuts == 0 and _rig.launch_hold_cuts <= 1 and cuts <= 2, "%s: %d safety cuts, %d hold cuts, %d cut frames" % [_label, _rig.lag_cuts, _rig.launch_hold_cuts, cuts])
		_check(back_at >= 0 and back_at <= 300, "%s: he was back on his pane's screen %d ticks after landing (bound 300)" % [_label, back_at])
	elif on:
		_check(_rig.launch_holds == 0, "%s: the rule engaged for a launch under its threshold (%d holds)" % [_label, _rig.launch_holds])
	stats["detail " + _label] = "max travel while the rule is on %.4f (any tick %.4f at %d of %d) of the width a tick, %d cut frames, holds %d, pans %d, hold cuts %d, off his pane at most %d ticks, back %d ticks after landing" % [max_travel, max_all, max_all_k - 120, n, cuts, _rig.launch_holds, _rig.launch_pans, _rig.launch_hold_cuts, off_max, back_at]
	return {}


## A launch through `links` buildings 700 units apart (docs/camera/buildings-in-frame.md section 3), the dolly's switch on, the
## events the sim sends (launch_depth, then for each building building_hit and, but the last, chain_link): the body is on his
## pane's screen at every tick, the picture moves by at most STAGE_STEP (+10%) a tick during the chain, no cut after the first
## frame, no smash cut-in, and the stage moves at most ceil(links / 2) + 1 times.
func _stage_chain(links: int) -> Dictionary:
	_rig.depth_dolly = true
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 400.0, 40.0)
	_seed_rig()
	for _i in range(90):
		_tick_rig()
	var B = _S.fighters[1]
	B.state = "launched"
	var speed: float = 4500.0   # over LAUNCH_MIN_SPEED, as a building launch is (the sim's are 5,000 and up), under the rule's threshold
	B.vx = speed
	var b0: float = B.x + 900.0
	var spacing: float = 700.0
	var last_hit_k: int = -1
	var next_b: int = 0
	var prev: Vector3 = Vector3.ZERO
	var prev_pane: int = -1
	var max_travel: float = 0.0
	var max_k: int = -1
	var cuts: int = 0
	var off: int = 0
	var smash: int = 0
	var end_k: int = int((900.0 + float(links) * spacing) / (speed * 0.45) * 60.0) + 70
	for k in range(end_k + 240):
		var evs: Array = []
		if k == 0:
			var ld := SimState.FxEvent.new()
			ld.type = "launch_depth"
			ld.x = B.x
			ld.y = B.y
			ld.x1 = b0
			ld.y1 = 60.0
			ld.z = -190.0
			ld.b = 0.0
			ld.dur = 0.45
			ld.n = float(links)
			ld.owner = 0.0
			ld.victim = 1.0
			var le := SimState.FxEvent.new()
			le.type = "launch"
			le.actor = 1.0
			evs = [le, ld]
		if last_hit_k < 0:
			B.x = SimWrap.wrap(B.x + speed * 0.7 ** float(next_b) * SplitRig.DT)   # a building keeps 0.7 of his speed
		B.y = 40.0 + 20.0 * sin(float(k) * 0.05)
		B.z = -190.0 * smoothstep(0.0, 0.5, float(k) * SplitRig.DT)
		if next_b < links and SimWrap.sdx(b0 + float(next_b) * spacing - 225.0, B.x) >= 0.0:
			var bh := SimState.FxEvent.new()
			bh.type = "building_hit"
			bh.victim = 1.0
			bh.actor = 1.0
			bh.link = next_b + 1
			bh.x = b0 + float(next_b) * spacing
			bh.y = 60.0
			bh.z = -190.0
			bh.h = 900.0
			bh.w = 450.0
			evs.append(bh)
			if next_b + 1 < links:
				var cl := SimState.FxEvent.new()
				cl.type = "chain_link"
				cl.victim = 1.0
				cl.owner = 0.0
				cl.link = next_b + 1
				cl.x = B.x
				cl.y = 60.0
				cl.z = -190.0
				cl.x1 = b0 + float(next_b + 1) * spacing
				cl.y1 = 60.0
				cl.z1 = -190.0
				cl.dur = spacing / (speed * 0.7 ** float(next_b + 1))
				evs.append(cl)
			else:
				last_hit_k = k
			next_b += 1
		if last_hit_k >= 0 and k >= last_hit_k + 40:
			B.state = "down"
			B.vx = 0.0
		_tick_rig(evs)
		var cur: SplitFrame = _rig.current()
		var pc: int = 1 if cur.shows(1) else 0
		var cam: Vector3 = Vector3(cur.cam_x[pc], cur.cam_y[pc], cur.cam_z[pc])
		# the chain: from the launch to ten ticks after the last hit (the landing and the panes coming back are other rules')
		var in_chain: bool = last_hit_k < 0 or k <= last_hit_k + 10
		if cur.cut and in_chain:
			cuts += 1
		elif in_chain and prev_pane == pc and k > 3 + CamParams.CAP_MAX + 10:   # (the flight's onset is the re-frame limiter's)
			var dx: float = SimWrap.sdx(prev.x, cam.x)
			var dy: float = cam.y - prev.y
			var trv: float = sqrt(dx * dx + dy * dy) * cam.z / vw + 0.5 * absf(log(cam.z / maxf(prev.z, 0.0001)))
			if trv > max_travel:
				max_travel = trv
				max_k = k
		prev = cam
		prev_pane = pc
		if k > 2 and k < end_k and not _on_screen(cur, 1):
			off += 1
		if _rig._ov_kind == "smash":
			smash += 1
	var thr: float = CamParams.STAGE_STEP * 1.1 + 0.004
	_check(off == 0, "%s: he was off his pane's screen on %d ticks of the chain" % [_label, off])
	_check(max_travel <= thr, "%s: the picture moved %.4f of the width in a tick (bound %.4f)" % [_label, max_travel, thr])
	_check(cuts <= 1, "%s: %d cut frames" % [_label, cuts])
	_check(smash == 0, "%s: the smash cut-in played on %d ticks" % [_label, smash])
	# two buildings in frame at a time: the stage moves once a link (the launch sets the first), never more
	_check(_rig.stage_moves >= 1 and _rig.stage_moves <= links, "%s: the stage moved %d times (1 to %d)" % [_label, _rig.stage_moves, links])
	stats["detail " + _label] = "off his pane %d ticks, max travel %.4f of the width a tick (tick %d), %d cut frames (safety %d, budget %d, rush %d), stage moves %d, smash ticks %d" % [off, max_travel, max_k, cuts, _rig.lag_cuts, _rig.travel_cuts, _rig.rush_cuts, _rig.stage_moves, smash]
	return {}


## The dolly's approach cap (docs/camera/buildings-in-frame.md section 12): a building stands ahead of a close pair (its near face
## 190 units behind the plane, in the lens's line) and the pair is carried at 12 bh a second to the middle street. With the cap
## the lens closes on the face by no more than DOLLY_NEAR_RATE of its distance a second (a facade at 340 units no longer fills the
## screen and changes scale 4% a tick); both fighters stay on the screen, drawn no under 0.6 of their plane size.
func _dolly_near(on: bool) -> Dictionary:
	_rig.depth_dolly = true
	_rig.dolly_near_cap = on
	var ax: float = 70000.0
	_pose(ax, 40.0, ax + 110.0, 40.0)
	var b := SimState.Building.new()
	b.x = ax + 55.0
	b.w = 500.0
	b.d = 300.0
	b.z = -190.0 - 150.0
	b.h = 1200.0
	b.row = 1.0
	b.alive = true
	_S.buildings.append(b)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	B.state = "launched"   # a flight: the dolly's own cap is 12 bh a second
	var z: float = 0.0
	var prev_d: float = -1.0
	var worst_rate: float = 0.0
	var min_d: float = 1.0e9
	var min_size: float = 1.0e9
	var off: int = 0
	for k in range(300):
		z = maxf(z - 900.0 / 60.0, -1012.0)
		A.z = z
		B.z = z
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var lens: float = cur.focus_z[0] + CamParams.K_FACTOR * vh / maxf(cur.cam_z[0], 0.05)
		var d: float = lens - (b.z + b.d * 0.5)
		if d > 1.0:
			min_d = minf(min_d, d)
			if prev_d > 1.0 and d < prev_d:
				worst_rate = maxf(worst_rate, (prev_d - d) / prev_d * 60.0)   # the share of its distance closed in a second
			prev_d = d
		for i in range(2):
			var f = _S.fighters[i]
			if _size_ratio(cur, 0 if cur.shows(0) else 1, f) > 0.0:
				min_size = minf(min_size, _size_ratio(cur, 0 if cur.shows(0) else 1, f))
		if not _on_screen(cur, 0) or not _on_screen(cur, 1):
			off += 1
	if on:
		# once the lens is inside the cap's range it closes at no more than the rate (+10%), except at the floor of DOLLY_NEAR_MIN
		var bound: float = maxf(CamParams.DOLLY_NEAR_RATE * 1.1, CamParams.DOLLY_NEAR_MIN / maxf(min_d, 1.0) * 1.1)
		_check(worst_rate <= bound + 0.02, "%s: the lens closed %.2f of its distance in a second (bound %.2f)" % [_label, worst_rate, bound])
		_check(_rig.dolly_near_caps > 0, "%s: the cap never held the focus back" % _label)
		_check(off == 0, "%s: a fighter was off the screen on %d ticks" % [_label, off])
		_check(min_size >= 0.6, "%s: a fighter was drawn at %.2f of his plane size" % [_label, min_size])
	stats["detail " + _label] = "closest the lens got to the face %.0f units, fastest it closed %.2f of its distance a second, cap held %d ticks, smallest %.2f of plane size, off the screen %d ticks" % [min_d, worst_rate, _rig.dolly_near_caps, min_size, off]
	return {}


## A launch whose speed changes (docs/camera/buildings-in-frame.md section 10, the rule's engage and release): B flung at `v0`
## for `t0` seconds and then at `v1` for `t1` while still launched, the rule on. A spike that dies at once (7,000 units a second
## for five ticks, then 1,200) is the ordinary follow's: the rule does not engage. A fast flight that then slows (9,000 for 0.4 s,
## then 1,000) engages and ends when he slows (6 ticks under 0.8 of the threshold): at most one cut, and no pan, no hold at
## the end. `mz` runs it with the merge zoom limit on and checks the zoom comes in no faster than MZ_RATE in the merge.
func _launch_profile(v0: float, t0: float, v1: float, t1: float, expect_engage: bool, mz: bool) -> Dictionary:
	_rig.launch_hold = true
	_rig.merge_zoom_limit = mz
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 500.0, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var B = _S.fighters[1]
	B.state = "launched"
	var n0: int = int(t0 * 60.0)
	var n1: int = int(t1 * 60.0)
	var cuts: int = 0
	var prev_z: float = -1.0
	var worst_up: float = 0.0
	var merging_ticks: int = 0
	var end_ph: int = 0
	for k in range(n0 + n1 + 420):
		if k < n0:
			B.vx = v0
		elif k < n0 + n1:
			B.vx = v1
		else:
			B.vx = 0.0
			B.state = "down"
		B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if cur.cut and k > 0:
			cuts += 1
		var pc: int = 1 if cur.shows(1) and not cur.shows(0) else 0
		var z: float = cur.cam_z[pc]
		if prev_z > 0.0 and not cur.cut and k > n0 + n1:
			if _rig._merging_now():
				merging_ticks += 1
				worst_up = maxf(worst_up, log(z / prev_z))
		prev_z = z
		end_ph = int(_rig._lh[1])
	if expect_engage:
		_check(_rig.launch_holds >= 1, "%s: the rule did not engage (holds %d)" % [_label, _rig.launch_holds])
		_check(end_ph == 0 and _rig.launch_pans == 0, "%s: the rule was still on at the end (phase %d) or panned (%d)" % [_label, end_ph, _rig.launch_pans])
		_check(_rig.launch_hold_cuts <= 1, "%s: %d hold cuts (at most one)" % [_label, _rig.launch_hold_cuts])
	else:
		_check(_rig.launch_holds == 0, "%s: the rule engaged for a spike that died (%d holds)" % [_label, _rig.launch_holds])
	if mz:
		_check(worst_up <= CamParams.MZ_RATE * 1.1 + 0.0005, "%s: the zoom came in by %.4f in a tick while merging (limit %.4f)" % [_label, worst_up, CamParams.MZ_RATE])
	stats["detail " + _label] = "holds %d, hold cuts %d, pans %d, cut frames %d, ended in phase %d, merging ticks %d, fastest zoom-in while merging %.4f" % [_rig.launch_holds, _rig.launch_hold_cuts, _rig.launch_pans, cuts, end_ph, merging_ticks, worst_up]
	return {}


## One versus many (docs/camera/one-v-many.md sections 3 and 9): a match of three or four bodies, the framing on. The synthetic guards are
## `SimState.Fighter`s appended to the two-body state (the rig reads `S.fighters.size()`). Kinds: "walk" (a guard goes out to 3,000 units and back
## over twenty seconds: no zoom step over the comfort rate, no camera step over the travel bound, the one and the Empress always on the screen),
## "tag" (the nearest guard changes at once: the same bounds), "launched" (a guard 20 body heights up is a marker above, and the frame does not
## zoom), "split" (the pair 6,000 apart, a guard with the one: he is in the one's pane, the one is drawn at 32 px or more, and no marker).
func _add_guard(x: float, y: float):
	var g = SimState.Fighter.new()
	g.x = SimWrap.wrap(x)
	g.y = y
	g.state = "free"
	g.hidden = false
	g.tier = 1.0
	_S.fighters.append(g)
	return g


func _many_row(kind: String) -> Dictionary:
	_rig.many_framing = true
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + (6000.0 if kind == "split" else 300.0), 40.0)
	var g2 = _add_guard(ax + (350.0 if kind != "tag" else 450.0), 40.0)
	var g3 = _add_guard(ax + (1400.0 if kind != "split" else 400.0), 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var prev: Vector3 = Vector3.ZERO
	var prev_ok: bool = false
	var worst_travel: float = 0.0
	var worst_zstep: float = 0.0
	var off_screen: int = 0
	var z0: float = _rig.current().cam_z[0]
	var n: int = 1200 if kind == "walk" else 420
	for k in range(n):
		if kind == "walk":
			g3.x = SimWrap.wrap(ax + 700.0 + 1400.0 * (1.0 + sin(TAU * float(k) / 1200.0 - 0.5 * PI)))
		elif kind == "tag" and k == 150:
			var tmp: float = g2.x
			g2.x = g3.x
			g3.x = tmp
		elif kind == "launched" and k == 30:
			g3.y = 40.0 + 20.0 * CamParams.BODY_H
			g3.state = "launched"
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var cam: Vector3 = Vector3(cur.cam_x[0], cur.cam_y[0], cur.cam_z[0])
		if prev_ok and not cur.cut:
			var dx: float = SimWrap.sdx(prev.x, cam.x)
			var dy: float = cam.y - prev.y
			worst_travel = maxf(worst_travel, sqrt(dx * dx + dy * dy) * cam.z / vw + 0.5 * absf(log(cam.z / maxf(prev.z, 0.0001))))
			worst_zstep = maxf(worst_zstep, absf(log(cam.z / prev.z)))
		prev = cam
		prev_ok = true
		if kind != "split":
			for si in range(2):
				var f = _S.fighters[si]
				var sp: Vector2 = cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
				if sp.x < 0.0 or sp.x > vw or sp.y < 0.0 or sp.y > vh:
					off_screen += 1
	var cur2: SplitFrame = _rig.current()
	if kind == "walk" or kind == "tag":
		_check(worst_zstep <= CamParams.ZOOM_RATE_TRANS * SplitRig.DT * 1.1 + 1e-6, "%s: the zoom stepped %.4f in a tick (comfort %.4f)" % [_label, worst_zstep, CamParams.ZOOM_RATE_TRANS * SplitRig.DT])
		_check(worst_travel <= CamParams.SCROLL_MAX * 1.05, "%s: the camera travelled %.4f of the width in a tick (bound %.3f)" % [_label, worst_travel, CamParams.SCROLL_MAX])
		_check(off_screen == 0, "%s: the one or the Empress was off the screen for %d ticks" % [_label, off_screen])
	elif kind == "launched":
		var marked: bool = false
		for m in cur2.many_off:
			if int(m[0]) == 3 and int(m[1]) == 0:
				marked = true
		_check(marked, "%s: a guard 20 body heights up is not marked above (%s)" % [_label, str(cur2.many_off)])
		_check(absf(log(cur2.cam_z[0] / z0)) < 0.05, "%s: the frame zoomed %.3f for a launched guard" % [_label, log(cur2.cam_z[0] / z0)])
	elif kind == "split":
		_check(cur2.mode == "split", "%s: not a split view (%s)" % [_label, cur2.mode])
		var one = _S.fighters[0]
		_check(bool(cur2.hud_anchor(0, g2.x, g2.y, float(g2.z))["visible"]), "%s: the guard with the one is not in the one's pane" % _label)
		_check(cur2.apparent_height(0, one.x, one.y, float(one.z)) >= 31.0 * vh / 720.0, "%s: the one is drawn at %.1f px" % [_label, cur2.apparent_height(0, one.x, one.y, float(one.z))])
		_check(cur2.many_off.is_empty(), "%s: a marker for a body that is in a pane (%s)" % [_label, str(cur2.many_off)])
		var rc: Dictionary = cur2.clear[0]
		if rc.has("rect"):
			var gp: Vector2 = cur2.screen_pos(0, g2.x, g2.y + CamParams.CHEST, float(g2.z))
			_check(Rect2(rc["rect"]).grow(24.0).has_point(gp), "%s: the foreground's opening %s does not cover the guard with the one (%s)" % [_label, str(rc["rect"]), str(gp)])
	stats["detail " + _label] = "worst travel %.4f, worst zoom step %.4f, off screen %d, markers %s, mode %s" % [worst_travel, worst_zstep, off_screen, str(cur2.many_off), cur2.mode]
	return {}


## The beam struggle's framing (docs/camera/beam-struggle.md): a stand-in for Encounter's tug of war (`S.game.clash` with A, D and `mid`, which Simulation's
## slice adds to Clash), the point driven from the middle to the defender's hands and back, 240 ticks, then no clash. With the framing on: the focus leans
## toward the point by at most STRUGGLE_FOCUS of its offset, the view tightens by at most STRUGGLE_PUSH + STRUGGLE_BUILD, no tick travels over the
## bound, the end of the struggle is no step (the weight fades over STRUGGLE_FADE), both fighters stay on the screen. With it off nothing moves.
class FakeClash:
	var A = null
	var D = null
	var mid: float = 0.5


func _struggle_row(on: bool) -> Dictionary:
	_rig.struggle_framing = on
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 800.0, 40.0)
	_seed_rig()
	for _i in range(90):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var x0: float = _rig.current().cam_x[0]
	var fc := FakeClash.new()
	fc.A = _S.fighters[0]
	fc.D = _S.fighters[1]
	_S.game.clash = fc
	var prev: Vector3 = Vector3.ZERO
	var prev_ok: bool = false
	var worst_travel: float = 0.0
	var max_lean: float = 0.0
	var max_tight: float = 0.0
	var worst_k: int = -1
	var off_screen: int = 0
	var winner_off: int = 0
	var brink_seen: int = 0
	for k in range(420):
		if k < 240:
			fc.mid = 0.5 + 0.4 * (1.0 - absf(2.0 * float(k) / 240.0 - 1.0))
		elif k == 240:
			_S.game.clash = null
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var cam: Vector3 = Vector3(cur.cam_x[0], cur.cam_y[0], cur.cam_z[0])
		if prev_ok and not cur.cut:
			var dx: float = SimWrap.sdx(prev.x, cam.x)
			var dy: float = cam.y - prev.y
			var trv: float = sqrt(dx * dx + dy * dy) * cam.z / vw + 0.5 * absf(log(cam.z / maxf(prev.z, 0.0001)))
			if trv > worst_travel:
				worst_travel = trv
				worst_k = k
		prev = cam
		prev_ok = true
		max_lean = maxf(max_lean, absf(SimWrap.sdx(x0, cam.x)))
		max_tight = maxf(max_tight, cam.z / z0 - 1.0)
		if _rig._brink_win >= 0:
			brink_seen += 1
		for si in range(2):
			var f = _S.fighters[si]
			var sp: Vector2 = cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
			if sp.x < 0.0 or sp.x > vw or sp.y < 0.0 or sp.y > vh:
				if si == _rig._brink_win:
					winner_off += 1   # the winner at the brink: off the edge by design
				else:
					off_screen += 1
	_S.game.clash = null
	if on:
		# at the brink the focus goes to the middle of the meeting point and the loser: at most half the pair's distance
		_check(max_lean <= 0.5 * 800.0 + 40.0, "%s: the focus leaned %.0f units (limit %.0f)" % [_label, max_lean, 0.5 * 800.0 + 40.0])
		_check(brink_seen > 0, "%s: the brink never framed the losing side" % _label)
		_check(max_lean > 20.0, "%s: the focus did not lean toward the meeting point (%.0f units)" % [_label, max_lean])
		_check(worst_travel <= CamParams.SCROLL_MAX, "%s: the camera travelled %.4f of the width in a tick (bound %.3f)" % [_label, worst_travel, CamParams.SCROLL_MAX])
		_check(off_screen == 0, "%s: the losing fighter was off the screen for %d ticks" % [_label, off_screen])
	else:
		_check(max_lean < 1.0, "%s: the focus moved %.1f units with the framing off" % [_label, max_lean])
	stats["detail " + _label] = "focus lean %.0f units, view tightened %.3f, worst travel %.4f at tick %d, off screen %d, the winner off the edge %d (brink %d ticks)" % [max_lean, max_tight, worst_travel, worst_k, off_screen, winner_off, brink_seen]
	return {}


## The shot grammar's beam struggle (2026-10-23): with the meeting point held at the middle (no lean, no brink), the view pushes in
## slowly as the struggle builds, over its whole time, then the release lets go: a fast start and a soft landing, back to the
## pair's framing, no tick over the travel bound, no cut, both fighters on the screen.
func _struggle_build() -> Dictionary:
	_rig.struggle_framing = true
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 800.0, 40.0)
	_seed_rig()
	for _i in range(90):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var fc := FakeClash.new()
	fc.A = _S.fighters[0]
	fc.D = _S.fighters[1]
	fc.mid = 0.5
	_S.game.clash = fc
	var zs: Array = []
	var prev: Vector3 = Vector3.ZERO
	var prev_ok: bool = false
	var worst_travel: float = 0.0
	var cuts: int = 0
	var off: int = 0
	for k in range(300):
		if k == 200:
			_S.game.clash = null
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var cam: Vector3 = Vector3(cur.cam_x[0], cur.cam_y[0], cur.cam_z[0])
		zs.append(cam.z / z0)
		if cur.cut:
			cuts += 1
		if prev_ok and not cur.cut:
			var dx: float = SimWrap.sdx(prev.x, cam.x)
			var dy: float = cam.y - prev.y
			worst_travel = maxf(worst_travel, sqrt(dx * dx + dy * dy) * cam.z / vw + 0.5 * absf(log(cam.z / maxf(prev.z, 0.0001))))
		prev = cam
		prev_ok = true
		for i in range(2):
			if not _on_screen(cur, i):
				off += 1
	_S.game.clash = null
	var z100: float = float(zs[100])
	var z199: float = float(zs[199])
	var drop: float = z199 - float(zs[299])
	var early: float = z199 - float(zs[208])
	_check(z199 > z100 + 0.02, "%s: the view did not keep pushing in as the struggle built (%.3f at 100 ticks, %.3f at 199)" % [_label, z100, z199])
	_check(z199 >= 1.0 + 0.5 * CamParams.STRUGGLE_BUILD, "%s: the build pushed in only %.3f" % [_label, z199 - 1.0])
	_check(absf(float(zs[299]) - 1.0) < 0.02, "%s: the release did not come back to the pair (%.3f)" % [_label, float(zs[299])])
	_check(drop > 0.0 and early >= 0.3 * drop, "%s: the release did not let go fast (%.3f of %.3f in its first 8 ticks; an ease both ways gives about a quarter)" % [_label, early, drop])
	_check(worst_travel <= CamParams.SCROLL_MAX, "%s: the camera travelled %.4f of the width in a tick (bound %.3f)" % [_label, worst_travel, CamParams.SCROLL_MAX])
	_check(cuts == 0 and off == 0, "%s: %d cuts, %d ticks a fighter off the screen" % [_label, cuts, off])
	stats["detail " + _label] = "zoom x%.3f at 1 s 40, x%.3f at the end (3 s 20), released %.3f of %.3f in 8 ticks, back to x%.3f, worst travel %.4f" % [z100, z199, early, drop, float(zs[299]), worst_travel]
	return {}


## The apparent size of fighter i in pane p against his size on the plane at the zoom drawn: 1.0 is plane size.
func _size_ratio(cur: SplitFrame, p: int, f) -> float:
	var h: float = cur.apparent_height(p, f.x, f.y, float(f.z))
	return h / maxf(CamParams.BODY_H * cur.cam_z[p], 0.0001)


## A brawl pair drifts in depth at `rate` units a second (1.2 bh a second is 90) to depth `target` and stays: with the dolly on
## he is drawn at plane size the whole way (never under 95%, and his drawn size changes by at most 5% a second); off, the
## focus stays at 0 (the picture is the old one).
func _dolly_drift(rate: float, target: float, on: bool) -> Dictionary:
	_rig.depth_dolly = on
	var ax: float = 70000.0
	_pose(ax, 40.0, ax + 110.0, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var z: float = 0.0
	var dz: float = rate / 60.0
	var min_size: float = 1.0e9
	var max_rate: float = 0.0
	var max_focus: float = 0.0
	var prev_h: float = -1.0
	var worst_off: float = 0.0
	var ticks: int = int(absf(target) / dz) + 240
	for k in range(ticks):
		z = maxf(z - dz, target)
		A.z = z
		B.z = z
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var p: int = 0
		var h: float = cur.apparent_height(p, A.x, A.y, float(A.z))
		if on:
			min_size = minf(min_size, _size_ratio(cur, p, A))
		max_focus = maxf(max_focus, absf(cur.focus_z[0]))
		if prev_h > 0.0 and not cur.cut:
			max_rate = maxf(max_rate, absf(h - prev_h) / prev_h * 60.0)
		prev_h = h
		var pa: Vector2 = cur.screen_pos(p, A.x, A.y + CamParams.CHEST, float(A.z))
		worst_off = maxf(worst_off, maxf(maxf(-pa.x, pa.x - vw), maxf(-pa.y, pa.y - vh)))
	if on:
		_check(min_size >= 0.95, "%s: he was drawn at %.2f of his plane size (want 0.95 or more)" % [_label, min_size])
		_check(max_rate <= 0.05, "%s: his drawn size changed by %.3f a second (want 0.05 at most)" % [_label, max_rate])
		_check(absf(max_focus - absf(target)) < 20.0, "%s: the focus reached %.0f of %.0f" % [_label, max_focus, absf(target)])
		_check(worst_off <= 0.0, "%s: he left the screen by %.0f px" % [_label, worst_off])
		_check(_rig.travel_cuts == 0, "%s: %d cuts" % [_label, _rig.travel_cuts])
	else:
		_check(max_focus == 0.0, "%s: the focus moved to %.1f with the dolly off" % [_label, max_focus])
	stats["dolly drift " + _label] = "min size %.3f, size changes %.3f a second at most, focus %.0f, off %.0f px" % [min_size, max_rate, max_focus, worst_off]
	_rig.depth_dolly = false
	return {}


## A sidestep (1 bh over 15 ticks: 4 bh a second, past the cap of 3) from the front street: never under 85% of his size.
func _dolly_sidestep() -> Dictionary:
	_rig.depth_dolly = true
	var ax: float = 70000.0
	_pose(ax, 40.0, ax + 110.0, 40.0)
	_seed_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	for _i in range(150):
		_tick_rig()
	var min_size: float = 1.0e9
	var max_rate: float = 0.0
	var prev_h: float = -1.0
	for k in range(240):
		var z: float = -75.0 * smoothstep(0.0, 15.0, float(k)) + 75.0 * smoothstep(90.0, 105.0, float(k))
		A.z = z
		B.z = z
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		min_size = minf(min_size, _size_ratio(cur, 0, A))
		var h: float = cur.apparent_height(0, A.x, A.y, float(A.z))
		if prev_h > 0.0:
			max_rate = maxf(max_rate, absf(h - prev_h) / prev_h * 60.0)
		prev_h = h
	_check(min_size >= 0.85, "%s: he was drawn at %.2f of his plane size (the floor is 0.85)" % [_label, min_size])
	stats["dolly sidestep"] = "min size %.3f, size changes %.3f a second at most" % [min_size, max_rate]
	_rig.depth_dolly = false
	return {}


## A pair astride an avenue in the middle street: the camera's x stands inside the avenue and the pair's midpoint is within
## 0.12 of the width of the middle of the frame, so it is seen down the avenue with nothing opened.
func _dolly_crossing() -> Dictionary:
	_rig.depth_dolly = true
	var ax: float = -1.0
	var x: float = 0.0
	while x < SimConst.W:
		if WorldLanes.avenueAt(_S, x, 75.0) >= 0:
			ax = x
			break
		x += 50.0
	_check(ax >= 0.0, "%s: no avenue in the sweep's world" % _label)
	if ax < 0.0:
		_rig.depth_dolly = false
		return {}
	_pose(ax - 50.0, 40.0, ax + 50.0, 40.0)
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	_seed_rig()
	for _i in range(60):
		_tick_rig()
	var worst_c: float = 0.0
	var worst_in: int = 0
	for k in range(480):
		var z: float = -1012.0 * smoothstep(0.0, 360.0, float(k))
		A.z = z
		B.z = z
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if k >= 400:
			var mid: Vector2 = cur.screen_pos(0, ax, 40.0 + CamParams.CHEST, z)
			worst_c = maxf(worst_c, absf(mid.x - vw * 0.5) / vw)
			if WorldLanes.avenueAt(_S, cur.cam_x[0], 37.5) < 0:
				worst_in += 1
	_check(worst_c <= 0.12, "%s: the pair's midpoint was %.3f of the width from the middle of the frame (want 0.12 at most)" % [_label, worst_c])
	_check(worst_in == 0, "%s: the camera's x was outside the avenue on %d ticks" % [_label, worst_in])
	stats["dolly crossing"] = "midpoint %.3f of the width from the centre, camera outside the avenue on %d ticks, mode %s" % [worst_c, worst_in, _rig.current().mode]
	_rig.depth_dolly = false
	return {}


## B is launched across a street (12 bh a second in depth, 3,000 units a second along): the focus is never more than DOLLY_LAG
## from him, he is never behind the lens, and never under 70% of his size.
func _dolly_launch() -> Dictionary:
	_rig.depth_dolly = true
	var ax: float = 70000.0
	_pose(ax, 40.0, ax + 110.0, 40.0)
	_seed_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	for _i in range(120):
		_tick_rig()
	A.z = -1012.0
	B.z = -1012.0
	for _i in range(200):
		_tick_rig()
	B.state = "launched"
	var min_size: float = 1.0e9
	var worst_lag: float = 0.0
	var behind: int = 0
	for k in range(160):
		B.x = SimWrap.wrap(B.x + 50.0)
		B.z = maxf(-1012.0 - 15.0 * float(k), -2212.0)
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var p: int = 1 if cur.shows(1) else 0
		# (in the one view the focus is the pair's mean: B is half the pair's depth apart from it at least)
		var allowed: float = CamParams.DOLLY_LAG + (absf(A.z - B.z) * 0.5 if cur.sep < 0.999 else 0.0)
		worst_lag = maxf(worst_lag, absf(B.z - cur.focus_z[p]) - (allowed - CamParams.DOLLY_LAG))
		min_size = minf(min_size, _size_ratio(cur, p, B))
		if CamParams.K_FACTOR * vh / cur.cam_z[p] - (B.z - cur.focus_z[p]) < 100.0:
			behind += 1
	B.state = "down"
	B.vx = 0.0
	_check(worst_lag <= CamParams.DOLLY_LAG + 1.0, "%s: the focus was %.0f units from him (bound %.0f)" % [_label, worst_lag, CamParams.DOLLY_LAG])
	_check(behind == 0, "%s: he was behind the lens for %d ticks" % [_label, behind])
	_check(min_size >= 0.7, "%s: he was drawn at %.2f of his plane size (want 0.7 or more)" % [_label, min_size])
	stats["dolly launch"] = "focus at most %.0f units from him, smallest %.2f, behind the lens %d ticks" % [worst_lag, min_size, behind]
	_rig.depth_dolly = false
	return {}


## A brunt: B is launched toward a building 6,000 units away in the row at depth z, its z eases there, it hits (a
## building_hit event) and eases back. The camera has to keep B on screen at a readable size the whole way.
func _depth(zrow: float, gap: float, pitch: float = 0.0) -> Dictionary:
	_rig.pitch_deg = pitch
	var ax: float = 70000.0
	_pose(ax, 40.0, ax + gap, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var ld := SimState.FxEvent.new()
	ld.type = "launch_depth"
	ld.victim = 1.0
	ld.owner = 0.0
	ld.x1 = B.x + 6000.0
	ld.y1 = 300.0
	ld.z = zrow
	ld.dur = 1.0
	var le := SimState.FxEvent.new()
	le.type = "launch"
	le.actor = 1.0
	B.state = "launched"
	B.vx = 5000.0
	var min_px: float = 1e9
	var max_off: float = 0.0
	var off_ticks: int = 0
	var off_run: int = 0
	var off_run_max: int = 0
	var total: int = 90
	for k in range(total):
		var t: float = float(k) * SplitRig.DT
		B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		B.y = 40.0 + 260.0 * smoothstep(0.0, 0.8, t)
		B.z = zrow * smoothstep(0.0, 0.7, t)
		var evs: Array = []
		if k == 0:
			evs = [le, ld]
		if k == 60:
			var bh := SimState.FxEvent.new()
			bh.type = "building_hit"
			bh.victim = 1.0
			bh.link = 1
			evs = [bh]
		if k > 60:
			B.z = zrow * (1.0 - smoothstep(0.0, 0.3, t - 1.0))
		_tick_rig(evs)
		var cur: SplitFrame = _rig.current()
		# The pane that has B: his own while two panes or his expanded pane are up, else the one view (pane 0).
		var pi: int = 1 if cur.shows(1) else 0
		var p: Vector2 = cur.screen_pos(pi, B.x, B.y + CamParams.CHEST, B.z)
		var px: float = cur.apparent_height(pi, B.x, B.y, B.z)
		if cur.mode == "solo" or cur.mode == "split":
			min_px = minf(min_px, px)
			var off_now: float = maxf(maxf(-p.x, p.x - vw), maxf(-p.y, p.y - vh))
			max_off = maxf(max_off, off_now)
			if off_now > 0.0:
				off_ticks += 1
				off_run += 1
				off_run_max = maxi(off_run_max, off_run)
			else:
				off_run = 0
	B.state = "down"
	B.vx = 0.0
	B.z = 0.0
	for _i in range(300):
		_tick_rig()
	# The back row can reach about 25 px at the zoom cap (depth-and-chains.md); the others keep their 40 px or so.
	var want: float = 20.0 if zrow < -2000.0 else 28.0
	if pitch > 0.0:
		want *= 0.58   # a raised camera sees a deep standing fighter smaller (docs/camera/camera-v2.md section 8): 0.7 then, 0.6 with the budget's zoom-out, 0.58 since the camera is aimed for the zoom that is drawn (12.11 px became 11.92 in block row 2)
	_check(min_px >= want * vh / 720.0, "%s: the deep fighter shrank to %.1f px (want at least %.0f)" % [_label, min_px, want * vh / 720.0])
	# The travel budget: a brunt at 5,000 units a second in a foreground row is faster than the picture may change by, so he may
	# leave his pane's screen for the ticks it takes the pane to cut to him (TRAVEL_COOL), once; not for longer.
	var off_bound: int = int(CamParams.TRAVEL_WAIT * 60.0) + (28 if pitch > 0.0 else 16)
	if _rig.launch_hold:
		# a building launch at 5,000 units a second with the dolly off is judged by its speed (section 13): the frame is held for
		# the flight and he is brought back on landing, one cut: he is off the screen for the flight
		off_bound += 60
	_check(off_run_max <= off_bound, "%s: the deep fighter was off the screen for a run of %d ticks (bound %d; %.0f px at most)" % [_label, off_run_max, off_bound, max_off])
	stats["depth min px " + _label] = "%.1f px, worst off-screen %.0f px, %d ticks off in a run of at most %d" % [min_px, max_off, off_ticks, off_run_max]
	return {}


## The hybrid launch rule. humans = 1: the human is slot 0, who launches slot 1 (AI) 20,000 units away: the camera stays on
## the human, cuts to the impact for 0.5 s, then returns. humans = 2: both are human, so the split opens and a pane chases.
func _hybrid(humans: int, dist: float, follow: String = "hold") -> Dictionary:
	_rig.launch_follow = follow
	var ax: float = 70000.0
	_S.fighters[0].ai = null
	if humans >= 2:
		_S.fighters[1].ai = null
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var B = _S.fighters[1]
	var A = _S.fighters[0]
	B.state = "launched"
	var flight: float = 1.0
	B.vx = dist / flight
	var max_human_off: float = 0.0
	var holds: int = 0
	var cuts: int = 0
	var cut_visible: bool = true
	var saw_split: bool = false
	var v_vis: int = 0
	var h_vis: int = 0
	for k in range(60):
		B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		B.y = 40.0 + 200.0 * smoothstep(0.0, 0.7, float(k) * SplitRig.DT)
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if _rig.solo_kind == "hold":
			holds += 1
		if _rig.solo_kind == "cut":
			cuts += 1
			var pv: Vector2 = cur.screen_pos(1 if cur.shows(1) else 0, B.x, B.y + CamParams.CHEST, B.z)
			cut_visible = cut_visible and pv.x >= 0.0 and pv.x <= vw and pv.y >= 0.0 and pv.y <= vh
		if cur.mode == "split" or cur.mode == "opening":
			saw_split = true
		if bool(cur.hud_anchor(0, B.x, B.y, float(B.z))["visible"]) or bool(cur.hud_anchor(1, B.x, B.y, float(B.z))["visible"]):
			v_vis += 1
		if bool(cur.hud_anchor(0, A.x, A.y, float(A.z))["visible"]) or bool(cur.hud_anchor(1, A.x, A.y, float(A.z))["visible"]):
			h_vis += 1
		if _rig.solo_kind == "hold":
			var ph: Vector2 = cur.screen_pos(0, A.x, A.y + CamParams.CHEST, A.z)
			max_human_off = maxf(max_human_off, maxf(maxf(-ph.x, ph.x - vw), maxf(-ph.y, ph.y - vh)))
	B.state = "down"
	B.vx = 0.0
	var cut_frames: int = 0
	var end_modes: Array = []
	for _i in range(150):
		_tick_rig()
		if _rig.solo_kind == "cut":
			cuts += 1
		if _rig.current().cut:
			cut_frames += 1
	if humans == 1 and follow == "auto":
		# Orb's first playtest (2026-10-16): the computer a human launched stays in a pane for the whole flight, and so does the human
		_check(holds == 0 and cuts == 0, "%s: the camera held or cut instead of keeping the computer in view (holds %d cuts %d)" % [_label, holds, cuts])
		_check(saw_split, "%s: the computer was not given a pane" % _label)
		# (how long the computer stays in his pane is read from real launches, launch_probe.gd: this body is thrown at 8,000 units a second from rest)
		_check(h_vis >= 52, "%s: the human was in the picture %d of 60 ticks" % [_label, h_vis])
	elif humans == 1:
		_check(holds > 0, "%s: the camera never held on the attacker" % _label)
		_check(cuts > 0 and cuts <= int(CamParams.CUT_SHOT * 60.0) + 2, "%s: the impact cut lasted %d ticks (want about %d)" % [_label, cuts, int(CamParams.CUT_SHOT * 60.0)])
		_check(cut_visible, "%s: the victim was off screen during the impact cut" % _label)
		_check(max_human_off <= 0.0, "%s: the human fighter left the screen by %.0f px while the camera held on him" % [_label, max_human_off])
		_check(not saw_split, "%s: the split opened although the human was held on" % _label)
		_check(_rig.solo_kind == "", "%s: the shot did not end" % _label)
	else:
		_check(holds == 0 and cuts == 0, "%s: two humans got a hold or a cut (holds %d cuts %d)" % [_label, holds, cuts])
		_check(saw_split, "%s: the split did not open for the launch" % _label)
	stats["hybrid " + _label] = "holds %d, cut ticks %d, cut frames %d, human off %.0f px, split %s, victim in picture %d, human %d" % [holds, cuts, cut_frames, max_human_off, str(saw_split), v_vis, h_vis]
	return {}


## The human is launched: the chase, as before.
func _hybrid_chased() -> Dictionary:
	var ax: float = 70000.0
	_S.fighters[1].ai = null
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var B = _S.fighters[1]
	B.state = "launched"
	B.vx = 20000.0
	var chased: bool = false
	for k in range(60):
		B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		_tick_rig()
		if _rig.solo_kind == "launch" and _rig.solo_slot == 1:
			chased = true
	B.state = "down"
	B.vx = 0.0
	for _i in range(150):
		_tick_rig()
	_check(chased, "%s: the launched human was not chased" % _label)
	return {}


func _apparent_px(slot: int, fr: SplitFrame) -> float:
	var f = _S.fighters[slot]
	var pi: int = slot if fr.shows(slot) else 0
	return fr.apparent_height(pi, f.x, f.y, float(f.z))


func _shot_events(type: String, fields: Dictionary) -> SimState.FxEvent:
	var ev := SimState.FxEvent.new()
	ev.type = type
	for k in fields:
		ev.set(k, fields[k])
	return ev


## A finisher: cut to the loser and dolly in over the sim's lock.
func _shot_finisher() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 300.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var dur: float = 3.0
	_tick_rig([_shot_events("finisher_start", {"actor": 0.0, "target": 1.0, "dur": dur})])
	var cut_frames: int = 1 if _rig.current().cut else 0
	var first: float = _apparent_px(1, _rig.current())
	var last: float = first
	for k in range(int(dur * 60.0)):
		_tick_rig()
		if _rig.current().cut:
			cut_frames += 1
		last = _apparent_px(1, _rig.current())
	for _i in range(200):
		_tick_rig()
	_check(cut_frames == 1, "%s: %d cut frames at the start of a finisher (want one)" % [_label, cut_frames])
	_check(last > first * 1.2, "%s: no dolly: %.0f px to %.0f px" % [_label, first, last])
	_check(_rig.solo_kind == "", "%s: the shot did not end" % _label)
	stats["shot finisher sizes (px)"] = "%.0f to %.0f" % [first, last]
	return {}


## A crippling moment: a 0.8 s cut-in on the broken fighter, then back; further breaks inside the cooldown change nothing.
func _shot_cripple() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 500.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var cuts: int = 0
	_tick_rig([_shot_events("region_broken", {"actor": 1.0, "region": "arms"})])
	if _rig.current().cut:
		cuts += 1
	var overlay_ticks: int = 0
	for k in range(120):
		var evs: Array = []
		if k % 20 == 5:
			evs = [_shot_events("region_broken", {"actor": 0.0, "region": "legs"})]
		_tick_rig(evs)
		if _rig.current().cut:
			cuts += 1
		if _rig._ov_kind != "":
			overlay_ticks += 1
	_check(_rig.cut_ins == 1, "%s: %d cut-ins inside the cooldown (want one)" % [_label, _rig.cut_ins])
	_check(cuts == 2, "%s: %d cut frames (want two: in and out)" % [_label, cuts])
	_check(absi(overlay_ticks - int(CamParams.OV_CRIPPLE_DUR * 60.0)) <= 2, "%s: the cut-in lasted %d ticks" % [_label, overlay_ticks])
	# after the cooldown a second one is allowed, and the per-minute cap holds
	for _i in range(int(CamParams.OV_COOLDOWN * 60.0)):
		_tick_rig()
	_tick_rig([_shot_events("region_broken", {"actor": 1.0, "region": "head"})])
	_check(_rig.cut_ins == 2, "%s: no cut-in after the cooldown (%d)" % [_label, _rig.cut_ins])
	for _round in range(10):
		for _i in range(int(CamParams.OV_COOLDOWN * 60.0) + 60):
			_tick_rig()
		_tick_rig([_shot_events("region_broken", {"actor": 1.0, "region": "head"})])
	_check(_rig.cut_ins <= CamParams.OV_MAX_PER_MIN + 4, "%s: %d cut-ins in %.0f s" % [_label, _rig.cut_ins, _rig.time])
	return {}


## A building smash: the first hit on a building of size cuts to a wide view of the wall for the sim's hold and a beat.
func _shot_smash() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 500.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var cuts: int = 0
	var request_off: bool = false
	var hit := _shot_events("building_hit", {"victim": 1.0, "link": 1, "x": ax + 2500.0, "y": 300.0, "z": -600.0, "h": 1200.0})
	_tick_rig([hit])
	var overlay_ticks: int = 0
	var on_screen: bool = true
	for k in range(60):
		_tick_rig()
		if _rig.current().cut:
			cuts += 1
		if _rig._ov_kind != "":
			overlay_ticks += 1
			request_off = request_off or (not bool(_rig.current().cutaway[0]["request"]))
			var pt: Vector2 = _rig.current().screen_pos(0, ax + 2500.0, 300.0, -600.0)
			on_screen = on_screen and pt.x >= 0.0 and pt.x <= vw and pt.y >= 0.0 and pt.y <= vh
	_check(_rig.cut_ins == 1, "%s: %d cut-ins (want one)" % [_label, _rig.cut_ins])
	_check(absi(overlay_ticks - int(CamParams.OV_SMASH_DUR * 60.0)) <= 2, "%s: the cut-in lasted %d ticks" % [_label, overlay_ticks])
	_check(request_off, "%s: the cut-away stayed on during the smash cut (the wall should stay whole)" % _label)
	_check(on_screen, "%s: the wall was not in the cut-in" % _label)
	_check(cuts >= 1, "%s: no cut frames" % _label)
	return {}


## A beam struggle opens with a push on the shared view.
func _shot_clash() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 1200.0, 40.0)
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var c := SimState.Clash.new()
	c.A = _S.fighters[0]
	c.D = _S.fighters[1]
	c.t0 = _S.T
	c.dur = 2.0
	_S.game.clash = c
	var zmax: float = z0
	for _i in range(120):
		_tick_rig()
		zmax = maxf(zmax, _rig.current().cam_z[0])
	_S.game.clash = null
	_check(zmax > z0 * 1.06, "%s: no push at the clash (z %.3f to %.3f)" % [_label, z0, zmax])
	return {}


func _panel_ground() -> void:
	var ax: float = 20000.0
	_pose(ax, 0.0, ax + 600.0, 0.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()


## A signature fires: a new beam in the state for the tick.
func _fire(slot: int) -> void:
	var b := SimState.Beam.new()
	b.A = _S.fighters[slot]
	_S.beams.append(b)
	_tick_rig([_shot_events("attack", {"actor": float(slot), "target": float(1 - slot), "kind": "sig"})])
	_S.beams.clear()


func _panel_now() -> Dictionary:
	return _rig.current().panel


## A signature's fire beat opens a strip for the subject: about 54 ticks, wiped open then shut, in the top band, with
## the subject's upper body inside it, and the main view exactly as it would have been without it.
func _panel_basic() -> Dictionary:
	var ticks: Array = []
	var cams: Array = []
	for with_panel in [false, true]:
		_panel_ground()
		var cz: Array = []
		var n: int = 0
		var opens: Array = []
		var body_ok: bool = true
		var cuts: int = 0
		for k in range(120):
			if k == 10:
				if with_panel:
					_fire(0)
				else:
					_tick_rig([_shot_events("decisive", {"winner": 0.0, "loser": 1.0, "kind": "launch"})])
			else:
				_tick_rig()
			var fr: SplitFrame = _rig.current()
			cz.append([fr.cam_x[0], fr.cam_y[0], fr.cam_z[0]])
			if not fr.panel.is_empty():
				n += 1
				opens.append(float(fr.panel["open"]))
				if cuts == 0 and fr.cut:
					cuts += 1
				var p: Dictionary = fr.panel
				if n == 25:
					var f = _S.fighters[int(p["slot"])]
					var ph: float = float(p["size"].y)
					var z: float = float(p["cam_z"])
					var sy_head: float = ph * CamParams.PLANE_Y - ((f.y + 75.0) - float(p["cam_y"])) * z
					var sy_chest: float = ph * CamParams.PLANE_Y - ((f.y + 32.0) - float(p["cam_y"])) * z
					var sx: float = (SimWrap.sdx(float(p["cam_x"]), f.x)) * z + float(p["size"].x) * 0.5
					body_ok = sy_head >= 0.0 and sy_chest <= ph and sx > 0.2 * float(p["size"].x) and sx < 0.8 * float(p["size"].x)
					_check(p["band"] == 0 and p["kind"] == "signature" and int(p["slot"]) == 0, "%s: panel %s" % [_label, str(p)])
		ticks.append(n)
		cams.append(cz)
		if with_panel:
			_check(absi(n - 54) <= 2, "%s: the strip lasted %d ticks (want 54)" % [_label, n])
			_check(body_ok, "%s: the subject's upper body is not in the strip" % _label)
			_check(float(opens[0]) < 0.5 and float(opens[opens.size() / 2]) > 0.99 and float(opens[-1]) < 0.5, "%s: the wipe is not open, full, shut: %s" % [_label, str([opens[0], opens[opens.size() / 2], opens[-1]])])
			_check(cuts == 0, "%s: the strip cut the main view" % _label)
	var same: bool = true
	for k in range(120):
		for q in range(3):
			if absf(float(cams[0][k][q]) - float(cams[1][k][q])) > 1e-9:
				same = false
	_check(same, "%s: the main view changed while the strip was up" % _label)
	return {}


## Earned hits share one strip per 12 s; peaks always play; a stronger strip replaces a running weaker one.
func _panel_ration() -> Dictionary:
	_panel_ground()
	var clash := {"winner": 0.0, "loser": 1.0, "kind": "clash"}
	_tick_rig([_shot_events("decisive", clash)])
	_check(_rig.panels == 1, "%s: the first earned panel did not play" % _label)
	for _i in range(5 * 60):
		_tick_rig()
	_tick_rig([_shot_events("decisive", clash)])
	_check(_rig.panels == 1 and _rig.panels_dropped == 1, "%s: a second earned panel inside 12 s played (%d)" % [_label, _rig.panels])
	for _i in range(8 * 60):
		_tick_rig()
	_tick_rig([_shot_events("decisive", clash)])
	_check(_rig.panels == 2, "%s: the earned panel 13 s later was refused (%d)" % [_label, _rig.panels])
	# peaks: a signature, then another a second later (the first is shut by then): both play, whatever the ration
	for _i in range(90):
		_tick_rig()
	_fire(1)
	_check(_rig.panels == 3, "%s: the signature panel was refused" % _label)
	for _i in range(60):
		_tick_rig()
	_fire(0)
	_check(_rig.panels == 4, "%s: the second signature panel was refused" % _label)
	# an earned hit during a strip is dropped; a KO replaces the running signature
	_tick_rig([_shot_events("decisive", clash)])
	_check(_rig.panels == 4, "%s: an earned panel replaced a running signature" % _label)
	_tick_rig([_shot_events("ko", {"winner": 1.0, "loser": 0.0})])
	_check(_rig.panels == 5 and _panel_now()["kind"] == "ko" and int(_panel_now()["slot"]) == 1, "%s: the KO did not replace the signature (%s)" % [_label, str(_panel_now())])
	_fire(0)
	_check(_panel_now()["kind"] == "ko", "%s: a signature replaced the running KO strip" % _label)
	return {}


## Slice 8's beam plays: the fire beat (cue beam_fire plus the beam) makes the attacker's panel; 20 ticks later the outcome
## arrives and the swat's or the split's new beams are the defender's play: still one panel for the signature, none for
## them. A walk and a wade add no beams.
func _panel_beam_plays() -> Dictionary:
	for play in ["swat", "split", "walk"]:
		_panel_ground()
		var before: int = _rig.panels
		var drop0: int = _rig.panels_dropped
		var b := SimState.Beam.new()
		b.A = _S.fighters[0]
		_S.beams.append(b)
		_tick_rig([_shot_events("attack", {"actor": 0.0, "target": 1.0, "kind": "sig"}), _shot_events("cue", {"actor": 0.0, "kind": "beam_fire"})])
		_check(_rig.panels == before + 1 and _panel_now()["kind"] == "signature" and int(_panel_now()["slot"]) == 0, "%s: the fire beat made no signature panel (%s)" % [_label, play])
		for _i in range(20):
			_tick_rig()
		# the beam reaches him: the outcome, the cue for the play, and the beams it adds
		var evs: Array = [_shot_events("beam_outcome", {"actor": 0.0, "target": 1.0, "kind": "DEFLECT"}), _shot_events("cue", {"actor": 1.0, "kind": "beam_" + play})]
		if play == "swat":
			var nb := SimState.Beam.new()
			nb.A = _S.fighters[1]
			_S.beams.append(nb)
		elif play == "split":
			for k in range(2):
				var sb := SimState.Beam.new()
				sb.A = _S.fighters[0]
				_S.beams.append(sb)
		_tick_rig(evs)
		for _i in range(40):
			_tick_rig()
		_check(_rig.panels == before + 1, "%s: the %s made %d panels (want the one for the signature)" % [_label, play, _rig.panels - before])
		_S.beams.clear()
		stats["panel beam play " + play] = "%d panel, %d refused" % [_rig.panels - before, _rig.panels_dropped - drop0]
	return {}


## A rush at the other fighter in a split (the sim's `rush` event: actor, target, arrival tick; the rusher moves in a straight
## line to the arrival point, a tenth of the way from where he is at each step). A long one (over 1.2 screens): the
## rusher's pane cuts ahead to the arrival point at once (one cut) and waits there; there is no slam door; the other
## fighter's incoming read gives the exact time to arrive; when the rusher arrives he is in his pane. A short one is
## followed as before.
func _rush_run(dist: float, ticks: int, reduced: bool, charge: bool = false) -> Dictionary:
	var ax: float = 20000.0
	var gap: float = maxf(dist, 6000.0)   # the pair starts far enough apart for a split
	_pose(ax, 0.0, ax + gap, 0.0)
	_rig.reduced_motion = reduced
	_seed_rig()
	for _i in range(300):
		_tick_rig()
	var long: bool = dist * 0.9 >= CamParams.RUSH_CUT_SCREENS * vw
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	# the rusher starts `dist` from the arrival point, which is 150 units short of B (a rush shorter than the gap to B
	# arrives that far short of him: a short rush from a split)
	var off: float = -150.0 if dist >= gap - 150.0 else -(gap - dist)
	A.x = SimWrap.wrap(B.x + off - dist)
	for _i in range(60):
		_tick_rig()
	var r := SimState.Rush.new()
	r.tgt = B
	r.off = off
	r.end = _S.T + float(ticks) * SplitRig.DT
	A.rush = r
	var end_tick: int = _S.tick + ticks
	var ev := _shot_events("rush", {"actor": 0.0, "target": 1.0, "n": end_tick})
	var cuts: Array = []
	var cam_move: float = 0.0
	var slam_seen: bool = false
	var eta_bad: int = 0
	var eta_seen: int = 0
	var first_eta: float = -1.0
	var off_after: int = 0
	var evs: Array = [ev]
	if charge:
		evs = [_shot_events("cue", {"kind": "charge_light", "actor": 0.0, "target": 1.0, "amount": 0.0, "n": ticks, "text": "charge"}), ev]
	for k in range(ticks + 60):
		# the sim's stepRush: a tenth of the way (k = dt / rem) toward the arrival point, then he is there
		if A.rush != null:
			var rem: float = r.end - _S.T
			var tx: float = B.x + r.off
			if rem <= SplitRig.DT * 1.0001:
				A.x = SimWrap.wrap(tx)
				A.rush = null
			else:
				A.x = SimWrap.wrap(A.x + SimWrap.sdx(A.x, tx) * (SplitRig.DT / rem))
		var cam_before: float = _rig.current().cam_x[0]
		_tick_rig(evs)
		evs = []
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts.append(k)
		if cur.mode == "slam":
			slam_seen = true
		if A.rush != null and k > CamParams.RUSH_COMMIT_TICKS:
			cam_move = maxf(cam_move, absf(SimWrap.sdx(cam_before, cur.cam_x[0])))
		if A.rush != null and k >= 2:
			var inc: Dictionary = cur.incoming[1]
			if bool(inc["aimed"]):
				eta_seen += 1
				if first_eta < 0.0:
					first_eta = float(inc["eta"])
				var want: float = float(end_tick - _S.tick) / 60.0
				if absf(float(inc["eta"]) - want) > 2.5 / 60.0:
					eta_bad += 1
		if A.rush == null and k > ticks and k < ticks + 12 and not _on_screen(cur, 0):
			off_after += 1
	if long and not reduced:
		_check(cuts.size() == 1 and int(cuts[0]) >= CamParams.RUSH_COMMIT_TICKS - 1 and int(cuts[0]) <= CamParams.RUSH_COMMIT_TICKS + 1, "%s: cuts at %s (want one, %d ticks after the start)" % [_label, str(cuts), CamParams.RUSH_COMMIT_TICKS])
		# Not still to the unit: the zoom the first RUSH_COMMIT_TICKS ticks of following had begun (a rush at 18,000 units a second
		# zooms out) settles back over the next ticks, and the displayed camera moves with it by the anchor's offset.
		_check(cam_move < 16.0, "%s: the rusher's pane moved %.0f units a tick during the flight (it should wait at the arrival point)" % [_label, cam_move])
		_check(_rig.rush_cuts == 1, "%s: %d rush cuts" % [_label, _rig.rush_cuts])
		_check(not slam_seen, "%s: a slam door on a long rush" % _label)
		_check(off_after == 0, "%s: the rusher was off the screen for %d ticks after he arrived" % [_label, off_after])
	elif long and reduced:
		_check(cuts.size() == 1 and _rig.rush_cuts == 1, "%s: cuts %s (a dissolve in reduced motion)" % [_label, str(cuts)])
	else:
		_check(_rig.rush_cuts == 0, "%s: a short rush made a cut ahead" % _label)
	_check(eta_seen >= ticks - 4 and eta_bad == 0, "%s: the incoming read was right on %d of %d ticks (%d wrong), first eta %.2f s (want %.2f)" % [_label, eta_seen - eta_bad, ticks, eta_bad, first_eta, float(ticks) / 60.0])
	stats["rush " + _label] = "cuts %s, pane moved at most %.1f u a tick, slam %s, incoming read right %d/%d, first eta %.2f s" % [str(cuts), cam_move, str(slam_seen), eta_seen - eta_bad, eta_seen, first_eta]
	_rig.reduced_motion = false
	return {}


## A lunge that goes out and comes back inside a second (Encounter's cue: lunge_light with the wind-up in `amount` and the
## move in `n`, then the lunger zips to 2.5 body heights from the rival and back). With the hold (the cue seen): no cut, no
## layout change, the zoom and the focus barely move, he is back where his pane had him, and the rival's incoming read
## counts down from the cue. Without it (the cue withheld) the numbers are only recorded. `split`: a pair 6,000 apart
## (a real lunge is a mid-band move, so this is the artificial case that tests the pane's hold); `pitch` raises the camera.
func _lunge_run(split: bool, pitch: float, hold: bool, one_way: bool = false) -> Dictionary:
	var ax: float = 20000.0
	var gap: float = 6000.0 if split else 700.0
	_pose(ax, 40.0, ax + gap, 40.0)
	_rig.pitch_deg = pitch
	_seed_rig()
	for _i in range(300):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var home: float = A.x
	var out_dist: float = 750.0 if split else gap - 187.5   # the longest a mid-band lunge goes out is 12.5 bh less 2.5
	var wind: int = 6
	var mv: int = 15
	var cur0: SplitFrame = _rig.current()
	var mode0: String = cur0.mode
	var z0: float = cur0.cam_z[0]
	var cx0: float = cur0.cam_x[0]
	var cy0: float = cur0.cam_y[0]
	var s0: Vector2 = cur0.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
	var strike_tick: int = _S.tick + wind + mv
	var cuts: int = 0
	var mode_changes: int = 0
	var dz: float = 0.0
	var dcx: float = 0.0
	var off_ticks: int = 0
	var aimed_ticks: int = 0
	var eta_bad: int = 0
	var late_active: int = 0
	var wind_changes: int = 0
	var off_after_strike: int = 0
	var evs: Array = [_shot_events("rush", {"actor": 0.0, "target": 1.0, "n": strike_tick})]
	if hold:
		evs.append(_shot_events("cue", {"kind": "lunge_light" if one_way else "zip_light", "actor": 0.0, "target": 1.0, "amount": float(wind), "n": mv, "dur": float(wind + 2 * mv + 20), "text": "lunge" if one_way else "zip"}))
	for k in range(200):
		var x: float = home
		if k >= wind and k < wind + mv:
			x = home + out_dist * smoothstep(0.0, 1.0, float(k - wind + 1) / float(mv))
		elif k >= wind + mv and k < wind + mv + 4:
			x = home + out_dist
		elif k >= wind + mv + 4 and k < wind + 2 * mv + 4 and not one_way:
			x = home + out_dist * (1.0 - smoothstep(0.0, 1.0, float(k - wind - mv - 3) / float(mv)))
		elif one_way and k >= wind + mv:
			x = home + out_dist   # B0's lunge ends 2.5 body heights from the rival and stays
		A.x = SimWrap.wrap(x)
		# the sim's rush on the lunger while he moves (set once he moves; the wind-up has none)
		if k == wind and hold:
			var lr := SimState.Rush.new()
			lr.tgt = B
			lr.off = -187.5
			lr.end = _S.T + float(mv) * SplitRig.DT
			A.rush = lr
		elif k == wind + mv:
			A.rush = null
		_tick_rig(evs)
		evs = []
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts += 1
		if k <= wind and cur.mode != mode0:
			wind_changes += 1
		if one_way and k >= wind + mv and k < wind + mv + 60 and not _on_screen(cur, 0):
			off_after_strike += 1
		if k < wind + 2 * mv + 4 + 24:
			if cur.mode != mode0:
				mode_changes += 1
			dz = maxf(dz, absf(log(cur.cam_z[0]) - log(z0)))
			dcx = maxf(dcx, absf(SimWrap.sdx(cx0, cur.cam_x[0])) * cur.cam_z[0] / vw)
			if not _on_screen(cur, 0):
				off_ticks += 1
		var inc: Dictionary = cur.incoming[1]
		if k < wind + mv - 1:
			if bool(inc["aimed"]):
				aimed_ticks += 1
				var want: float = float(strike_tick - _S.tick) / 60.0
				if absf(float(inc["eta"]) - want) > 2.5 / 60.0:
					eta_bad += 1
		elif k > wind + mv + 8 and k < wind + mv + 40 and bool(inc["active"]):
			late_active += 1
	var cur1: SplitFrame = _rig.current()
	var s1: Vector2 = cur1.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
	var back_px: float = (s1 - s0).length()
	if hold and one_way:
		# Not held (followed as any move): no cut, no layout change while he winds up, on his pane from the strike on, and
		# the rival's read counts down from the cue.
		_check(cuts == 0, "%s: %d cuts during a one-way lunge" % [_label, cuts])
		_check(wind_changes == 0 or pitch != 0.0, "%s: the layout changed during the wind-up" % _label)   # (the 49 degree pose cycles by itself)
		_check(off_after_strike == 0, "%s: he was off his pane for %d ticks after the strike" % [_label, off_after_strike])
		_check(aimed_ticks >= wind + mv - 4 and eta_bad == 0, "%s: the incoming read was aimed on %d ticks and wrong on %d" % [_label, aimed_ticks, eta_bad])
		_check(_rig.lunge_holds == 0 and _rig.rush_cuts == 0, "%s: %d holds, %d cut-aheads (a one-way lunge is not held)" % [_label, _rig.lunge_holds, _rig.rush_cuts])
	elif hold:
		var tol_z: float = 0.02 if split else 0.04
		var tol_c: float = 0.05 if split else 0.13
		_check(cuts == 0, "%s: %d cuts during a lunge" % [_label, cuts])
		_check(mode_changes == 0, "%s: the layout changed %d ticks during a lunge" % [_label, mode_changes])
		_check(dz <= tol_z, "%s: the zoom moved %.3f (ln) during a lunge (want at most %.2f)" % [_label, dz, tol_z])
		_check(dcx <= tol_c, "%s: the camera moved %.3f of the width during a lunge (want at most %.2f)" % [_label, dcx, tol_c])
		_check(back_px <= 5.0, "%s: he is %.1f px from where he started when the lunge is over" % [_label, back_px])
		_check(aimed_ticks >= wind + mv - 4 and eta_bad == 0, "%s: the incoming read was aimed on %d ticks and wrong on %d" % [_label, aimed_ticks, eta_bad])
		_check(late_active == 0, "%s: the incoming read stayed on for %d ticks after the strike" % [_label, late_active])
		_check(_rig.lunge_holds == 1 and _rig.rush_cuts == 0, "%s: %d holds, %d cut-aheads" % [_label, _rig.lunge_holds, _rig.rush_cuts])
	stats["lunge " + _label] = "holds %d, cuts %d, layout changed on %d ticks, zoom moved %.3f, camera moved %.3f of the width, off its pane %d ticks, back within %.1f px, aimed %d ticks (wrong %d)" % [_rig.lunge_holds, cuts, mode_changes, dz, dcx, off_ticks, back_px, aimed_ticks, eta_bad]
	_rig.pitch_deg = 0.0
	return {}


## A zip as Encounter's Z1 sends it (docs/camera/zip-framing.md): the cue zip_light at the tell (actor, target, amount the tell,
## n the way in, dur the whole zip, x and y the ticks in reach), the zipper still through the tell, a way in (a rush at the
## rival, 2.5 body heights short), the blow after the reach ticks (cue zip_out: text the exit, x and y the exit point, n the
## way out) and the way out along the bowed path, then zip_end. `pending`: the pair has been far apart (two panes) and is
## brought together, so the zip starts in a split whose merge is still pending (the failure on Z1). Checks: no cut; the
## zipper on the screen on every tick of the zip (Legal's floor: the way in and out are seen); when held, no layout change,
## the zoom nearly still, and for `home` he is back where he began; no arc cropped.
func _zip_run(pending: bool, pitch: float, exit: String, pas: String, end_text: String, seam: bool) -> Dictionary:
	var ax: float = SimConst.W - 300.0 if seam else 20000.0
	var gap: float = 6000.0 if pending else 700.0
	var y0: float = 300.0 if pas == "under" else 40.0
	_pose(ax, y0, ax + gap, y0)
	_rig.pitch_deg = pitch
	_seed_rig()
	for _i in range(300):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	if pending:
		# the pair comes together over 1.5 s (a knock-back's aftermath) and the zip starts as the merge is pending
		var b0: float = B.x
		var tgt: float = SimWrap.wrap(A.x + 700.0)
		for q in range(90):
			B.x = SimWrap.wrap(b0 + SimWrap.sdx(b0, tgt) * smoothstep(0.0, 1.0, float(q + 1) / 90.0))
			_tick_rig()
	var home: float = A.x
	var side: float = SimMathx.jsign(SimWrap.sdx(A.x, B.x))
	var arrive: float = SimWrap.wrap(B.x - side * 187.5)
	var d0: float = absf(SimWrap.sdx(A.x, B.x))
	var ex: float = home
	var ey: float = y0
	if exit == "far":
		ex = SimWrap.wrap(B.x + side * d0)
	elif exit == "point":
		ex = SimWrap.wrap(B.x - side * 900.0)   # up to 12.5 body heights (937 units) from the rival
		ey = y0 + 250.0
	var tell: int = 6
	var tin: int = 8
	var rb: int = 4
	var ra: int = 6
	var tout: int = 10
	var bow: float = 150.0 if pas != "" else 0.0
	var sgn: float = 1.0 if pas != "under" else -1.0
	var total: int = tell + tin + rb + ra + tout
	var cur0: SplitFrame = _rig.current()
	var mode0: String = cur0.mode
	var z0: float = cur0.cam_z[0]
	var s0: Vector2 = cur0.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
	var cuts: int = 0
	var tcuts0: int = _rig.travel_cuts
	var mode_changes: int = 0
	var dz: float = 0.0
	var off_zipper: int = 0
	var jerk: float = 0.0
	var vel_prev: float = 0.0
	var cam_prev: float = _rig.current().cam_x[0]
	var top_margin: float = 1.0e9
	var low_margin: float = 1.0e9
	var evs: Array = [_shot_events("cue", {"kind": "zip_light", "actor": 0.0, "target": 1.0, "amount": float(tell), "n": tin, "dur": float(total), "x": float(rb), "y": float(ra), "text": "zip"}),
		_shot_events("rush", {"actor": 0.0, "target": 1.0, "n": _S.tick + tell + tin})]
	var blow_k: int = tell + tin + rb
	var stop_k: int = 9999
	if end_text != "done":
		stop_k = blow_k - 2 if end_text != "outrun" else tell + 3
	for k in range(total + 90):
		var x: float = home
		var y: float = y0
		if k >= stop_k:
			x = A.x
			y = A.y
			if end_text == "shot" and k > stop_k:
				A.state = "dropped" if k < stop_k + 24 else "free"
				y = maxf(WorldTerrain.groundY(_S, A.x), A.y - 30.0)
		elif k < tell:
			pass
		elif k < tell + tin:
			var u: float = smoothstep(0.0, 1.0, float(k - tell + 1) / float(tin))
			x = SimWrap.wrap(home + SimWrap.sdx(home, arrive) * u)
		elif k < blow_k + ra:
			x = arrive
		elif k < total:
			var u2: float = smoothstep(0.0, 1.0, float(k - (blow_k + ra) + 1) / float(tout))
			x = SimWrap.wrap(arrive + SimWrap.sdx(arrive, ex) * u2)
			y = y0 + (ey - y0) * u2 + bow * 4.0 * u2 * (1.0 - u2) * sgn
		else:
			x = ex
			y = ey
		if k < stop_k:
			A.x = x
			A.y = y
		else:
			A.y = y
		# the sim's rush on the way in
		if k == tell:
			var rr := SimState.Rush.new()
			rr.tgt = B
			rr.off = -side * 187.5
			rr.end = _S.T + float(tin) * SplitRig.DT
			A.rush = rr
		elif k == tell + tin:
			A.rush = null
		if k == blow_k and stop_k > blow_k:
			evs.append(_shot_events("cue", {"kind": "zip_out", "text": exit, "actor": 0.0, "target": 1.0, "x": ex, "y": ey, "n": tout, "amount": float(rb), "dur": float(ra)}))
		if k == total and stop_k > total:
			evs.append(_shot_events("cue", {"kind": "zip_end", "text": end_text, "actor": 0.0, "target": 1.0}))
		if k == stop_k:
			evs.append(_shot_events("cue", {"kind": "zip_end", "text": end_text, "actor": 0.0, "target": 1.0}))
			if end_text == "shot":
				evs.append(_shot_events("drop_start", {"actor": 0.0, "dur": 0.4}))
		var sig0: int = _rig.sigma_shown
		_tick_rig(evs)
		evs = []
		var cur: SplitFrame = _rig.current()
		# (a zipper crossing the rival flips the order of the two: the rig flags that as a cut in the one view, where
		# nothing is drawn from the sides; it is not a cut the player sees)
		if cur.cut and _rig.sigma_shown == sig0:
			cuts += 1
		var vel_now: float = SimWrap.sdx(cam_prev, cur.cam_x[0]) * cur.cam_z[0] / vw
		cam_prev = cur.cam_x[0]
		if k < total + 30 and not cur.cut:
			jerk = maxf(jerk, absf(vel_now - vel_prev))
		vel_prev = vel_now
		if k < total + 30:
			if cur.mode != mode0 and not pending:
				mode_changes += 1
			dz = maxf(dz, absf(log(cur.cam_z[0]) - log(z0)))
			var pa: Vector2 = cur.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
			if cur.shows(1) and not cur.shows(0):
				pa = cur.screen_pos(1, A.x, A.y + CamParams.CHEST, float(A.z))
			if pa.x < 0.0 or pa.x > vw or pa.y < 0.0 or pa.y > vh:
				off_zipper += 1
			top_margin = minf(top_margin, pa.y / vh)
			low_margin = minf(low_margin, (vh - pa.y) / vh)
	var cur1: SplitFrame = _rig.current()
	var s1: Vector2 = cur1.screen_pos(0, A.x, A.y + CamParams.CHEST, float(A.z))
	# A cut the travel budget made (a layout change at 49 degrees, a pane that cannot catch its camera up inside the budget) is the
	# budget's declared fallback; any other cut in a zip is a flicker.
	var budget_cuts: int = _rig.travel_cuts - tcuts0
	_check(cuts <= budget_cuts, "%s: %d cuts during a zip (%d of them the travel budget's)" % [_label, cuts, budget_cuts])
	_check(off_zipper == 0, "%s: the zipper was off the screen for %d ticks (Legal's floor: his way in and way out are seen)" % [_label, off_zipper])
	# (at 49 degrees the test pose with a pair 700 apart cycles split and merge by itself, before any zip: only the cut and the
	# zipper's place are asserted there)
	if not pending and pitch == 0.0:
		_check(_rig.lunge_holds == 1, "%s: %d holds" % [_label, _rig.lunge_holds])
		_check(jerk <= 0.05, "%s: the camera's velocity changed by %.3f of the width in a tick (a whip)" % [_label, jerk])
		if end_text == "done":
			_check(mode_changes == 0, "%s: the layout changed on %d ticks of a held zip" % [_label, mode_changes])
			# the frame is widened once, at the blow, to the whole way out: a far-side exit (887 units from the near side of the
			# rival to the far end, against 700) is a fifth of a log unit, a point at 12.5 body heights and above is more
			_check(dz <= (0.06 if exit == "home" else (0.3 if exit == "far" else 0.45)), "%s: the zoom moved %.3f (ln) during a held zip" % [_label, dz])
			if exit == "home":
				_check((s1 - s0).length() <= 6.0, "%s: he is %.1f px from where he began" % [_label, (s1 - s0).length()])
			if pas != "":
				_check(top_margin >= 0.04 and low_margin >= 0.04, "%s: the bowed way out came within %.3f of the top and %.3f of the bottom" % [_label, top_margin, low_margin])
	elif pending:
		_check(_rig.lunge_holds == 0, "%s: a hold in a split (%d)" % [_label, _rig.lunge_holds])
	stats["zip " + _label] = "holds %d, cuts %d, layout changed on %d ticks, zoom moved %.3f, camera jerk %.3f of the width, zipper off %d, margins top %.3f low %.3f" % [_rig.lunge_holds, cuts, mode_changes, dz, jerk, off_zipper, top_margin, low_margin]
	_rig.pitch_deg = 0.0
	return {}


## A brawling pair drifting (Encounter's C1: the sticks move the brawl's centre, at most 0.3 body heights a tick, the speed eased
## over 8 ticks), forward, braking, reversing, across the world's seam, with one tick on which a strike places its attacker and
## the pair's middle jumps a body height. The rig reads the centre through `brawl_read` (DirBrawl.centre's dictionary). Checks:
## both fighters on the screen on every tick; no cut and no layout change; the camera's velocity never changing by more than
## 0.05 of the width in a tick. `centred` false is the record of the same drift with the camera on the fighters' midpoint.
func _brawl_drift(seam: bool, centred: bool) -> Dictionary:
	var c0: float = SimConst.W - 700.0 if seam else 20000.0
	_pose(c0 - 60.0, 40.0, c0 + 60.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var st: Dictionary = {"cx": c0, "v": 0.0}
	if centred:
		_rig.brawl_read = func(_S2): return {"x": float(st["cx"]), "y": 40.0, "vx": float(st["v"]) * 60.0, "vy": 0.0, "part": 0, "double": -1}
	var cur0: SplitFrame = _rig.current()
	var mode0: String = cur0.mode
	var cuts: int = 0
	var changes: int = 0
	var off: int = 0
	var jerk: float = 0.0
	var cam_prev: float = cur0.cam_x[0]
	var vel_prev: float = 0.0
	var top: float = 22.5
	var ramp: int = 8
	# the stick: push right 70 ticks, let go (8 to brake), 20 ticks still, push left 70, let go
	for k in range(260):
		var want: float = 0.0
		if k < 70:
			want = top
		elif k >= 98 and k < 168:
			want = -top
		var v: float = float(st["v"])
		v += clampf(want - v, -top / float(ramp), top / float(ramp))
		st["v"] = v
		st["cx"] = SimWrap.wrap(float(st["cx"]) + v)
		if k == 130:
			st["cx"] = SimWrap.wrap(float(st["cx"]) + 75.0)   # a strike places its attacker: the pair's middle jumps a body height
		A.x = SimWrap.wrap(float(st["cx"]) - 60.0)
		B.x = SimWrap.wrap(float(st["cx"]) + 60.0)
		A.vx = v * 60.0
		B.vx = v * 60.0
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts += 1
		if cur.mode != mode0:
			changes += 1
		if not (_on_screen(cur, 0) and _on_screen(cur, 1)):
			off += 1
		var vel_now: float = SimWrap.sdx(cam_prev, cur.cam_x[0]) * cur.cam_z[0] / vw
		cam_prev = cur.cam_x[0]
		if k > 0:
			jerk = maxf(jerk, absf(vel_now - vel_prev))
		vel_prev = vel_now
	if centred:
		_check(_rig.brawl_focus_ticks >= 250, "%s: the camera followed the brawl's centre on only %d ticks" % [_label, _rig.brawl_focus_ticks])
		_check(cuts == 0, "%s: %d cuts while a brawl drifted" % [_label, cuts])
		_check(changes == 0, "%s: the layout changed on %d ticks" % [_label, changes])
		_check(off == 0, "%s: a fighter was off the screen for %d ticks of the drift" % [_label, off])
		_check(jerk <= 0.05, "%s: the camera's velocity changed by %.3f of the width in a tick (a whip)" % [_label, jerk])
	stats["brawl " + _label] = "centred %s: cuts %d, layout changed %d ticks, off %d ticks, camera jerk %.3f of the width" % [str(centred), cuts, changes, off, jerk]
	_rig.brawl_read = Callable()
	return {}


## The even mash's double hit (Encounter's C1; Game Design's ruling, brawl-second-pass.md section 7): the cue comes 8 ticks before
## the blows land, then both fighters slide 6 body heights apart over 24 ticks. A close-up (the panel kind `double`) opens 6
## ticks before the contact, is fully open at it and shut after about 40 ticks; the main view starts pulling back at the
## contact (not before), takes no push, and both stay on the screen; the close-up is rationed: the first of a match plays, one
## 20 s later does not, one 50 s after the first does.
func _double_hit_run() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 120.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var cx: float = ax + 60.0
	var plays: Array = []
	var off: int = 0
	var cuts: int = 0
	var z_contact: float = 0.0
	var z_after: float = 0.0
	var z_before_max: float = 0.0
	var z0: float = _rig.current().cam_z[0]
	var open_at_contact: float = 0.0
	var open_before: float = 1.0
	var closed_by: int = -1
	for rep_i in range(3):
		var wait_ticks: int = [0, 20 * 60, 30 * 60][rep_i]
		for _w in range(wait_ticks):
			_tick_rig()
		A.x = ax
		B.x = ax + 120.0
		z0 = _rig.current().cam_z[0]
		var panels0: int = _rig.double_panels
		var evs: Array = [_shot_events("cue", {"kind": "double_hit", "actor": 0.0, "target": 1.0, "text": "both", "k": 3.0, "amount": 8.0, "n": _S.tick + 8, "dur": 240.0, "x": cx, "y": 40.0})]
		var opened: bool = false
		for k in range(90):
			# the blows land at tick 8; then both slide 6 body heights from the centre over 24 ticks
			if k >= 8:
				var u: float = smoothstep(0.0, 1.0, float(k - 8 + 1) / 24.0)
				A.x = ax - 450.0 * u
				B.x = ax + 120.0 + 450.0 * u
			_tick_rig(evs)
			evs = []
			var cur: SplitFrame = _rig.current()
			if cur.cut:
				cuts += 1
			if not (_on_screen(cur, 0) and _on_screen(cur, 1)):
				off += 1
			if rep_i == 0:
				var op: float = float(cur.panel.get("open", 0.0)) if not cur.panel.is_empty() else 0.0
				if k == 8:
					open_at_contact = op
					z_contact = cur.cam_z[0]
				if k == 2:
					open_before = op   # 6 ticks before the contact it has only just begun (the wipe takes 5)
				if k == 32:
					z_after = cur.cam_z[0]
				if k < 8:
					z_before_max = maxf(z_before_max, absf(log(cur.cam_z[0]) - log(z0)))
				if closed_by < 0 and k > 12 and op <= 0.0:
					closed_by = k
		plays.append(_rig.double_panels - panels0)
	_check(int(plays[0]) == 1, "%s: the first double hit made %d close-ups (want 1)" % [_label, int(plays[0])])
	_check(int(plays[1]) == 0, "%s: a double hit 20 s later made %d close-ups (the ration is 45 s)" % [_label, int(plays[1])])
	_check(int(plays[2]) == 1, "%s: a double hit 50 s after the first made %d close-ups (want 1)" % [_label, int(plays[2])])
	_check(open_at_contact >= 0.9, "%s: the close-up is open %.2f at the contact (want 0.9 or more)" % [_label, open_at_contact])
	_check(open_before < 0.9, "%s: the close-up was already open %.2f 6 ticks before the contact" % [_label, open_before])
	_check(closed_by >= 0 and closed_by <= 60, "%s: the close-up shut at tick %d (want within about 45 of the cue)" % [_label, closed_by])
	_check(z_before_max <= 0.03, "%s: the main view moved %.3f (ln) before the contact (it starts pulling back at the contact)" % [_label, z_before_max])
	_check(z_after < z_contact * 0.97, "%s: the main view did not pull back for the slides (%.3f to %.3f)" % [_label, z_contact, z_after])
	_check(off == 0, "%s: a fighter was off the screen for %d ticks of a double hit" % [_label, off])
	_check(cuts == 0, "%s: %d cuts during a double hit" % [_label, cuts])
	stats["double hit result"] = "close-ups %s, open at the contact %.2f, shut by tick %d, main zoom %.3f at the contact to %.3f 24 ticks later, off %d, cuts %d" % [str(plays), open_at_contact, closed_by, z_contact, z_after, off, cuts]
	return {}


## A fighter escapes at spd units a second while the other gives chase at 3,500, as shipped (the travel budget off, whatever
## --budget says; Camera, 2026-10-22): both are held in the picture that shows them, in the ordinary mode and under reduced
## flashing. A fighter outside the picture for more than ESCAPE_OFF ticks of the 3 s fails.
func _escape(spd: float, red: bool) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 200.0, ax + 400.0, 200.0)
	_rig.flash_reduced = red
	_rig.travel_budget = false   # the game ships with the budget off; the row tests what players get
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var off: Array = [0, 0]
	for k in range(180):
		B.x = SimWrap.wrap(B.x + spd / 60.0)
		B.vx = spd
		A.x = SimWrap.wrap(A.x + 3500.0 / 60.0)
		A.vx = 3500.0
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		for i in range(2):
			if not _on_screen(cur, i):
				off[i] += 1
	_check(off[1] <= ESCAPE_OFF, "%s: the escaper was outside the picture for %d ticks of 180" % [_label, off[1]])
	_check(off[0] <= ESCAPE_OFF, "%s: the chaser was outside the picture for %d ticks of 180" % [_label, off[0]])
	stats["escape " + _label] = "escaper off %d, chaser off %d, ends %s" % [off[1], off[0], _rig.current().mode]
	_rig.flash_reduced = false
	_rig.travel_budget = budget_on
	return {}


## The scroll governor (Tools' flash analyser, 2026-10-06: the collapse clip, a pursuit across a city at 6,000 units a second,
## 4.5 flashes in a second): a pair moving together across the world at `step` units a tick, 600 apart, in the one view. When it
## is fast the scenery must cross the screen no faster than SCROLL_MAX of the width a tick (SCROLL_MAX_REDUCED under reduced
## motion or reduced flashing), both stay on the screen and no smaller than the camera's floor; when it is slow the governor
## does nothing at all.
func _scroll_gov_run(step: float, reduced: bool, flash_red: bool) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_rig.reduced_motion = reduced
	_rig.flash_reduced = flash_red
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var worst: float = 0.0
	var scroll_err: float = 0.0
	var off: int = 0
	var zmin: float = 1.0e9
	var z_before: float = _rig.current().cam_z[0]
	var gov0: int = _rig.scroll_gov_ticks
	var cam_prev: float = _rig.current().cam_x[0]
	var jerk: float = 0.0
	var vel_prev: float = 0.0
	var cut_prev: bool = false
	for k in range(200):
		A.x = SimWrap.wrap(A.x + step)
		B.x = SimWrap.wrap(B.x + step)
		A.vx = step * 60.0
		B.vx = step * 60.0
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		var vel: float = SimWrap.sdx(cam_prev, cur.cam_x[0]) * cur.cam_z[0] / vw
		cam_prev = cur.cam_x[0]
		if k >= 60 and not cur.cut:   # a cut (the travel budget's, for a fight it cannot follow) is one counted change, not a scroll
			scroll_err = maxf(scroll_err, absf(float(cur.scroll[0]) - absf(vel) * 1024.0))
			worst = maxf(worst, absf(vel))
			zmin = minf(zmin, cur.cam_z[0])
			if not (_on_screen(cur, 0) and _on_screen(cur, 1)):
				off += 1
		if k >= 1 and not cur.cut and not cut_prev:
			jerk = maxf(jerk, absf(vel - vel_prev))
		vel_prev = vel
		cut_prev = cur.cut
	var z_after: float = _rig.current().cam_z[0]
	var lim: float = CamParams.SCROLL_MAX_REDUCED if (reduced or flash_red) else CamParams.SCROLL_MAX
	var floor_z: float = CamParams.R_FLOOR * vh / CamParams.BODY_H
	if step >= 50.0:
		_check(worst <= lim * 1.15, "%s: the scenery crossed %.3f of the width a tick (the limit is %.3f)" % [_label, worst, lim])
		_check(_rig.scroll_gov_ticks > gov0, "%s: the governor never held the zoom back" % _label)
		_check(zmin >= floor_z - 0.001, "%s: the zoom fell to %.3f (floor %.3f)" % [_label, zmin, floor_z])
	else:
		_check(_rig.scroll_gov_ticks == gov0, "%s: the governor held the zoom back at a slow drift (%d ticks)" % [_label, _rig.scroll_gov_ticks - gov0])
	# Under reduced flashing the budget is 0.03: a pursuit at the zoom floor is faster than that, and the pane waits it out
	# (at most TRAVEL_COOL seconds a cut) with the HUD's edge arrow; at the normal budget he stays on the screen after the start.
	var off_ok: int = int((CamParams.TRAVEL_WAIT + 1.6) * 60.0) if (reduced or flash_red) else int((CamParams.TRAVEL_WAIT + 0.7) * 60.0)
	_check(off <= off_ok, "%s: a fighter was off the screen for %d ticks (bound %d)" % [_label, off, off_ok])
	_check(jerk <= 0.05, "%s: the camera's velocity changed by %.3f of the width in a tick" % [_label, jerk])
	_check(scroll_err <= 6.0, "%s: the frame's scroll was %.1f px a tick off the measured one" % [_label, scroll_err])
	stats["scroll governor " + _label] = "step %.0f u/tick: scenery %.3f of the width a tick at most, zoom %.2f to %.2f (smallest %.2f, floor %.2f), jerk %.3f, off %d" % [step, worst, z_before, z_after, zmin, floor_z, jerk, off]
	_rig.reduced_motion = false
	_rig.flash_reduced = false
	return {}


## Without a rush: the other fighter closing fast (5,000 units a second) from off the pane gets an incoming read with the
## time to arrive from the distance and the rate; one that is not closing, or is on the pane, does not.
func _incoming_closing() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 0.0, ax + 9000.0, 0.0)
	_seed_rig()
	for _i in range(300):
		_tick_rig()
	var quiet: Dictionary = _rig.current().incoming[1]
	_check(not bool(quiet["active"]), "%s: a read with nothing closing" % _label)
	var A = _S.fighters[0]
	var active_ticks: int = 0
	var eta_ok: int = 0
	for k in range(90):
		A.x = SimWrap.wrap(A.x + 5000.0 / 60.0)
		_tick_rig()
		if k > 30:
			var inc: Dictionary = _rig.current().incoming[1]
			if bool(inc["active"]):
				active_ticks += 1
				var d: float = absf(SimWrap.sdx(A.x, _S.fighters[1].x))
				var want: float = maxf(0.0, d - 150.0) / 5000.0
				if absf(float(inc["eta"]) - want) < 0.25:
					eta_ok += 1
	_check(active_ticks > 30 and eta_ok > active_ticks * 0.8, "%s: the closing read was active on %d ticks and right on %d" % [_label, active_ticks, eta_ok])
	stats["incoming closing"] = "active %d ticks, eta within 0.25 s on %d" % [active_ticks, eta_ok]
	return {}


## A clash makes more beams after the outcome (the struggle's): none of them is another signature panel.
func _panel_clash_beams() -> Dictionary:
	_panel_ground()
	var before: int = _rig.panels
	_fire(0)
	_tick_rig([_shot_events("beam_outcome", {"actor": 0.0, "target": 1.0, "kind": "CLASH"})])
	for _i in range(90):
		_tick_rig()
	var nb := SimState.Beam.new()
	nb.A = _S.fighters[0]
	_S.beams.append(nb)
	_tick_rig()
	_S.beams.clear()
	_check(_rig.panels == before + 1, "%s: a beam later in a clash made another signature panel (%d)" % [_label, _rig.panels - before])
	return {}


## A signature's `beam_outcome` event and its beam in the same tick make one panel.
func _panel_dedupe() -> Dictionary:
	_panel_ground()
	var b := SimState.Beam.new()
	b.A = _S.fighters[0]
	_S.beams.append(b)
	_tick_rig([_shot_events("attack", {"actor": 0.0, "target": 1.0, "kind": "sig"}), _shot_events("beam_outcome", {"actor": 0.0, "target": 1.0, "kind": "HIT"})])
	_S.beams.clear()
	_check(_rig.panels == 1 and _rig.panels_dropped == 0, "%s: %d panels, %d refused" % [_label, _rig.panels, _rig.panels_dropped])
	_panel_ground()
	var before: int = _rig.panels
	_tick_rig([_shot_events("attack", {"actor": 1.0, "target": 0.0, "kind": "sig"}), _shot_events("beam_outcome", {"actor": 1.0, "target": 0.0, "kind": "HIT"})])
	_check(_rig.panels == before + 1 and int(_panel_now()["slot"]) == 1, "%s: the event alone made no panel" % _label)
	return {}


## A launch within 2 s of the launcher's own parry is a riposte (earned); otherwise it is no panel.
func _panel_riposte() -> Dictionary:
	_panel_ground()
	_tick_rig([_shot_events("launch", {"actor": 1.0, "target": 0.0, "amount": 800.0, "face": 1.0})])
	_check(_rig.panels == 0, "%s: a plain launch made a strip" % _label)
	for _i in range(180):
		_tick_rig()
	_tick_rig([_shot_events("parry", {"actor": 0.0, "target": 1.0})])
	for _i in range(40):
		_tick_rig()
	_tick_rig([_shot_events("launch", {"actor": 1.0, "target": 0.0, "amount": 800.0, "face": 1.0})])
	_check(_rig.panels == 1 and _panel_now()["kind"] == "riposte" and int(_panel_now()["slot"]) == 0, "%s: no riposte strip (%d, %s)" % [_label, _rig.panels, str(_panel_now())])
	for _i in range(15 * 60):
		_tick_rig()
	_tick_rig([_shot_events("parry", {"actor": 0.0, "target": 1.0})])
	for _i in range(3 * 60):
		_tick_rig()
	_tick_rig([_shot_events("launch", {"actor": 1.0, "target": 0.0, "amount": 800.0, "face": 1.0})])
	_check(_rig.panels == 1, "%s: a launch 3 s after the parry made a strip" % _label)
	return {}


## UI's floor decides the band: on the top where the strip fits under the HUD, else on the bottom.
func _panel_floor(frac: float, band: int) -> Dictionary:
	_panel_ground()
	_rig.panel_floor = frac * vh
	_fire(0)
	var p: Dictionary = _panel_now()
	_check(not p.is_empty() and int(p["band"]) == band, "%s: band %s (want %d)" % [_label, str(p.get("band", "none")), band])
	if not p.is_empty() and band == 0:
		var r: Rect2 = p["rect"]
		_check(r.position.y >= frac * vh - 0.5, "%s: the strip starts at %.0f, over the HUD (floor %.0f)" % [_label, r.position.y, frac * vh])
	_rig.panel_floor = 0.0
	return {}


## Still (reduced motion or the setting): the strip is open at once, with no push; off: nothing.
func _panel_modes() -> Dictionary:
	_panel_ground()
	_rig.reduced_motion = true
	_fire(0)
	var p: Dictionary = _panel_now()
	_check(not p.is_empty() and bool(p["still"]) and float(p["open"]) > 0.99, "%s: reduced motion did not give a still strip at once (%s)" % [_label, str(p)])
	var z0: float = float(p["cam_z"])
	for _i in range(30):
		_tick_rig()
	_check(absf(float(_panel_now()["cam_z"]) / z0 - 1.0) < 0.01, "%s: a still strip pushed" % _label)
	_rig.reduced_motion = false
	_panel_ground()
	var before: int = _rig.panels
	_rig.panel_mode = "off"
	_fire(0)
	_check(_rig.panels == before and _panel_now().is_empty(), "%s: a strip played with the setting off" % _label)
	_rig.panel_mode = "still"
	_fire(0)
	_check(_rig.panels == before + 1 and bool(_panel_now()["still"]), "%s: the still setting did not give a still strip" % _label)
	_rig.panel_mode = "full"
	return {}


## While Reduce flashing is on a signature strip does not open (its opening and closing are two whole-strip steps that bracket the beam's
## own in one second: docs/camera/panel-flash.md); a clash strip does; with the list emptied the setting alone decides; with the
## flag off nothing changes.
func _panel_reduced_flashing() -> Dictionary:
	var clash := {"winner": 0.0, "loser": 1.0, "kind": "clash"}
	var kept: Array = _rig.panel_flash_off.duplicate()
	_rig.panel_flash_off = ["signature"]   # the switch (off by default since 2026-10-19: the strips play as in d3f1ca0e)
	_panel_ground()
	_rig.flash_reduced = true
	var before: int = _rig.panels
	_fire(0)
	_check(_rig.panels == before and _panel_now().is_empty(), "%s: a signature strip opened under Reduce flashing" % _label)
	_tick_rig([_shot_events("decisive", clash)])
	_check(_rig.panels == before + 1 and _panel_now()["kind"] == "clash", "%s: a clash strip did not open under Reduce flashing (%s)" % [_label, str(_panel_now())])
	_rig.panel_flash_off = []
	_panel_ground()
	_rig.flash_reduced = true
	before = _rig.panels
	_fire(0)
	_check(_rig.panels == before + 1 and _panel_now()["kind"] == "signature", "%s: with the list emptied a signature strip did not open" % _label)
	_rig.panel_flash_off = ["signature"]
	_panel_ground()
	_rig.flash_reduced = false
	before = _rig.panels
	_fire(0)
	_check(_rig.panels == before + 1 and _panel_now()["kind"] == "signature", "%s: a signature strip did not open with Reduce flashing off" % _label)
	_rig.panel_flash_off = kept
	return {}


## The frame's reported anchor moves at most ANCHOR_REPORT_STEP of the width in a tick and reaches the true one (a launch that begins in
## the last tick of a closing hands the nominal anchor over at once: real match 3 at 49 degrees, t=287.90 after Encounter's window 1).
func _anchor_report() -> Dictionary:
	_panel_ground()
	var far := Vector2(100.0, 400.0)
	_rig._anchors_rep[1] = far
	_rig._anchors_rep_ok = true
	var lim: float = CamParams.ANCHOR_REPORT_STEP * vw + 0.5   # float32 vectors
	var prev: Vector2 = far
	var worst: float = 0.0
	var t_reach: int = -1
	for k in range(40):
		_tick_rig()
		var a: Vector2 = _rig.current().anchor[1]
		worst = maxf(worst, (a - prev).length())
		prev = a
		if t_reach < 0 and (a - Vector2(_rig._anchors[1])).length() < 0.5:
			t_reach = k
	_check(worst <= lim, "%s: the reported anchor moved %.1f px in a tick (limit %.1f)" % [_label, worst, lim])
	_check(t_reach >= 1 and t_reach < 12, "%s: the reported anchor reached the true one after %d ticks" % [_label, t_reach])
	return {}


## At a pose, the strip's band never covers a fighter; when both bands would, there is no strip.
func _panel_band_pose(dx: float, dy: float) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 0.0, ax + dx, dy)
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	_fire(0)
	var p: Dictionary = _panel_now()
	var bad: int = 0
	if not p.is_empty():
		var fr: SplitFrame = _rig.current()
		var r: Rect2 = p["rect"]
		for k in range(2):
			var f = _S.fighters[k]
			var pi: int = k if fr.shows(k) else 0
			var feet: Vector2 = fr.screen_pos(pi, f.x, f.y, float(f.z))
			var head: Vector2 = fr.screen_pos(pi, f.x, f.y + CamParams.BODY_H, float(f.z))
			if r.intersects(Rect2(feet.x - 6.0, minf(head.y, feet.y), 12.0, absf(feet.y - head.y))):
				bad += 1
	_check(bad == 0, "%s: the strip covered a fighter" % _label)
	stats["panel band %s" % _label] = "none" if p.is_empty() else ("top" if int(p["band"]) == 0 else "bottom")
	return {}


## The last stand's trigger (`last_stand_ready {actor, dur}`): live, so nothing pauses. One view: a 0.7 s cut-in on him (two
## cut frames), not rationed; a split: a push on his pane and no cut; reduced motion and over a sim-owned shot: nothing.
func _last_stand(mode: String) -> Dictionary:
	var ax: float = 20000.0
	var far: float = 6000.0 if mode == "split" else 600.0
	_pose(ax, 0.0, ax + far, 0.0)
	_rig.reduced_motion = mode == "reduced"
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var cuts: int = 0
	var ov_ticks: int = 0
	var zmax: float = z0
	if mode == "over a shot":
		_tick_rig([_shot_events("transform", {"actor": 1.0, "tier": 2.0, "source": "x", "dur": 3.0, "version": "full"})])
	var before: int = _rig.last_stand_shots
	_tick_rig([_shot_events("last_stand_ready", {"actor": 0.0, "dur": 20.0})])
	if _rig.current().cut:
		cuts += 1
	for k in range(150):
		_tick_rig()
		if _rig.current().cut:
			cuts += 1
		if _rig._ov_kind == "last_stand":
			ov_ticks += 1
		zmax = maxf(zmax, _rig.current().cam_z[0])
	match mode:
		"one view":
			_check(absi(ov_ticks - int(CamParams.LAST_STAND_DUR * 60.0)) <= 3 and cuts == 2, "%s: cut-in %d ticks, %d cut frames (want 42 and 2)" % [_label, ov_ticks, cuts])
			# a second one, for the other fighter, 2 s later: not rationed
			for _i in range(60):
				_tick_rig()
			_tick_rig([_shot_events("last_stand_ready", {"actor": 1.0, "dur": 20.0})])
			var again: int = 0
			for k in range(20):
				_tick_rig()
				if _rig._ov_kind == "last_stand":
					again += 1
			_check(again > 10, "%s: the second fighter's last stand got no cut-in" % _label)
		"split":
			_check(cuts == 0 and ov_ticks == 0 and zmax > z0 * 1.06, "%s: split: %d cuts, %d cut-in ticks, push %.3f" % [_label, cuts, ov_ticks, zmax / z0])
		"reduced":
			_check(_rig.last_stand_shots == before and ov_ticks == 0 and cuts == 0, "%s: a shot in reduced motion" % _label)
		"over a shot":
			_check(_rig.last_stand_shots == before and ov_ticks == 0, "%s: a last-stand shot over a transformation" % _label)
	stats["last stand " + mode] = "cut-in %d ticks, %d cut frames, push x%.3f" % [ov_ticks, cuts, zmax / z0]
	_rig.reduced_motion = false
	return {}


## The real sim's intro (setup "intro": true): the events as the sim sends them drive the shots.
func _intro_real() -> void:
	_begin("intro real")
	SimCore.newMatch(_S, 3, {"p1": true, "p2": true}, {"intro": true, "horde": false})
	_rig.reset(_S, vw, vh)
	_watch_first()
	_S.dt = SplitRig.DT
	var cuts: Array = []
	var seen: Dictionary = {}
	var off: int = 0
	var two_t: int = 0
	var two_off: int = 0
	var both_ok: bool = true
	var clock_t: int = -1
	for t in range(0, 340):
		SimCore.step(_S)
		var ev: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_S.out.feed.clear()
		for e in ev:
			var et: String = String(e.type)
			if et in ["intro_start", "entrance_fall", "entrance_land", "staredown_start", "clock_start"]:
				seen[et] = int(seen.get(et, 0)) + 1
				if et == "clock_start":
					clock_t = t
		_rig.step(_S, vw, vh, ev)
		_tick += 1
		_watch()
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts.append(t)
		if _rig._in_phase == "stare" and _rig.intro_active:
			two_t += 1
		else:
			two_t = 0
		if two_t >= 1 and two_t <= 30 and not (_on_screen(cur, 0) and _on_screen(cur, 1)):
			two_off += 1
		if _rig.solo_kind == "intro" and (_rig._in_phase == "fall" or _rig._in_phase == "land") and t > 0:
			if not _on_screen(cur, _rig.solo_slot):
				off += 1
		if clock_t >= 0 and t > clock_t + 20 and t < clock_t + 30:
			both_ok = both_ok and _on_screen(cur, 0) and _on_screen(cur, 1)
	var want: Array = [0, 36, 84, 114, 144, 239, 263, 287]
	var ok: bool = seen.get("intro_start", 0) == 1 and seen.get("entrance_fall", 0) == 2 and seen.get("entrance_land", 0) == 2 and seen.get("staredown_start", 0) == 1 and seen.get("clock_start", 0) == 1
	_check(ok, "intro real: events seen %s" % str(seen))
	var cuts_ok: bool = false
	if cuts.size() >= want.size():
		cuts_ok = true
		var head: Array = []
		for c in cuts:
			if int(c) < 300:
				head.append(c)
		cuts_ok = head.size() == want.size()
		if cuts_ok:
			for q in range(want.size()):
				cuts_ok = cuts_ok and absi(int(head[q]) - int(want[q])) <= 2
	_check(cuts_ok, "intro real: cuts %s (want about %s)" % [str(cuts), str(want)])
	_check(off == 0, "intro real: the faller was off the screen for %d ticks" % off)
	_check(two_off == 0, "intro real: a fighter was off the screen for %d ticks at the start of a two-shot" % two_off)
	_check(both_ok and absi(clock_t - 300) <= 1, "intro real: both fighters on the screen after the clock (clock at %d)" % clock_t)
	stats["intro real"] = "events %s, cuts %s, faller off %d ticks, two-shot starts off %d ticks" % [str(seen), str(cuts), off, two_off]
	SimCore.dispose(_S)
	_S = null


## Composed intros (docs/architecture/dynamic-intros.md): every template, either fighter first, the gap at its shortest,
## default and longest, played by the sim and framed two ways. Split view (the rig): while a shot has a subject he is on the
## screen and no smaller than the camera's floor, a two-shot has both, and both are there after the clock; and the frame
## says no divider (sep and fade at zero) so none is drawn. One view (the sim's camera, sim/core/view/camera.gd, which has
## carried Camera's block since 4bc9497): the subject is who is on stage, not who is held up in the sky before his fall:
## the one falling, else the ones that are down (docs/camera/split-screen.md section 22; before the block the camera lost
## its subject on 364 of these ticks and zoomed to 0.088).
func _intro_composed_all() -> void:
	var gaps: Dictionary = {"double_drop": [30, 48, 70], "latecomer": [100, 154, 200], "long_look": [48]}
	var tot: Dictionary = {"split_off": 0, "two_off": 0, "new_off": 0, "div": 0, "runs": 0}
	var zmin_new: float = 1.0e9
	for sc in gaps:
		for order in [0, 1]:
			for g in gaps[sc]:
				var r: Dictionary = _intro_composed(String(sc), int(order), int(g))
				for k in tot:
					tot[k] = int(tot[k]) + int(r.get(k, 0))
				zmin_new = minf(zmin_new, float(r["zmin_new"]))
	stats["intro composed"] = "%d intros: split view off-screen subject ticks %d (two-shot %d), divider ticks %d; one view off-screen subject ticks %d, smallest zoom %.3f (floor %.3f)" % [int(tot["runs"]), int(tot["split_off"]), int(tot["two_off"]), int(tot["div"]), int(tot["new_off"]), zmin_new, CamParams.R_FLOOR * vh / CamParams.BODY_H]


func _intro_composed(sc: String, order: int, gap: int) -> Dictionary:
	_begin("intro %s first %d gap %d" % [sc, order, gap])
	SimCore.newMatch(_S, 3, {"p1": true, "p2": true}, {"intro": {"play": true, "scenario": sc, "order": order, "gap": gap}, "horde": false})
	_rig.reset(_S, vw, vh)
	_watch_first()
	_S.dt = SplitRig.DT
	var clock: int = int(_S.intro.clock)
	var cam_new := SimCamera.new()
	var div_ticks: int = 0
	var floor_z: float = CamParams.R_FLOOR * vh / CamParams.BODY_H
	var split_off: int = 0
	var subj_ticks: int = 0
	var two_t: int = 0
	var two_off: int = 0
	var both_ok: bool = true
	var clock_t: int = -1
	var floor_bad: int = 0
	var new_off: int = 0
	var zmin_new: float = 1.0e9
	var key_prev: String = ""
	var since: int = 0
	for t in range(0, clock + 60):
		SimCore.step(_S)
		var ev: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_S.out.feed.clear()
		for e in ev:
			if String(e.type) == "clock_start":
				clock_t = t
		_rig.step(_S, vw, vh, ev)
		_tick += 1
		_watch()
		var cur: SplitFrame = _rig.current()
		# UI draws its divider when sep and fade are both over 0.01 (ui/widgets/ui_split.gd divider_active): not in an intro
		if _S.intro.left > 0 and cur.sep > 0.01 and cur.line_alpha > 0.01:
			div_ticks += 1
		if _rig.solo_kind == "intro" and t > 0:
			var sl: int = _rig.solo_slot
			subj_ticks += 1
			if not _on_screen(cur, sl):
				split_off += 1
			if _apparent_px(sl, cur) < CamParams.R_FLOOR * vh - 0.5:
				floor_bad += 1
		if _rig._in_phase == "stare" and _rig.intro_active:
			two_t += 1
		else:
			two_t = 0
		if two_t > 15 and not (_on_screen(cur, 0) and _on_screen(cur, 1)):
			two_off += 1
		if clock_t >= 0 and t > clock_t + 20 and t < clock_t + 30:
			both_ok = both_ok and _on_screen(cur, 0) and _on_screen(cur, 1)
		# the one view: the subjects are who is on stage
		cam_new.camStep(_S, SplitRig.DT, vw, vh)
		var held: Array = [false, false]
		var falling: int = -1
		for i in range(2):
			var f = _S.fighters[i]
			if f.state == "intro" or f.state == "waiting":
				var g0: float = WorldTerrain.groundY(_S, f.x)
				if f.y >= g0 + SimIntro.fallHeight - 1.0:
					held[i] = true
				elif f.y > g0 + 4.0:
					falling = i
		var subj: Array = []
		if falling >= 0:
			subj = [falling]
		else:
			for i in range(2):
				if not held[i]:
					subj.append(i)
		var key: String = str(subj) + (" falling" if falling >= 0 else "")
		since = since + 1 if key == key_prev else 0
		key_prev = key
		var need: int = 3 if falling >= 0 else 90   # a fall is followed rigidly; the other framings ease in
		if since >= need and _S.intro.left > 0:
			for si in subj:
				var f2 = _S.fighters[si]
				var dx: float = absf(SimWrap.sdx(cam_new.x, f2.x)) * cam_new.z
				var dy: float = absf((f2.y + CamParams.CHEST) - cam_new.y) * cam_new.z
				if dx > 0.46 * vw or dy > 0.46 * vh:
					new_off += 1
		if _S.intro.left > 0:
			zmin_new = minf(zmin_new, cam_new.z)
	_check(subj_ticks > 100, "%s: only %d ticks had a shot subject" % [_label, subj_ticks])
	_check(split_off == 0, "%s: the split view's subject was off the screen for %d ticks" % [_label, split_off])
	_check(floor_bad == 0, "%s: the split view's subject was under the size floor for %d ticks" % [_label, floor_bad])
	_check(two_off == 0, "%s: a fighter was off the screen for %d ticks of the two-shot" % [_label, two_off])
	_check(both_ok and absi(clock_t - clock) <= 1, "%s: both on the screen after the clock (clock at %d, want %d)" % [_label, clock_t, clock])
	_check(div_ticks == 0, "%s: the frame asked for a divider on %d intro ticks" % [_label, div_ticks])
	_check(new_off == 0, "%s: the one view lost its subject for %d ticks" % [_label, new_off])
	_check(zmin_new >= floor_z - 0.001, "%s: the one view zoomed to %.3f (floor %.3f)" % [_label, zmin_new, floor_z])
	SimCore.dispose(_S)
	_S = null
	return {"split_off": split_off, "two_off": two_off, "new_off": new_off, "div": div_ticks, "runs": 1, "zmin_new": zmin_new}


## A view whose size changes during an intro (a page that lays out late, a window dragged or a phone turned, a hidden pane
## shown): the size is 0, then small, then full, and drops to three quarters in the middle of each fall. A step with no view
## does nothing; any other size change resets the rig mid-intro and it works the shot out from the sim's state. The EP's
## capture of a black diagonal line across a falling shot was a reset like this one: the rig took the pair (one fighter held
## up 6,000 units) for far apart, opened a split and did not know an intro was running. Checks, every tick with a view:
## the frame asks for no divider and shows one pane while the intro runs, the subject of an intro shot is on the screen
## three ticks after the resize, nothing is NaN, and a few seconds into the match both are on the screen.
func _intro_resize_all() -> void:
	for cfg in [["double_drop", 0, 48], ["latecomer", 0, 154], ["latecomer", 1, 100], ["long_look", 1, 48]]:
		_intro_resize(String(cfg[0]), int(cfg[1]), int(cfg[2]))


func _intro_resize(sc: String, order: int, gap: int) -> void:
	_begin("intro resize %s first %d gap %d" % [sc, order, gap])
	WorldDefault.setForTest(String(WorldDefault.data().get("mode", "planet")), false)   # a plain match with an intro: it plays the data's default world (the planet since GW1b)
	SimCore.newMatch(_S, 3, {"p1": true, "p2": true}, {"intro": {"play": true, "scenario": sc, "order": order, "gap": gap}, "horde": false})
	WorldPin.arena()   # (the staged rows after it play the arena again)
	_rig.reset(_S, vw, vh)
	_watch_first()
	_S.dt = SplitRig.DT
	var clock: int = int(_S.intro.clock)
	var div_ticks: int = 0
	var two_pane: int = 0
	var off: int = 0
	var bad: int = 0
	var second_fall: int = -1
	var last_size: Vector2 = Vector2(vw, vh)
	var since_resize: int = 99
	var first_fall_seen: int = -1
	for t in range(0, clock + 240):
		SimCore.step(_S)
		var ev: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_S.out.feed.clear()
		for e in ev:
			if String(e.type) == "entrance_fall":
				if first_fall_seen < 0:
					first_fall_seen = t
				else:
					second_fall = t
		var sz: Vector2 = Vector2(vw, vh)
		if t < 6:
			sz = Vector2.ZERO
		elif t < 12:
			sz = Vector2(320.0, 180.0)
		elif first_fall_seen >= 0 and t >= first_fall_seen + 8 and t < first_fall_seen + 14:
			sz = Vector2(vw * 0.75, vh * 0.75)
		elif second_fall >= 0 and t >= second_fall + 4 and t < second_fall + 10:
			sz = Vector2(vw * 0.6, vh * 0.6)
		if sz != last_size:
			since_resize = 0
		else:
			since_resize += 1
		last_size = sz
		_rig.step(_S, sz.x, sz.y, ev)
		_tick += 1
		if sz.x < 2.0:
			continue
		var cur: SplitFrame = _rig.current()
		for i in range(2):
			for v in [cur.cam_x[i], cur.cam_y[i], cur.cam_z[i]]:
				if is_nan(v) or is_inf(v):
					bad += 1
		if _S.intro.left > 0:
			if cur.sep > 0.01 and cur.line_alpha > 0.01:
				div_ticks += 1
			if cur.shows(0) and cur.shows(1):
				two_pane += 1
			if _rig.solo_kind == "intro" and since_resize >= 3:
				var sl: int = _rig.solo_slot
				var pt: Vector2 = cur.screen_pos(0 if not cur.shows(sl) or sl == 0 else sl, _S.fighters[sl].x, _S.fighters[sl].y + CamParams.CHEST, float(_S.fighters[sl].z))
				if pt.x < 0.0 or pt.x > cur.vw or pt.y < 0.0 or pt.y > cur.vh:
					off += 1
	# The AI's matches differ with the sim: a few seconds in, a fighter may be flung (a launch shot follows him and the other
	# is off the screen on purpose, or a long rush's pane waits for him at the arrival point). The check is of the framing once the
	# fight is back: no launched body, no rush, no shot, then a second and a half for the camera to settle.
	var calm: int = 0
	var extra: int = 0
	while extra < 1200 and calm < 90:
		SimCore.step(_S)
		_S.out.feed.clear()
		var ev2: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_rig.step(_S, vw, vh, ev2)
		_tick += 1
		extra += 1
		if _rig.solo_kind == "" and _S.fighters[0].state != "launched" and _S.fighters[1].state != "launched" and _S.fighters[0].rush == null and _S.fighters[1].rush == null and _rig.current().e < 0.01:
			calm += 1
		else:
			calm = 0
	var fin: SplitFrame = _rig.current()
	var both: bool = true
	for i in range(2):
		var q: Vector2 = fin.screen_pos(0 if not fin.shows(i) or i == 0 else i, _S.fighters[i].x, _S.fighters[i].y + CamParams.CHEST, float(_S.fighters[i].z))
		both = both and q.x >= 0.0 and q.x <= fin.vw and q.y >= 0.0 and q.y <= fin.vh
	_check(div_ticks == 0, "%s: the frame asked for a divider on %d intro ticks" % [_label, div_ticks])
	_check(two_pane == 0, "%s: two panes were up on %d intro ticks (the mask would draw a line)" % [_label, two_pane])
	_check(off == 0, "%s: the shot's subject was off the screen for %d ticks after a resize" % [_label, off])
	_check(bad == 0, "%s: %d camera values were not finite" % [_label, bad])
	_check(both, "%s: a fighter off the screen a few seconds into the match" % _label)
	stats["intro resize " + sc + " " + str(order)] = "divider ticks %d, two-pane ticks %d, subject off %d, bad values %d" % [div_ticks, two_pane, off, bad]
	SimCore.dispose(_S)
	_S = null


## The start at a crossing (setup "start": "crossing", docs/camera/crossing-start.md): the pair stands astride an avenue, 900 units
## apart. stare = 0: the match opens on the clock (the AI rushes at once). stare > 0: a staredown-only intro of that many ticks is
## played first (intro_start and staredown_start at tick 0, clock_start at `stare`, the sim held). Both: one view and no split in
## the first 100 ticks, no brightness dip, both fighters on the screen with room through the look and the 40 ticks of the rush after
## it, the camera inside the avenue while they close;
## with a staredown, no cut after the first frame (no face cuts in a short one), the push lands at 10%, the clock is not a cut.
func _crossing_start(stare: int) -> void:
	var label: String = "crossing start" if stare == 0 else "crossing start staredown %d" % stare
	if only != "" and not label.contains(only) and only != "crossing":
		return
	_begin(label)
	# Pinned to the energy model off (GW1a turns it on in main's data): these rows are the rush to a collision at a demo start that no build
	# opens on. With the model on, the computer's opening dash passes through the other fighter and runs 2,000 units on at up to 6,000 a
	# second, which the start's own rules (one view for the first 100 ticks, both on the screen through the rush) can't hold; with or without
	# the travel budget (docs/camera/runs/4f06e7a3/split-sweep-energy-on/).
	SimCore.newMatch(_S, 3, {"p1": true, "p2": true}, {"intro": false, "start": "crossing", "power": false, "kick": false, "horde": false})   # (and the kick: GW1a's data turns it on, and its kick at the collision opens the split inside the start's 100 ticks)
	_rig.reset(_S, vw, vh)
	_watch_first()
	_S.dt = SplitRig.DT
	var worst_margin: float = 1.0e9
	var min_size: float = 1.0e9
	var split_seen: bool = false
	var dips: int = 0
	var cuts_in_look: int = 0
	var z_first: float = -1.0
	var z_clock: float = -1.0
	var off_avenue: int = 0
	var closing_ticks: int = 0
	var fade_prev: float = 0.0
	var first_gap: float = absf(SimWrap.sdx(_S.fighters[0].x, _S.fighters[1].x))
	for t in range(0, 150):
		var ev: Array = []
		if stare > 0 and t == 0:
			ev.append(_shot_events("intro_start", {"dur": float(stare) / 60.0, "delay": 0.0}))
			ev.append(_shot_events("staredown_start", {"dur": float(stare) / 60.0}))
		if stare > 0 and t == stare:
			ev.append(_shot_events("clock_start", {"kind": "full"}))
		if t >= stare:
			SimCore.step(_S)
			ev.append_array(_S.out.fx.duplicate())
			_S.out.fx.clear()
			_S.out.feed.clear()
		_rig.step(_S, vw, vh, ev)
		_tick += 1
		_watch()
		var cur: SplitFrame = _rig.current()
		if t < 100:
			split_seen = split_seen or cur.mode != "merged"
		if cur.fade > fade_prev + 1e-6:
			dips += 1
		fade_prev = cur.fade
		if stare > 0 and t >= 1 and t < stare and cur.cut:
			cuts_in_look += 1
		if t == 1:
			z_first = cur.cam_z[0]
		if stare > 0 and t == stare - 1:
			z_clock = cur.cam_z[0]
		for i in range(2):
			var f = _S.fighters[i]
			var pos: Vector2 = cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
			if t < stare + 40:   # the look and the rush to the collision (the brawl that follows drifts: the follow's rows own it)
				worst_margin = minf(worst_margin, minf(pos.x, vw - pos.x) / vw)
				min_size = minf(min_size, _apparent_px(i, cur) / vh)
		# while they close on each other the camera is inside the avenue they stand astride (a pad of half a body)
		var gap: float = absf(SimWrap.sdx(_S.fighters[0].x, _S.fighters[1].x))
		if t >= stare and gap > 0.5 * first_gap and t < stare + 20:
			closing_ticks += 1
			if WorldLanes.avenueAt(_S, cur.cam_x[0], 0.5 * CamParams.BODY_H) < 0:
				off_avenue += 1
	_check(not split_seen, "%s: the layout was not one view in the first 100 ticks" % label)
	_check(dips == 0, "%s: %d brightness dips in the first 150 ticks" % [label, dips])
	_check(worst_margin >= 0.10, "%s: a fighter within %.3f of the screen edge" % [label, worst_margin])
	_check(min_size >= 0.075, "%s: a fighter only %.3f of the screen height" % [label, min_size])
	_check(off_avenue == 0, "%s: the camera was outside the avenue on %d of %d closing ticks" % [label, off_avenue, closing_ticks])
	if stare > 0:
		_check(cuts_in_look == 0, "%s: %d cuts inside the staredown" % [label, cuts_in_look])
		_check(z_first > 0.0 and absf(z_clock / z_first - 1.0 - CamParams.INTRO_STARE_PUSH) < 0.03, "%s: the push was %.3f, want %.2f" % [label, z_clock / z_first - 1.0, CamParams.INTRO_STARE_PUSH])
	stats[label] = "one view, edge margin %.3f of the width, smallest %.3f of the height, %d dips, %d cuts in the look, %d of %d closing ticks off the avenue" % [worst_margin, min_size, dips, cuts_in_look, off_avenue, closing_ticks]
	SimCore.dispose(_S)
	_S = null


## The default opening (the setup's default is "skip": both fighters already on their craters, 900 units apart): the first
## frames frame them both well.
const OPENING_PLANET_CEIL: float = 0.046   # the default opening's smallest size on the planet, an owned ceiling (above)


func _opening_default() -> void:
	_begin("opening default")
	WorldDefault.setForTest(String(WorldDefault.data().get("mode", "planet")), false)   # a plain match: it plays the data's default world (the planet since GW1b)
	SimCore.newMatch(_S, 3, {"p1": true, "p2": true}, {"horde": false})
	WorldPin.arena()   # (the staged rows after it play the arena again)
	_rig.reset(_S, vw, vh)
	_watch_first()
	_S.dt = SplitRig.DT
	var worst_margin: float = 1.0e9
	var keeps0: int = _rig.opening_keeps
	var min_size: float = 1.0e9
	var split_seen: bool = false
	for t in range(0, 180):
		SimCore.step(_S)
		var ev: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_S.out.feed.clear()
		_rig.step(_S, vw, vh, ev)
		_tick += 1
		_watch()
		var cur: SplitFrame = _rig.current()
		split_seen = split_seen or cur.mode != "merged"
		for i in range(2):
			var f = _S.fighters[i]
			var pos: Vector2 = cur.screen_pos(0, f.x, f.y + CamParams.CHEST, float(f.z))
			worst_margin = minf(worst_margin, minf(pos.x, vw - pos.x) / vw)
			if t > 30:
				min_size = minf(min_size, _apparent_px(i, cur) / vh)
	_check(not split_seen, "opening default: the layout was not one view")
	var m_need: float = 0.0 if _rig.travel_budget else 0.08   # (the travel budget on: on the screen; see the row's note in docs/camera)
	_check(worst_margin >= m_need, "opening default: a fighter within %.3f of the screen edge (bound %.2f)" % [worst_margin, m_need])
	# 0.09 until B0 (the sim's opening now has one fighter 300 units up at 2.5 s, 250 above the other); the camera floor is 0.032.
	# An owned ceiling (GW1b, Camera, decide by 2026-11-28; docs/camera/pending/gw1b-split-sweep/README.md): on the planet the AI's first dash apart comes at
	# about 2.8 s, and the one view widens for it to 0.047 before the split opens. Before it the opening holds 0.087 to 0.118. Holding 0.075 through
	# that dash needs the split to open above Orb's split line (R_SPLIT 0.055), so it's Orb's number, not the camera's. It may only rise.
	_check(min_size >= minf(0.075, OPENING_PLANET_CEIL), "opening default: a fighter only %.3f of the screen height" % min_size)
	stats["opening default"] = "one view, edge margin %.3f of the width, smallest %.3f of the height, opening-keep ticks %d" % [worst_margin, min_size, _rig.opening_keeps - keeps0]
	SimCore.dispose(_S)
	_S = null


## The opening, against the sim's timeline (data/fight/intro.json: A falls at 0 and lands at 36, B falls at 84 and lands at
## 114, the staredown at 144, the clock at 300; the fall is 6,000 units): injected intro events, the fighters moved as the
## sim moves them. Variants: the full shot; two humans (the same cameras); reduced motion; a skip at tick 20.
func _intro_run(mode: String) -> Dictionary:
	var ax: float = 20000.0
	var top: float = 6000.0
	_pose(ax, top, ax + 900.0, top)
	_S.fighters[0].face = 1.0
	_S.fighters[1].face = -1.0
	for f in _S.fighters:
		f.state = "intro"
		if mode == "humans":
			f.ai = null
	_rig.reduced_motion = mode == "reduced"
	_seed_rig()
	var fall: Array = [0, 84]
	var land: Array = [36, 114]
	var landed: Array = [false, false]
	var cuts: Array = []
	var cam_log: Array = []
	var off: Array = [0, 0]
	var sizes: Dictionary = {}
	var pitch_at: Dictionary = {}
	var max_pitch_dev: float = 0.0
	var shake_max: float = 0.0
	var zbump: float = 0.0
	var skipped: bool = false
	var fade_at_cut: float = 0.0
	var two_t: int = -1
	var two_off: int = 0
	for t in range(0, 360):
		var evs: Array = []
		if t == 0:
			evs.append(_shot_events("intro_start", {"dur": 5.0, "delay": 0.5}))
		if mode == "skip" and t == 20:
			for k in range(2):
				if not landed[k]:
					landed[k] = true
					evs.append(_shot_events("entrance_land", {"actor": float(k), "x": _S.fighters[k].x, "y": 0.0, "z": 0.0, "y1": top, "r": 150.0}))
			evs.append(_shot_events("clock_start", {"kind": "skip"}))
			skipped = true
		if not skipped:
			for k in range(2):
				if t == fall[k]:
					evs.append(_shot_events("entrance_fall", {"actor": float(k), "x": _S.fighters[k].x, "y": 0.0, "y1": top, "dur": float(land[k] - fall[k]) / 60.0}))
				if t == land[k]:
					landed[k] = true
					evs.append(_shot_events("entrance_land", {"actor": float(k), "x": _S.fighters[k].x, "y": 0.0, "z": 0.0, "y1": top, "r": 150.0}))
			if t == 144:
				evs.append(_shot_events("staredown_start", {"dur": 156.0 / 60.0}))
			if t == 300:
				evs.append(_shot_events("clock_start", {"kind": "full"}))
		# the fighters, as the sim moves them: B waits in the sky until his fall; a fall is a closed-form path
		for k in range(2):
			var f = _S.fighters[k]
			if landed[k]:
				f.y = 0.0
			elif t >= fall[k]:
				var q: float = float(t - fall[k] + 1) / float(land[k] - fall[k])
				f.y = top * (1.0 - q * q)
		if skipped or t >= 300:
			for f in _S.fighters:
				f.state = "free"
		_tick_rig(evs)
		var cur: SplitFrame = _rig.current()
		cam_log.append([cur.cam_x[0], cur.cam_y[0], cur.cam_z[0]])
		if cur.cut:
			cuts.append(t)
			if t == 20:
				fade_at_cut = cur.fade
		# the first tick of every two-shot (and the 30 after) has both fighters in the frame
		if _rig._in_phase == "stare" and _rig.intro_active:
			if two_t < 0:
				two_t = 0
			two_t += 1
		else:
			two_t = -1
		if two_t >= 1 and two_t <= 30 and not (_on_screen(cur, 0) and _on_screen(cur, 1)):
			two_off += 1
		max_pitch_dev = maxf(max_pitch_dev, absf(cur.pitch))
		pitch_at[t] = cur.pitch
		shake_max = maxf(shake_max, maxf(_rig._shk[0], _rig._shk[1]))
		if t == 40:
			zbump = cur.cam_z[0]
		# the fighter the shot is on stays on the screen
		if mode == "full" or mode == "humans":
			var who: int = -1
			if t > 0 and t < 144:
				who = 0 if t < 84 else 1
			if who >= 0 and not _on_screen(cur, who):
				off[who] += 1
		if t in [30, 100, 110, 150, 235, 299, 301, 302, 303, 304, 306, 359]:
			sizes[t] = [_apparent_px(0, cur), cur.cam_z[0], cur.cam_x[0], cur.mode, _rig.solo_kind]
	var stat: String = "cuts %s" % str(cuts)
	match mode:
		"full", "humans":
			var want: Array = [0, 36, 84, 114, 144, 240, 264, 288]
			var ok: bool = cuts.size() == want.size()
			if ok:
				for q in range(want.size()):
					ok = ok and absi(int(cuts[q]) - int(want[q])) <= 1
			_check(ok, "%s: cuts at %s (want %s)" % [_label, str(cuts), str(want)])
			_check(off[0] == 0 and off[1] == 0, "%s: the faller left the screen for %d and %d ticks" % [_label, off[0], off[1]])
			_check(float(pitch_at[40]) < -3.0 and float(pitch_at[120]) < -3.0, "%s: no low angle at the landings (%.1f, %.1f)" % [_label, pitch_at[40], pitch_at[120]])
			_check(float(pitch_at[30]) == 0.0 and float(pitch_at[150]) == 0.0 and float(pitch_at[235]) == 0.0, "%s: the fall and the staredown are not level" % _label)
			_check(shake_max >= CamParams.INTRO_SHAKE * 0.5, "%s: no shake at the touchdown (%.1f)" % [_label, shake_max])
			_check(sizes[235][0] > sizes[150][0] * 1.05, "%s: the two-shot did not push in (%.0f px to %.0f px)" % [_label, sizes[150][0], sizes[235][0]])
			_check(two_off == 0, "%s: a fighter was off the screen for %d ticks at the start of a two-shot" % [_label, two_off])
			_check(_rig.solo_kind == "" and not _rig.intro_active, "%s: the intro did not end" % _label)
			var punch: float = maxf(float(sizes[301][1]), maxf(float(sizes[302][1]), float(sizes[303][1]))) / float(sizes[299][1])
			_check(punch > 1.02, "%s: no bell punch at the clock (%.3f)" % [_label, punch])
			_check(absf(float(sizes[359][1]) / float(sizes[306][1]) - 1.0) < 0.12, "%s: the push does not ease out after the clock" % _label)
			_check(_rig.panels == 0, "%s: a panel played during the intro" % _label)
			stat += ", sizes %.0f / %.0f / %.0f px, bell x%.3f, shake %.1f" % [sizes[150][0], sizes[235][0], sizes[359][0], punch, shake_max]
			stat += " zs %s" % str([sizes[299][1], sizes[301][1], sizes[302][1], sizes[303][1], sizes[304][1], sizes[306][1]])
			if mode == "full":
				_intro_ref = cam_log
			else:
				var same: bool = _intro_ref.size() == cam_log.size()
				if same:
					for q in range(cam_log.size()):
						for c in range(3):
							if absf(float(cam_log[q][c]) - float(_intro_ref[q][c])) > 1e-9:
								same = false
				_check(same, "%s: two humans got other cameras than the AI" % _label)
		"reduced":
			var want_r: Array = [0, 36, 84, 114, 144]
			var ok_r: bool = cuts.size() == want_r.size()
			if ok_r:
				for q in range(want_r.size()):
					ok_r = ok_r and absi(int(cuts[q]) - int(want_r[q])) <= 1
			_check(ok_r, "%s: cuts at %s (want %s)" % [_label, str(cuts), str(want_r)])
			_check(max_pitch_dev == 0.0 and shake_max == 0.0, "%s: pitch %.1f or shake %.1f in reduced motion" % [_label, max_pitch_dev, shake_max])
			_check(maxf(float(sizes[301][1]), maxf(float(sizes[302][1]), float(sizes[303][1]))) / float(sizes[299][1]) < 1.01, "%s: a bell punch in reduced motion" % _label)
			_check(_rig.intro_cuts == 5, "%s: %d intro cuts" % [_label, _rig.intro_cuts])
		"skip":
			_check(cuts.size() == 2 and absi(int(cuts[0]) - 0) <= 1 and int(cuts[1]) == 20, "%s: cuts at %s (want 0 and 20)" % [_label, str(cuts)])
			_check(fade_at_cut > 0.7, "%s: no fade at the skip (%.2f)" % [_label, fade_at_cut])
			_check(_rig.solo_kind == "" and not _rig.intro_active, "%s: the intro did not end at the skip" % _label)
			_check(_on_screen(_rig.current(), 0) and _on_screen(_rig.current(), 1), "%s: a fighter is off the screen after the skip" % _label)
			stat += ", fade %.2f" % fade_at_cut
	stats["intro shots " + mode] = stat
	_rig.reduced_motion = false
	return {}


## The KO, then the winner small against the damage: the pull-back goes to the side with the most wreckage.
func _shot_wreck(side: int, reduced: bool) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 0.0, ax + 500.0, 0.0)
	_S.craters.clear()
	_S.buildings.clear()
	_S.slides.clear()
	if side != 0:
		var big := SimState.Crater.new()
		big.x = ax - 300.0 + 1500.0 * side
		big.r = 260.0
		big.depth = 90.0
		big.special = 1.0
		_S.craters.append(big)
		var small := SimState.Crater.new()
		small.x = ax - 300.0 - 900.0 * side
		small.r = 60.0
		small.depth = 15.0
		_S.craters.append(small)
	_rig.reduced_motion = reduced
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	# the winner is slot 0 (the loser, slot 1, was knocked out), standing at ax
	_S.game.ko = _S.fighters[1]
	_S.game.koT = 0.0
	var cut_frames: int = 0
	var size_first: float = 0.0
	var size_mid: float = 0.0
	var sizes_end: float = 0.0
	var x_end: float = 0.0
	var on_wreck: int = 0
	for k in range(1, 541):
		_S.game.koT += SplitRig.DT
		_tick_rig()
		if _rig.solo_kind == "wreck":
			on_wreck += 1
			if _rig.current().cut:
				cut_frames += 1
			if on_wreck == 3:
				size_first = _apparent_px(0, _rig.current())
			if on_wreck == 100:
				size_mid = _apparent_px(0, _rig.current())
			if on_wreck == 400:
				sizes_end = _apparent_px(0, _rig.current())
				var fr: SplitFrame = _rig.current()
				x_end = fr.screen_pos(0, _S.fighters[0].x, _S.fighters[0].y + CamParams.CHEST, 0.0).x
	_check(_rig.wreck_dir == side, "%s: the wreckage side is %d (want %d, score %.0f)" % [_label, _rig.wreck_dir, side, _rig.wreck_score])
	_check(on_wreck > 400, "%s: the wreck shot ran %d ticks" % [_label, on_wreck])
	_check(cut_frames == 1, "%s: %d cut frames (want 1: a cut, a dissolve in reduced motion)" % [_label, cut_frames])
	_check(absf(sizes_end - CamParams.R_WRECK * vh) < 0.2 * CamParams.R_WRECK * vh, "%s: the winner is %.0f px at the end (want about %.0f)" % [_label, sizes_end, CamParams.R_WRECK * vh])
	if not reduced:
		_check(size_first > sizes_end * 2.2, "%s: no pull-back (%.0f px to %.0f px)" % [_label, size_first, sizes_end])
		_check(size_mid < size_first and size_mid > sizes_end, "%s: the pull-back is not smooth (%.0f, %.0f, %.0f)" % [_label, size_first, size_mid, sizes_end])
	var want_x: float = vw * (0.5 - CamParams.WRECK_ANCHOR_X * float(side))
	_check(absf(x_end - want_x) < 0.03 * vw, "%s: the winner is at x %.0f (want %.0f)" % [_label, x_end, want_x])
	stats["shot wreck %s" % _label] = "dir %d, score %.0f, sizes %.0f / %.0f / %.0f px, x %.0f" % [_rig.wreck_dir, _rig.wreck_score, size_first, size_mid, sizes_end, x_end]
	# a new match ends the shot
	_S.game.ko = null
	for _i in range(5):
		_tick_rig()
	_check(_rig.solo_kind == "", "%s: the shot did not end with the match" % _label)
	_rig.reduced_motion = false
	return {}


## Full (3 s: gather 60, break 30, settle 90 ticks): a push in, one hard cut to a low wide angle, a cut back, then the pull back.
func _shot_transform_full() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 3.0})])
	var cut_ticks: Array = []
	var size_gather_end: float = 0.0
	var size_break: float = 0.0
	var size_settle: float = 0.0
	var pitch_in_break: float = 0.0
	var pitch_gather_end: float = 0.0
	var pitch_mid_gather: float = 0.0
	var pitch_step: float = 0.0
	var pitch_at_end: float = 99.0
	var ended_at: int = -1
	var first: float = _apparent_px(0, _rig.current())
	var p_prev: float = _rig.current().pitch
	for k in range(1, 181):
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cut_ticks.append(k)
		else:
			pitch_step = maxf(pitch_step, absf(cur.pitch - p_prev))
		p_prev = cur.pitch
		if k == 30:
			pitch_mid_gather = cur.pitch
		if k == 58:
			size_gather_end = _apparent_px(0, cur)
			pitch_gather_end = cur.pitch
		if k == 80:
			size_break = _apparent_px(0, cur)
			pitch_in_break = cur.pitch
		if k == 128:
			size_settle = _apparent_px(0, cur)
		if ended_at < 0 and _rig.solo_kind == "":
			ended_at = k
			pitch_at_end = cur.pitch
	for _i in range(200):
		_tick_rig()
	# the shot grammar (2026-10-23): the low hero angle eased in over the gather, one cut (the break's shock beat), a crane up to level
	_check(cut_ticks.size() == 1 and absi(cut_ticks[0] - 60) <= 2, "%s: cuts at %s (want only at the break, tick 60)" % [_label, str(cut_ticks)])
	_check(size_gather_end > first * 1.15, "%s: the gather did not push in (%.0f to %.0f px)" % [_label, first, size_gather_end])
	_check(size_break < size_gather_end * 0.65, "%s: the break is not wide (%.0f px after %.0f)" % [_label, size_break, size_gather_end])
	_check(pitch_mid_gather < -1.0 and pitch_mid_gather > pitch_gather_end, "%s: the hero angle did not ease in over the gather (%.1f at tick 30, %.1f at 58)" % [_label, pitch_mid_gather, pitch_gather_end])
	_check(pitch_gather_end < -5.0 and pitch_in_break < -5.0, "%s: no low angle (pitch %.1f at the gather's end, %.1f in the break)" % [_label, pitch_gather_end, pitch_in_break])
	_check(pitch_step <= CamParams.PITCH_CUT_DEG, "%s: the angle stepped %.2f degrees in a tick outside the cut" % [_label, pitch_step])
	_check(absf(pitch_at_end) < 0.05 and _rig.current().pitch == 0.0, "%s: the crane up did not reach level by the shot's end (%.2f)" % [_label, pitch_at_end])
	_check(size_settle > size_break * 1.3, "%s: the settle is not back to the pose (%.0f px)" % [_label, size_settle])
	_check(ended_at >= 130 and ended_at <= 140, "%s: the shot ended at tick %d (want about 135)" % [_label, ended_at])
	stats["detail shot transformation full"] = "cuts %s, sizes %.0f / %.0f / %.0f / %.0f px, pitch %.1f / %.1f / %.1f, worst step %.2f, end tick %d" % [str(cut_ticks), first, size_gather_end, size_break, size_settle, pitch_mid_gather, pitch_gather_end, pitch_in_break, pitch_step, ended_at]
	return {}


## A transformation's break when the flash register refuses it (or under reduced flashing): the same beats with no hard cut and no
## low angle, the zoom easing to the break's size and the settle's instead of snapping. Tools' ai 4 clip: the break's cut to a
## low angle was a whole-frame step (0.249 to 0.151 mean luminance) and the settle's cut back another, half a second later.
func _shot_transform_calm(reduced_flashing: bool) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	if reduced_flashing:
		_rig.flash_reduced = true
	else:
		_rig.flash_ask = func(_src, _a, _t): return false
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 3.0})])
	var cuts: int = 0
	var worst_pitch: float = 0.0
	var pitch_step: float = 0.0
	var dz: float = 0.0
	var dy: float = 0.0
	var prev: SplitFrame = _rig.current()
	var ended_at: int = -1
	for k in range(1, 200):
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts += 1
		worst_pitch = minf(worst_pitch, cur.pitch)
		pitch_step = maxf(pitch_step, absf(cur.pitch - prev.pitch))
		dz = maxf(dz, absf(log(cur.cam_z[0]) - log(prev.cam_z[0])))
		dy = maxf(dy, absf(cur.cam_y[0] - prev.cam_y[0]) * cur.cam_z[0] / vh)
		prev = cur
		if ended_at < 0 and _rig.solo_kind == "":
			ended_at = k
	_check(cuts == 0, "%s: %d cuts in a calm break (want none)" % [_label, cuts])
	# the hero angle is a move (eased in and craned up), so a calm break keeps it: no step of angle over PITCH_CUT_DEG
	_check(worst_pitch < -5.0, "%s: no hero angle in a calm break (lowest %.1f degrees)" % [_label, worst_pitch])
	_check(pitch_step <= CamParams.PITCH_CUT_DEG, "%s: the angle stepped %.2f degrees in a tick" % [_label, pitch_step])
	_check(dz <= 0.06, "%s: the zoom moved %.3f (ln) in one tick (a snap)" % [_label, dz])
	_check(dy <= 0.06, "%s: the camera moved %.3f of the screen height in one tick" % [_label, dy])
	_check(ended_at >= 130 and ended_at <= 140, "%s: the shot ended at tick %d (want about 135)" % [_label, ended_at])
	stats["transformation " + _label] = "cuts %d, lowest pitch %.1f, pitch step %.2f, zoom step %.3f, height step %.3f of the screen, ended at %d" % [cuts, worst_pitch, pitch_step, dz, dy, ended_at]
	_rig.flash_reduced = false
	_rig.flash_ask = Callable()
	return {}


## The break's low angle keeps the camera above the ground at every zoom setting (Rendering's rule), and the cut-away
## hole opens wide during the break.
func _shot_transform_limit(pref: float) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 0.0, ax + 600.0, 0.0)
	_rig.zoom_pref = pref
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 3.0, "version": "full"})])
	for k in range(1, 100):
		_tick_rig()
		if k == 75:
			var fr: SplitFrame = _rig.current()
			var f = _S.fighters[0]
			var z: float = fr.cam_z[0]
			var pt: Vector2 = fr.screen_pos(0, f.x, f.y + CamParams.CHEST, 0.0)
			var off: float = pt.y - vh * 0.5
			var height: float = CamParams.CHEST + (off + CamParams.K_FACTOR * vh * sin(deg_to_rad(fr.pitch))) / z
			_check(float(fr.cutaway[0]["radius_px"]) >= CamParams.CUTAWAY_BREAK_R * vh - 0.5, "%s: the hole is %.0f px in the break" % [_label, float(fr.cutaway[0]["radius_px"])])
			_check(height >= CamParams.BREAK_CAM_MIN_H - 3.0, "%s: the camera is %.1f units above his feet (pitch %.1f)" % [_label, height, fr.pitch])
			stats["shot low angle, setting %d" % int(pref)] = "pitch %.1f, zoom %.2f, camera %.1f units above his feet" % [fr.pitch, z, height]
	_rig.zoom_pref = CamParams.ZOOM_PREF_DEFAULT
	return {}


## Short (1.5 s: 24, 18, 48): half the push, a snap zoom out at the break and no cut, a straight pull back.
func _shot_transform_short() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 1.5})])
	var cuts: int = 0
	var first: float = _apparent_px(0, _rig.current())
	var s_break: float = 0.0
	var ended_at: int = -1
	var low: float = 0.0
	var p_step: float = 0.0
	var p_prev: float = _rig.current().pitch
	for k in range(1, 91):
		_tick_rig()
		if _rig.current().cut:
			cuts += 1
		low = minf(low, _rig.current().pitch)
		p_step = maxf(p_step, absf(_rig.current().pitch - p_prev))
		p_prev = _rig.current().pitch
		if k == 34:
			s_break = _apparent_px(0, _rig.current())
		if ended_at < 0 and _rig.solo_kind == "":
			ended_at = k
	_check(cuts == 0, "%s: %d cuts in the short version (want none)" % [_label, cuts])
	_check(low <= -2.0 and p_step <= CamParams.PITCH_CUT_DEG and _rig.current().pitch == 0.0, "%s: the hero angle (lowest %.1f, step %.2f, end %.2f)" % [_label, low, p_step, _rig.current().pitch])
	_check(s_break < first * 0.8, "%s: no snap zoom out at the break (%.0f px from %.0f)" % [_label, s_break, first])
	_check(ended_at >= 40 and ended_at <= 44, "%s: the shot ended at tick %d (want about 42)" % [_label, ended_at])
	return {}


## The live version of a transformation step (0.8 s, no pause) plays no shot: no solo, no cut.
func _shot_live_step() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 600.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var cuts: int = 0
	var z_before: float = _rig.current().cam_z[0]
	var z_peak: float = z_before
	var peak_tick: int = -1
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 0.8, "version": "live"})])
	if _rig.current().cut:
		cuts += 1
	for k in range(1, 121):
		_tick_rig()
		if _rig.current().cut:
			cuts += 1
		if _rig.current().cam_z[0] > z_peak:
			z_peak = _rig.current().cam_z[0]
			peak_tick = k
	var punched: bool = z_peak > z_before * 1.03 and peak_tick >= 10 and peak_tick <= 22
	_check(cuts == 0 and _rig.solo_kind == "", "%s: a live step got a shot (cuts %d, solo %s)" % [_label, cuts, _rig.solo_kind])
	_check(punched, "%s: no punch-in at the break (z %.3f to %.3f)" % [_label, z_before, z_peak])
	return {}


## A world-change pause: the shared view pulls out to 75% of its zoom over half a second and comes back after.
func _shot_world_pause() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 900.0, 40.0)
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	_tick_rig([_shot_events("pause_start", {"kind": "world", "actor": 0.0, "dur": 2.0})])
	var zmin: float = z0
	for _i in range(150):
		_tick_rig()
		zmin = minf(zmin, _rig.current().cam_z[0])
	for _i in range(200):
		_tick_rig()
	_check(zmin < z0 * 0.85, "%s: no pull-out (z %.3f to %.3f)" % [_label, z0, zmin])
	_check(absf(_rig.current().cam_z[0] / z0 - 1.0) < 0.03, "%s: the view did not come back" % _label)
	return {}


func _transformation() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 6000.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var ev := SimState.FxEvent.new()
	ev.type = "cinematic_start"
	ev.actor = 0.0
	ev.kind = "transformation"
	ev.dur = 3.0
	_tick_rig([ev])
	for _i in range(120):
		_tick_rig()
	_check(_rig.e > 0.99 and absf(_rig.sliver - CamParams.CINE_SLIVER) < 1e-6, "%s: the transformer's pane did not take the screen" % _label)
	var cur: SplitFrame = _rig.current()
	_check(bool(cur.active[1]), "%s: the opponent's sliver is not rendered" % _label)
	var end := SimState.FxEvent.new()
	end.type = "cinematic_end"
	end.actor = 0.0
	for _i in range(60):
		_tick_rig()
	_tick_rig([end])
	for _i in range(200):
		_tick_rig()
	_check(_rig.e < 0.001, "%s: the pane did not give the screen back" % _label)
	return {}


func _tier_push() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 400.0, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var ev := SimState.FxEvent.new()
	ev.type = "tier_up"
	ev.actor = 0.0
	_tick_rig([ev])
	var zmax: float = 0.0
	for _i in range(120):
		_tick_rig()
		zmax = maxf(zmax, _rig.current().cam_z[0])
	_check(zmax > z0 * 1.08, "%s: no push (z %.3f to %.3f)" % [_label, z0, zmax])
	for _i in range(120):
		_tick_rig()
	_check(absf(_rig.current().cam_z[0] / z0 - 1.0) < 0.02, "%s: the push did not come back" % _label)
	return {}


func _fold() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 6000.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var ev := SimState.FxEvent.new()
	ev.type = "fold_start"
	ev.x = ax + 3000.0
	ev.y = 300.0
	ev.r = 4000.0
	_tick_rig([ev])
	for _i in range(200):
		_tick_rig()
	_check(_rig.sep <= 0.001 and not _rig.split_wanted, "%s: the fold left the panes open" % _label)
	var un := SimState.FxEvent.new()
	un.type = "unfold"
	_tick_rig([un])
	for _i in range(300):
		_tick_rig()
	_check(_rig.split_wanted, "%s: no split after the unfold" % _label)
	return {}


## Angles by context (Orb, 2026-10-22: no instant move without a reason): a decisive moment in the plain one view tilts the camera
## to its angle as a crane move: eased in, held, eased back to level, never more than PITCH_CUT_DEG in a tick and with no cut.
func _angle_shot() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 300.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	_tick_rig([_shot_events("decisive", {"winner": 0.0, "loser": 1.0, "kind": "knockback"})])
	var peak: float = 0.0
	var step: float = 0.0
	var cuts: int = 0
	var off: int = 0
	var prev_p: float = _rig.current().pitch
	var n: int = int((CamParams.ANGLE_IN + CamParams.ANGLE_HOLD + CamParams.ANGLE_OUT) * 60.0) + 30
	for _k in range(n):
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		peak = maxf(peak, absf(cur.pitch))
		step = maxf(step, absf(cur.pitch - prev_p))
		prev_p = cur.pitch
		if cur.cut:
			cuts += 1
		for i in range(2):
			if not _on_screen(cur, i):
				off += 1
	_check(_rig.angle_shots > 0 and peak >= 1.0, "%s: no angle (peak %.2f degrees)" % [_label, peak])
	_check(cuts == 0, "%s: the angle shot cut %d times (it eases)" % [_label, cuts])
	_check(step <= CamParams.PITCH_CUT_DEG, "%s: the angle stepped %.2f degrees in a tick" % [_label, step])
	_check(absf(_rig.current().pitch) < 0.01, "%s: the angle did not come back to level (%.2f)" % [_label, _rig.current().pitch])
	_check(off == 0, "%s: a fighter was off the screen for %d ticks" % [_label, off])
	stats["angle shot"] = "peak %.2f degrees, largest step %.3f a tick, cuts %d" % [peak, step, cuts]
	return {}


## The shot grammar's power-up (2026-10-23): a tier-up in the plain one view is seen from a low hero angle, eased in and craned up
## to level, on the angle ledger; never more than PITCH_CUT_DEG in a tick, no cut, both fighters on the screen.
func _power_up_angle() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 300.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var ev := SimState.FxEvent.new()
	ev.type = "tier_up"
	ev.actor = 0.0
	_tick_rig([ev])
	var low: float = 0.0
	var step: float = 0.0
	var cuts: int = 0
	var off: int = 0
	var prev_p: float = _rig.current().pitch
	var n: int = int((CamParams.ANGLE_IN + CamParams.ANGLE_HOLD + CamParams.ANGLE_OUT) * 60.0) + 30
	for _k in range(n):
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		low = minf(low, cur.pitch)
		step = maxf(step, absf(cur.pitch - prev_p))
		prev_p = cur.pitch
		if cur.cut:
			cuts += 1
		for i in range(2):
			if not _on_screen(cur, i):
				off += 1
	_check(low <= -1.0, "%s: no low angle (lowest %.2f degrees)" % [_label, low])
	_check(cuts == 0, "%s: the power-up angle cut %d times (it eases)" % [_label, cuts])
	_check(step <= CamParams.PITCH_CUT_DEG, "%s: the angle stepped %.2f degrees in a tick" % [_label, step])
	_check(absf(_rig.current().pitch) < 0.01, "%s: the crane up did not come back to level (%.2f)" % [_label, _rig.current().pitch])
	_check(off == 0, "%s: a fighter was off the screen for %d ticks" % [_label, off])
	stats["detail power-up angle"] = "lowest %.2f degrees, largest step %.3f a tick, cuts %d" % [low, step, cuts]
	return {}


## Split grace (2026-10-23): a shot takes the screen from the split (a transformation on fighter 0) and gives it back. The divider's
## centre moves with eased speed: its first and last steps are small against its largest, it never steps more than 1.6 times the
## linear rate's step, and both fighters stay on the screen where they are shown.
func _takeover_eased() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 9000.0, 40.0)
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	_check(_rig.sep >= 0.999, "%s: the pair did not split (sep %.3f)" % [_label, _rig.sep])
	var cs: Array = []
	_tick_rig([_shot_events("transform", {"actor": 0.0, "tier": 2.0, "source": "x", "dur": 1.5})])
	cs.append(_rig.current().c.x)
	for _k in range(200):
		_tick_rig()
		cs.append(_rig.current().c.x)
	var steps: Array = []
	for k in range(1, cs.size()):
		steps.append(absf(float(cs[k]) - float(cs[k - 1])))
	var moving: Array = []
	for k in range(steps.size()):
		if float(steps[k]) > 0.05:
			moving.append(k)
	var big: float = 0.0
	for st in steps:
		big = maxf(big, float(st))
	var lin: float = (vw * 0.5) * (1.0 - 2.0 * CamParams.CINE_SLIVER) / (CamParams.T_ENGAGE * 60.0)
	_check(moving.size() >= 4, "%s: the divider did not move (%d moving ticks)" % [_label, moving.size()])
	if moving.size() >= 4:
		var first: float = float(steps[int(moving[0])])
		_check(first <= 0.35 * big, "%s: the divider started at %.1f px a tick (largest %.1f)" % [_label, first, big])
	_check(big <= 1.6 * lin, "%s: the divider stepped %.1f px in a tick (the linear rate's %.1f)" % [_label, big, lin])
	stats["detail " + _label] = "moving ticks %d, first step %.1f px, largest %.1f px (linear %.1f)" % [moving.size(), float(steps[int(moving[0])]) if moving.size() > 0 else 0.0, big, lin]
	return {}


## The slam's door as a crisp whip (2026-10-23): a rush at the other fighter from the split; the divider sweeps across in about 12
## frames (SLAM_TIME), its first and last steps small against its largest (a hard ease at both ends), it lands on the contact (one
## view on the rush's last tick) and there is no blur (the feather stays the compositor's own).
func _slam_whip() -> Dictionary:
	var ax: float = 50000.0
	_pose(ax, 40.0, ax + 5000.0, 40.0)
	_seed_rig()
	for _i in range(150):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var r := SimState.Rush.new()
	r.tgt = B
	r.off = -A.face * 60.0
	r.end = _S.T + 0.6
	A.rush = r
	var cs: Array = []
	var ticks: int = 0
	var landed_at: int = -1
	var rush_end: int = -1
	while ticks < 100:
		var rem: float = r.end - _S.T
		var tx: float = B.x + r.off
		if A.rush != null:
			if rem <= SplitRig.DT:
				A.x = SimWrap.wrap(tx)
				A.rush = null
				rush_end = ticks
			else:
				A.x = SimWrap.wrap(A.x + SimWrap.sdx(A.x, tx) * SplitRig.DT / rem)
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		cs.append(cur.c.x if cur.shows(0) and cur.shows(1) else (vw if cur.shows(0) else 0.0))
		if landed_at < 0 and _rig.sep <= 0.001:
			landed_at = ticks
		ticks += 1
		if rush_end >= 0 and ticks > rush_end + 10:
			break
	_allow_cut_frames = 0
	var steps: Array = []
	for k in range(1, cs.size()):
		steps.append(absf(float(cs[k]) - float(cs[k - 1])))
	var moving: Array = []
	var big: float = 0.0
	for k in range(steps.size()):
		if float(steps[k]) > 0.5:
			moving.append(k)
		big = maxf(big, float(steps[k]))
	var n_door: int = int(moving[-1]) - int(moving[0]) + 1 if moving.size() > 0 else 0
	var first: float = float(steps[int(moving[0])]) if moving.size() > 0 else 0.0
	var last: float = float(steps[int(moving[-1])]) if moving.size() > 0 else 0.0
	_check(n_door >= 8 and n_door <= 15, "%s: the door took %d frames (a crisp whip is 8 to 15)" % [_label, n_door])
	_check(first <= 0.4 * big and last <= 0.4 * big, "%s: the door's ends are not eased (first %.1f, last %.1f, largest %.1f px)" % [_label, first, last, big])
	_check(landed_at >= 0 and rush_end >= 0 and absi(landed_at - rush_end) <= 1, "%s: the door landed at tick %d, the contact at %d" % [_label, landed_at, rush_end])
	stats["detail " + _label] = "door frames %d, first step %.1f px, last %.1f, largest %.1f, landed at %d, contact at %d" % [n_door, first, last, big, landed_at, rush_end]
	return {}


## The sell (GD rulings 23d item 4): three sold heavies 20 ticks apart in the one view. The view pushes in by about SELL_PUSH x
## SELL_HEAVY, holds on from the first blow to the last one's stop with no dip, comes back within 1%, and never cuts.
func _sell_row() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 300.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var z0: float = _rig.current().cam_z[0]
	var zs: Array = []
	var cuts: int = 0
	for k in range(200):
		var evs: Array = []
		if k == 0 or k == 20 or k == 40:
			evs.append(_shot_events("cue", {"kind": "sell", "actor": 0.0, "target": 1.0, "amount": 2.0}))
		_tick_rig(evs)
		zs.append(_rig.current().cam_z[0] / z0)
		if _rig.current().cut:
			cuts += 1
	var peak: float = 0.0
	var dip: float = 0.0
	for k in range(zs.size()):
		peak = maxf(peak, float(zs[k]))
		if k >= 10 and k <= 40 + int(CamParams.SELL_HOLD * 60.0):
			dip = maxf(dip, peak - float(zs[k]))
	var want: float = CamParams.SELL_PUSH * CamParams.SELL_HEAVY
	_check(peak - 1.0 >= 0.7 * want, "%s: the sell pushed in only %.3f (want about %.3f)" % [_label, peak - 1.0, want])
	_check(dip <= CamParams.SELL_PUNCH * 1.1 + 0.002, "%s: the push dipped %.4f between sold blows (each blow's punch is %.3f)" % [_label, dip, CamParams.SELL_PUNCH])
	_check(absf(float(zs[-1]) - 1.0) < 0.01, "%s: the push did not come back (x%.3f)" % [_label, float(zs[-1])])
	_check(cuts == 0 and _rig.sells == 3, "%s: %d cuts, %d sells" % [_label, cuts, _rig.sells])
	stats["detail " + _label] = "peak x%.3f, the largest dip while selling %.4f, back to x%.3f" % [peak, dip, float(zs[-1])]
	return {}


## The rally (GD rulings 23d items 6 and 10) in the one view: B is sent at 5,000 u/s with A chasing 600 units behind, a link opens
## the rally; B lands and lies 15 ticks (the shot holds); a second link is an overtake (B sent back the way he came, A now ahead of
## him). With `turn`, A's counter-rush sends A instead and the shot moves to him. Checked: no cut, the body always on the screen, the
## chaser on it while he is near, the body's place on the screen changing speed by at most RALLY_STEP of the width a tick squared
## (the spring), the shot held over the landing, and it ends after the rally does.
func _rally_row(turn: bool) -> Dictionary:
	var res: Array = []
	for on in [false, true]:
		_rig.rally_framing = on
		res.append(_rally_run(turn))
	_rig.rally_framing = true
	var r0: Dictionary = res[0]
	var r1: Dictionary = res[1]
	_check(int(r1["cuts"]) <= int(r0["cuts"]), "%s: %d cuts (%d without the rally framing)" % [_label, int(r1["cuts"]), int(r0["cuts"])])
	_check(int(r1["body_off"]) <= int(r0["body_off"]), "%s: the body off the screen %d ticks (%d without)" % [_label, int(r1["body_off"]), int(r0["body_off"])])
	_check(int(r1["chaser_off"]) < int(r0["chaser_off"]) or int(r0["chaser_off"]) == 0, "%s: the chaser, near, off the screen %d ticks (%d without)" % [_label, int(r1["chaser_off"]), int(r0["chaser_off"])])
	_check(bool(r1["held"]), "%s: the shot did not hold over the landing between links" % _label)
	_check(int(r1["turn_cut"]) == 0, "%s: a cut on the turn's tick" % _label)
	if turn:
		_check(int(r1["turned_to"]) == 0, "%s: the shot did not move to the new body (slot %d)" % [_label, int(r1["turned_to"])])
	_check(bool(r1["ended"]), "%s: the shot did not end after the rally" % _label)
	stats["detail " + _label] = "with / without the rally framing: cuts %d / %d, body off %d / %d, chaser off %d / %d, held %s, the body's largest change of screen speed %.3f / %.3f of the width a tick" % [int(r1["cuts"]), int(r0["cuts"]), int(r1["body_off"]), int(r0["body_off"]), int(r1["chaser_off"]), int(r0["chaser_off"]), str(r1["held"]), float(r1["acc"]), float(r0["acc"])]
	return {}


## A grab in flight (GD 23d item 6, Combat's own links): B is sent, a grab link comes, and A closes from 600 units to the body while
## B is held. Legal (e12): nothing zoomed over a fighter held in the air, so the shot's size target holds within 1% over the hold.
func _rally_grab() -> Dictionary:
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 400.0, 40.0)
	_seed_rig()
	for _i in range(150):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	B.state = "launched"
	B.vx = 4000.0
	_tick_rig([_shot_events("launch", {"actor": 1.0, "target": 0.0}), _shot_events("cue", {"kind": "rally_link", "actor": 0.0, "target": 1.0, "text": "chase"})])
	for _k in range(20):
		B.x = SimWrap.wrap(B.x + B.vx * SplitRig.DT)
		A.x = SimWrap.wrap(B.x - 600.0)
		_tick_rig()
	B.vx = 0.0
	var lo: float = 1.0e9
	var hi: float = 0.0
	for k in range(30):
		var evs: Array = []
		if k == 0:
			evs.append(_shot_events("cue", {"kind": "rally_link", "actor": 0.0, "target": 1.0, "text": "grab"}))
		A.x = SimWrap.wrap(B.x - 600.0 + 20.0 * float(k))
		_tick_rig(evs)
		if k >= 1:
			var r_t: float = _rig._own_zoom_target(_S, 1)
			lo = minf(lo, r_t)
			hi = maxf(hi, r_t)
	B.state = "down"
	for _i in range(120):
		_tick_rig([_shot_events("cue", {"kind": "rally_end", "actor": 0.0})] if _i == 0 else [])
	_check(hi / maxf(lo, 0.0001) <= 1.01, "%s: the size target moved %.3f over the grab's hold (held: within 1%%)" % [_label, hi / maxf(lo, 0.0001)])
	stats["detail " + _label] = "size target over the hold %.4f to %.4f" % [lo, hi]
	return {}


func _rally_run(turn: bool) -> Dictionary:
	var ax: float = 60000.0
	_pose(ax, 40.0, ax + 400.0, 40.0)
	for f in _S.fighters:
		f.state = "free"
		f.vx = 0.0
	_seed_rig()
	for _i in range(150):
		_tick_rig()
	var A = _S.fighters[0]
	var B = _S.fighters[1]
	var cuts: int = 0
	var body_off: int = 0
	var chaser_off: int = 0
	var held: bool = true
	var xs: Array = []
	var turned_to: int = -1
	var turn_cut: int = 0
	var sub: int = 1
	for k in range(260):
		var evs: Array = []
		if k == 0:
			B.state = "launched"
			B.vx = 5000.0
			evs.append(_shot_events("launch", {"actor": 1.0, "target": 0.0}))
			evs.append(_shot_events("cue", {"kind": "rally_link", "actor": 0.0, "target": 1.0, "text": "send"}))
		if k == 40:
			B.state = "down"
			B.vx = 0.0
		if k == 55:
			if turn:
				A.state = "launched"
				A.vx = -5000.0
				B.state = "free"
				evs.append(_shot_events("cue", {"kind": "rally_turn", "actor": 1.0, "target": 0.0}))
				sub = 0
			else:
				B.state = "launched"
				B.vx = -5000.0
				A.x = SimWrap.wrap(B.x - 300.0)
				evs.append(_shot_events("cue", {"kind": "rally_link", "actor": 0.0, "target": 1.0, "text": "overtake"}))
		if k == 95:
			for f in _S.fighters:
				if f.state == "launched":
					f.state = "down"
					f.vx = 0.0
			evs.append(_shot_events("cue", {"kind": "rally_end", "actor": 0.0}))
		for f in _S.fighters:
			f.x = SimWrap.wrap(f.x + float(f.vx) * SplitRig.DT)
		if k < 40:
			A.x = SimWrap.wrap(B.x - 600.0)
		_tick_rig(evs)
		var cur: SplitFrame = _rig.current()
		if cur.cut:
			cuts += 1
			if k == 55 or k == 56:
				turn_cut += 1
		if k > 2 and k < 95:
			var bs = _S.fighters[sub]
			var pi: int = sub if cur.shows(sub) else 0
			var sp: Vector2 = cur.screen_pos(pi, bs.x, bs.y + CamParams.CHEST, float(bs.z))
			xs.append(sp.x / vw)
			if not _on_screen(cur, sub):
				body_off += 1
			var other = _S.fighters[1 - sub]
			if absf(SimWrap.sdx(bs.x, other.x)) < 700.0 and k > 10 and not _on_screen(cur, 1 - sub):
				chaser_off += 1
		if k >= 40 and k < 55 and _rig.solo_kind != "launch":
			held = false
		if k == 56 and turn:
			turned_to = _rig.solo_slot
	var acc: float = 0.0
	for k in range(2, xs.size()):
		if k == 53 or k == 54:
			continue   # (the link's own tick: a new send, the body's velocity steps)
		acc = maxf(acc, absf(float(xs[k]) - 2.0 * float(xs[k - 1]) + float(xs[k - 2])))
	for f in _S.fighters:
		f.state = "free"
		f.vx = 0.0
	return {"cuts": cuts, "body_off": body_off, "chaser_off": chaser_off, "held": held, "turned_to": turned_to, "turn_cut": turn_cut, "acc": acc, "ended": _rig.solo_kind == "" or _rig.solo_w < 0.999}


## The shot grammar's landscape shot (2026-10-23): the pair flies across a biome border at 480 u/s in the plain one view. Once the
## middle has stayed in the new ground SCAPE_SETTLE, the view eases out (never a fighter under SCAPE_MIN_R of the height, or his size
## before if that was smaller), tilts low and leans toward the new ground, holds and eases back: one shot, no cut, the angle never
## more than PITCH_CUT_DEG a tick, no tick over the travel bound, both fighters on the screen, and back within 2% of the same flight
## with the shot off. `hit`: a peak during the hold lets it go at once, eased.
func _landscape(hit: bool) -> Dictionary:
	var x0: float = 20000.0
	var b0: String = WorldBiomes.biomeAt(x0)
	var bx: float = x0
	while WorldBiomes.biomeAt(bx) == b0 and bx < x0 + 40000.0:
		bx += 50.0
	var runs: Array = []
	for on in [false, true]:
		_rig.landscape = on
		_pose(bx - 2400.0, 40.0, bx - 2000.0, 40.0)
		for f in _S.fighters:
			f.vx = 480.0
		_seed_rig()
		for _i in range(120):
			_tick_rig()   # (settled before the flight, as every row is)
		var zs: Array = []
		var cuts: int = 0
		var off: int = 0
		var p_step: float = 0.0
		var low: float = 0.0
		var min_px: float = 1.0e9
		var px0: float = 0.0
		var worst_travel: float = 0.0
		var prev: SplitFrame = _rig.current()
		var shot_k: int = -1
		var w_at_hit: float = -1.0
		var w_after: float = -1.0
		for k in range(600):
			for f in _S.fighters:
				f.x = SimWrap.wrap(f.x + 8.0)
			if on and hit and shot_k >= 0 and k == shot_k + 70:
				w_at_hit = _rig._scape_w
				_rig._pc_big_t = _rig.time   # a strip-worthy moment: a peak
			_tick_rig()
			var cur: SplitFrame = _rig.current()
			if on and hit and shot_k >= 0 and k == shot_k + 74:
				w_after = _rig._scape_w
			if shot_k < 0 and _rig._scape_t >= 0.0:
				shot_k = k
				px0 = minf(_apparent_px(0, prev), _apparent_px(1, prev))
			zs.append(cur.cam_z[0])
			if cur.cut:
				cuts += 1
			p_step = maxf(p_step, absf(cur.pitch - prev.pitch))
			low = minf(low, cur.pitch)
			if _rig._scape_t >= 0.0:
				min_px = minf(min_px, minf(_apparent_px(0, cur), _apparent_px(1, cur)))
			if k > 0 and not cur.cut:
				var dx: float = SimWrap.sdx(prev.cam_x[0], cur.cam_x[0]) - 8.0   # the flight's own travel is the follow's, not the shot's
				var dy: float = cur.cam_y[0] - prev.cam_y[0]
				worst_travel = maxf(worst_travel, sqrt(dx * dx + dy * dy) * cur.cam_z[0] / vw + 0.5 * absf(log(cur.cam_z[0] / maxf(prev.cam_z[0], 0.0001))))
			for i in range(2):
				if not _on_screen(cur, i):
					off += 1
			prev = cur
		runs.append({"zs": zs, "shots": _rig.scape_shots, "cuts": cuts, "off": off, "p_step": p_step, "low": low, "min_px": min_px, "px0": px0, "travel": worst_travel, "shot_k": shot_k, "w_hit": w_at_hit, "w_after": w_after})
	_rig.landscape = true
	var r0: Dictionary = runs[0]
	var r1: Dictionary = runs[1]
	var z_end0: float = float(r0["zs"][-1])
	var z_end1: float = float(r1["zs"][-1])
	var widest: float = 1.0
	for k in range(r1["zs"].size()):
		widest = minf(widest, float(r1["zs"][k]) / maxf(float(r0["zs"][k]), 0.0001))
	_check(int(r0["shots"]) == 0 and int(r1["shots"]) == 1, "%s: %d landscape shots (want 1; %d with it off)" % [_label, int(r1["shots"]), int(r0["shots"])])
	_check(int(r1["cuts"]) == int(r0["cuts"]), "%s: %d cuts (%d with it off)" % [_label, int(r1["cuts"]), int(r0["cuts"])])
	_check(float(r1["p_step"]) <= CamParams.PITCH_CUT_DEG, "%s: the angle stepped %.2f degrees in a tick" % [_label, float(r1["p_step"])])
	_check(float(r1["min_px"]) >= 0.97 * minf(CamParams.SCAPE_MIN_R * vh, float(r1["px0"])), "%s: a fighter drawn %.0f px (floor %.0f)" % [_label, float(r1["min_px"]), minf(CamParams.SCAPE_MIN_R * vh, float(r1["px0"]))])
	_check(float(r1["travel"]) <= CamParams.SCROLL_MAX, "%s: the camera travelled %.4f of the width in a tick" % [_label, float(r1["travel"])])
	_check(int(r1["off"]) == 0, "%s: a fighter off the screen for %d ticks" % [_label, int(r1["off"])])
	_check(absf(z_end1 / z_end0 - 1.0) < 0.02, "%s: not back to the flight's framing (zoom x%.3f of the same flight with it off)" % [_label, z_end1 / z_end0])
	if hit:
		_check(float(r1["w_hit"]) > 0.9 and float(r1["w_after"]) < float(r1["w_hit"]) - 0.05, "%s: the peak did not let it go (weight %.2f, then %.2f)" % [_label, float(r1["w_hit"]), float(r1["w_after"])])
	else:
		_check(widest < 0.9 and float(r1["low"]) < -1.0, "%s: no establishing frame (widest x%.3f, lowest angle %.2f)" % [_label, widest, float(r1["low"])])
	stats["detail " + _label] = "%s to %s at x %.0f, shot at tick %d, widest x%.3f, lowest angle %.2f, step %.2f, smallest fighter %.0f px (from %.0f), travel %.4f" % [b0, WorldBiomes.biomeAt(bx), bx, int(r1["shot_k"]), widest, float(r1["low"]), float(r1["p_step"]), float(r1["min_px"]), float(r1["px0"]), float(r1["travel"])]
	return {}


## World's ring turns at a calm moment (arena_turn; Rendering rebuilds the ground on its tick): the cut is on that tick, to a
## wide (every shown pane at TURN_WIDE of its size, both fighters on the screen, the picture still while the pair is still);
## after TURN_HOLD it eases back over TURN_OUT to the framing it had, with no second cut (Orb, 2026-10-22: no instant move
## without a reason; the cut in is the scene change, the way back is a move).
func _arena_turn(gap: float) -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + gap, 40.0)
	_seed_rig()
	for _i in range(240):
		_tick_rig()
	var before: SplitFrame = _rig.current()
	var z0: Array = [before.cam_z[0], before.cam_z[1]]
	var ev := SimState.FxEvent.new()
	ev.type = "arena_turn"
	ev.x = ax + gap * 0.5
	ev.amount = 10.0
	_tick_rig([ev])
	var at: SplitFrame = _rig.current()
	_check(at.cut, "%s: no cut on the turn's tick" % _label)
	var shown: Array = [true, at.shows(1)]
	for i in range(2):
		if bool(shown[i]):
			_check(float(at.cam_z[i]) < float(z0[i]) * 0.8, "%s: pane %d is not wider on the cut (%.3f from %.3f)" % [_label, i, at.cam_z[i], z0[i]])
	var off: int = 0
	var moved: float = 0.0
	var step_back: float = 0.0
	var cuts_back: int = 0
	var prev: SplitFrame = at
	var hold_n: int = int(CamParams.TURN_HOLD * 60.0)
	var back_n: int = int((CamParams.TURN_HOLD + CamParams.TURN_OUT) * 60.0) + 60
	for k in range(1, back_n):
		_tick_rig()
		var cur: SplitFrame = _rig.current()
		for i in range(2):
			if not _on_screen(cur, i):
				off += 1
			var dz: float = absf(log(float(cur.cam_z[i])) - log(float(prev.cam_z[i])))
			if k < hold_n:
				moved = maxf(moved, dz)
			else:
				step_back = maxf(step_back, dz)
		if k >= hold_n and cur.cut:
			cuts_back += 1
		prev = cur
	_check(off == 0, "%s: a fighter was off the screen for %d ticks of the turn's wide and its way back" % [_label, off])
	_check(moved < 0.002, "%s: the wide moved (zoom %.4f in a tick)" % [_label, moved])
	_check(cuts_back == 0, "%s: the way back cut %d times (it eases)" % [_label, cuts_back])
	_check(step_back <= CamParams.ZOOM_RATE_TRANS * SplitRig.DT * 1.1, "%s: the way back stepped the zoom %.4f in a tick (comfort %.4f)" % [_label, step_back, CamParams.ZOOM_RATE_TRANS * SplitRig.DT])
	var after: SplitFrame = _rig.current()
	for i in range(2):
		if bool(shown[i]):
			_check(absf(log(float(after.cam_z[i])) - log(float(z0[i]))) < 0.05, "%s: pane %d did not come back to its framing (%.3f, was %.3f)" % [_label, i, after.cam_z[i], z0[i]])
	stats["arena turn " + _label] = "split %s, zoom %.3f / %.3f to %.3f / %.3f, back to %.3f / %.3f, largest step back %.4f" % [str(bool(shown[1])), z0[0], z0[1], at.cam_z[0], at.cam_z[1], after.cam_z[0], after.cam_z[1], step_back]
	return {}


func _solo_follow() -> Dictionary:
	_S.fighters[0].ai = null
	_S.fighters[1].ai = SimState.AiState.new()
	_rig.solo_split = false
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 500.0, 40.0)
	_seed_rig()
	for _i in range(60):
		_tick_rig()
	for k in range(600):
		_pose(ax, 40.0, ax + 500.0 + float(k) * 12.0, 40.0)
		_tick_rig()
	for _i in range(120):
		_tick_rig()
	var cur: SplitFrame = _rig.current()
	_check(cur.e_slot == 0 and cur.e > 0.99, "%s: the human's pane did not take the screen (e %.2f slot %d)" % [_label, cur.e, cur.e_slot])
	_check(not bool(cur.active[1]), "%s: the AI's pane is still rendered" % _label)
	for k in range(600):
		_pose(ax, 40.0, ax + 7700.0 - float(k) * 12.0, 40.0)
		_tick_rig()
	for _i in range(120):
		_tick_rig()
	_check(_rig.sep <= 0.001, "%s: no merge on the way back" % _label)
	return {}


func _shake_panes() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 9000.0, 40.0)
	_seed_rig()
	for _i in range(200):
		_tick_rig()
	var ev := SimState.FxEvent.new()
	ev.type = "shake"
	ev.k = 20.0
	ev.x = _S.fighters[0].x
	var tk := SimState.FxEvent.new()
	tk.type = "tick"
	tk.dt = SplitRig.DT
	tk.frozen = false
	_tick_rig([ev, tk])
	var f0: float = _rig.current().shake[0]
	var f1: float = _rig.current().shake[1]
	var decay: float = pow(CamParams.SHAKE_DECAY, SplitRig.DT)
	_check(f0 > 20.0 * decay * 0.8 and f0 <= 20.0 * decay + 1e-9, "%s: near pane shake %.3f, want 80 to 100%% of %.3f (the fighter sits a little off the pane centre)" % [_label, f0, 20.0 * decay])
	_check(f1 < f0 * 0.15 and f1 > 0.0, "%s: far pane shake %.3f is not about 12%% of the near pane's %.3f" % [_label, f1, f0])
	var frozen := SimState.FxEvent.new()
	frozen.type = "tick"
	frozen.dt = SplitRig.DT
	frozen.frozen = true
	_tick_rig([frozen])
	_check(absf(_rig.current().shake[0] - f0) < 1e-9, "%s: shake decayed during a hit-stop freeze" % _label)
	for _i in range(120):
		_tick_rig()
	_check(_rig.current().shake[0] < 0.01, "%s: shake did not die away" % _label)
	return {}


func _hard_cut() -> Dictionary:
	var ax: float = 20000.0
	_pose(ax, 40.0, ax + 400.0, 40.0)
	_seed_rig()
	for _i in range(120):
		_tick_rig()
	_pose(ax + 60000.0, 40.0, ax + 60400.0, 40.0)
	var ev := SimState.FxEvent.new()
	ev.type = "relocate"
	_allow_cut_frames = 3
	_tick_rig([ev])
	_check(_rig.current().cut, "%s: the cut was not flagged" % _label)
	var f = _rig.frame(0.5)
	_check(f.cut, "%s: a cut frame was interpolated" % _label)
	for _i in range(60):
		_tick_rig()
	var fr: SplitFrame = _rig.current()
	var p: Vector2 = fr.screen_pos(0, _S.fighters[0].x, _S.fighters[0].y + CamParams.CHEST)
	_check(absf(p.x - vw * 0.5) < vw * 0.3, "%s: the camera is not on the fighters after the cut" % _label)
	return {}


## SplitFrame.project is the pinhole of Rendering's CameraRig: the same pixel for the same point, at every pitch.
func _projection_matches_the_rig() -> void:
	var vpn := SubViewport.new()
	vpn.size = Vector2i(int(vw), int(vh))
	root.add_child(vpn)
	var rig := CameraRig.new()
	vpn.add_child(rig)
	await process_frame
	var worst: float = 0.0
	var pts: Array = [Vector3(0, 0, 0), Vector3(300, 120, 0), Vector3(-800, 400, -1650), Vector3(1500, 60, 750), Vector3(-200, 900, -2850), Vector3(2400, 30, -600)]
	for pitch in [0.0, 11.0, 49.0]:
		for zoom in [0.35, 0.8, 1.3]:
			var cx: float = 91234.5
			var cy: float = 220.0
			rig.frame(cy, zoom, Vector2.ZERO, vh, pitch)
			for q in pts:
				var wx: float = cx + q.x
				var mine: Vector2 = SplitFrame.project(cx, cy, zoom, pitch, vw, vh, wx, q.y, q.z)
				var theirs: Vector2 = rig.unproject_position(Vector3(q.x, q.y, q.z))
				if not rig.is_position_behind(Vector3(q.x, q.y, q.z)):
					worst = maxf(worst, mine.distance_to(theirs))
	rig.queue_free()
	vpn.queue_free()
	stats["projection vs CameraRig"] = "worst %.4f px over 3 pitches, 3 zooms, 6 points" % worst
	_check(worst < 0.05, "SplitFrame.project differs from CameraRig by %.4f px" % worst)


## With the panes merged and everything at rest, the merged frame is the reference camera's.
func _static_equals_reference() -> void:
	_begin("merged equals the reference camera")
	_pose(20000.0, 60.0, 20400.0, 260.0)
	_seed_rig()
	var ref := SimCamera.new()
	ref.x = _S.fighters[0].x
	ref.y = 100.0
	ref.z = 0.45
	for _i in range(900):
		_S.T += SplitRig.DT
		_rig.step(_S, vw, vh)
		ref.camStep(_S, SplitRig.DT, vw, minf(vh, vw * CamParams.SIZE_ASPECT))   # (sized as the rig sizes: a 16:10 screen frames as 16:9)
	var fr: SplitFrame = _rig.current()
	var dx: float = absf(SimWrap.sdx(fr.cam_x[0], ref.x)) * ref.z
	var dy: float = absf(fr.cam_y[0] - ref.y) * ref.z
	var dz: float = absf(fr.cam_z[0] - ref.z) * vw / ref.z * 0.5
	_check(fr.mode == "merged", "merged equals reference: mode %s" % fr.mode)
	_check(dx < 0.5 and dy < 0.5 and dz < 0.5, "merged camera differs from the reference by %.3f, %.3f px and %.3f px of view width" % [dx, dy, dz])
	stats["merged vs reference camera"] = "%.4f px, %.4f px, zoom %.5f vs %.5f" % [dx, dy, fr.cam_z[0], ref.z]


# ------------------------------------------------------------------------------------------------ real matches

## The bounce row of a full-length match whose own match never bounced: the same match (pitch, setup, both on the computer) on the
## next seeds, until a fighter bounces, at most BOUNCE_SEEDS seeds in all; each stops 2 s after its first bounce. The row reads that
## seed: a bounce, and the rig's push for it. (Orb's state, 2026-12-17: seed 3 at pitch 49 lands 14 times in ten minutes and never
## bounces; the row is the rig's, the sim decides who bounces. Simulation reads its event rows the same way, e5cbb9c16.) {seed, bounce, pushes}
func _bounce_seek(seed: int, pitch: float, limit: int, setup: Dictionary) -> Dictionary:
	var keep: String = _label
	for sd in range(seed + 1, seed + BOUNCE_SEEDS):
		_begin("%s (the bounce row, seed %d)" % [keep, sd])
		WorldDefault.setForTest(String(WorldDefault.data().get("mode", "planet")), false)
		SimCore.newMatch(_S, sd, {"p1": true, "p2": true}, setup.merged({"horde": false}))
		WorldPin.arena()
		_rig.pitch_deg = pitch
		_rig.reset(_S, vw, vh)
		_S.dt = SplitRig.DT
		var n: int = 0
		var stop: int = limit
		var t: int = 0
		while t < stop and not (_S.game.ko != null and _S.game.koT > 3.0):
			SimCore.step(_S)
			var ev: Array = _S.out.fx.duplicate()
			_S.out.fx.clear()
			_S.out.feed.clear()
			t += 1
			_rig.step(_S, vw, vh, ev)
			for e in ev:
				if String(e.type) == "bounce" and int(e.actor) >= 0 and int(e.actor) < 2:
					n += 1
					if stop == limit:
						stop = mini(limit, t + 120)
		if n > 0:
			_label = keep
			return {"seed": sd, "bounce": n, "pushes": _rig.bounce_pushes}
	_label = keep
	return {"seed": -1, "bounce": 0, "pushes": 0}


func _real_match(seed: int, human: int = -1, pitch: float = 0.0, ticks: int = -1, rig_human: int = -1, setup: Dictionary = {}) -> void:
	if only != "" and not only.begins_with("real"):
		return   # --only= names a scenario row; the real matches (minutes each) run for --only=real... and for a full run
	var limit: int = ticks if ticks > 0 else match_ticks
	_begin("real match %d%s%s%s%s" % [seed, (" human %d" % human) if human >= 0 else "", (" pitch %d" % int(pitch)) if pitch > 0.0 else "", " full" if ticks > 0 else "", (" (rig sees slot %d as the human)" % rig_human if rig_human < 2 else " (rig sees two humans)") if rig_human >= 0 else ""])
	WorldDefault.setForTest(String(WorldDefault.data().get("mode", "planet")), false)   # a real match plays the data's default world (the planet since GW1b): Orb's game
	SimCore.newMatch(_S, seed, {"p1": human != 0, "p2": human != 1}, setup.merged({"horde": false}))
	WorldPin.arena()   # (and the staged rows after it play the arena again)
	_rig.pitch_deg = pitch
	_rig.reset(_S, vw, vh)
	_watch_first()
	_last_sigma = _rig.sigma_shown
	_S.dt = SplitRig.DT
	var t: int = 0
	var modes: Dictionary = {}
	var slams: int = 0
	var launches: int = 0
	var ko_seen: bool = false
	var readable_bad: int = 0
	var counted: int = 0
	var split_ticks: int = 0
	var solo_ticks: int = 0
	var last_change_t: float = -9.0
	var gaps_bad: int = 0
	var ncm: int = 0
	_jr = [null, null]
	_jr_done = []
	_jolts = []
	_lr = []
	_rushes = []
	_scan_rush_t = -9.0
	_scan_zip_until = -9.0
	_scan_prev = null
	_contact = {}
	_beamcues = {}
	_bn = []
	_bn_done = []
	_dip_ts = []
	_big_ts = []
	_dips_seen = 0
	while t < limit and not (_S.game.ko != null and _S.game.koT > 3.0):
		SimCore.step(_S)
		var ev: Array = _S.out.fx.duplicate()
		_S.out.fx.clear()
		_S.out.feed.clear()
		t += 1
		# A test-only trick: the sim is stepped with both fighters on AI, the rig sees one of them without it (a human), so the
		# hybrid launch rule's hold can be exercised in a long match.
		var saved_ai: Array = [_S.fighters[0].ai, _S.fighters[1].ai]
		if rig_human >= 0:
			if rig_human == 2:
				_S.fighters[0].ai = null
				_S.fighters[1].ai = null
			else:
				_S.fighters[rig_human].ai = null
		_rig.step(_S, vw, vh, ev)
		_tick += 1
		_watch()
		var cur: SplitFrame = _rig.current()
		_journey_tick(cur, ev)
		_jolt_tick(cur, ev)
		_launch_read_tick(cur)
		if _jolt_trace_seed == seed and float(t) / 60.0 >= _jolt_t0 and float(t) / 60.0 <= _jolt_t1:
			print("  JT %s t=%.3f mode %s solo %s/%d chase %d sep %.2f e %.2f/%d c %.0f st %d/%d | p0 cam %.0f/%.0f z %.2f rel (%.0f,%.0f) | p1 cam %.0f/%.0f z %.2f rel (%.0f,%.0f) | f0 %.0f,%.0f f1 %.0f,%.0f | mz %.3f zo %.3f/%.3f sepr %.0f slam %d u %.0f | fy %.0f/%.0f g1 %.0f z1 %.0f stt %s/%s | s0 %.0f,%.0f s1 %.0f,%.0f | fx %.0f/%.0f pin %s/%s anc %.0f/%.0f" % [_label, float(t) / 60.0, cur.mode, _rig.solo_kind, _rig.solo_slot, _rig.chase_slot, cur.sep, cur.e, cur.e_slot, cur.c.x, 1 if _S.fighters[0].state == "launched" else 0, 1 if _S.fighters[1].state == "launched" else 0, cur.cam_x[0], cur.cam_y[0], cur.cam_z[0], _scan_rel[0].x, _scan_rel[0].y, cur.cam_x[1], cur.cam_y[1], cur.cam_z[1], _scan_rel[1].x, _scan_rel[1].y, _S.fighters[0].x, _S.fighters[0].y, _S.fighters[1].x, _S.fighters[1].y, _rig._mz, _rig._zo[0], _rig._zo[1], _rig._sep_rate, _rig._slam_slot, _rig.u, _rig._fy[0], _rig._fy[1], WorldTerrain.groundY(_S, _S.fighters[1].x), float(_S.fighters[1].z), _S.fighters[0].state, _S.fighters[1].state, cur.screen_pos(0, _S.fighters[0].x, _S.fighters[0].y + CamParams.CHEST, float(_S.fighters[0].z)).x, cur.screen_pos(0, _S.fighters[0].x, _S.fighters[0].y + CamParams.CHEST, float(_S.fighters[0].z)).y, cur.screen_pos(1, _S.fighters[1].x, _S.fighters[1].y + CamParams.CHEST, float(_S.fighters[1].z)).x, cur.screen_pos(1, _S.fighters[1].x, _S.fighters[1].y + CamParams.CHEST, float(_S.fighters[1].z)).y, _rig._fx[0], _rig._fx[1], str(_rig._rush_pin[0]), str(_rig._rush_pin[1]), _rig._anchors[0].x, _rig._anchors[1].x])
		for e in ev:
			var et: String = String(e.type)
			if et in ["bounce", "left_ground", "land", "tumble_end", "journey_end"]:
				_contact[et] = int(_contact.get(et, 0)) + 1
			if _jolt_trace_seed == seed and (et == "beam_outcome" or (et == "cue" and String(e.kind).begins_with("beam_")) or et == "attack"):
				print("  BEAMEV %s t=%.3f %s %s actor %d kind %s" % [_label, float(t) / 60.0, et, String(e.kind) if et != "attack" else String(e.kind), int(e.actor), String(e.kind)])
			if et == "rush" and int(e.actor) >= 0 and int(e.target) >= 0:
				var ra = _S.fighters[int(e.actor)]
				var rt = _S.fighters[int(e.target)]
				var rd: float = absf(SimWrap.sdx(ra.x, rt.x))
				var rn: int = maxi(1, int(e.n) - _S.tick)
				_rushes.append({"d": rd, "n": rn, "v": rd / (float(rn) / 60.0), "split": _rig.sep >= 0.5, "t": float(t) / 60.0})
			if et == "beam_outcome" or et == "transform" or (et == "decisive" and (String(e.kind) == "clash" or String(e.kind) == "beam_clash")) or (et == "cue" and String(e.kind) == "beam_fire") or (et == "building_hit" and int(e.link) <= 1):
				_big_ts.append(float(t) / 60.0)
			if et == "attack" and String(e.kind) == "sig":
				_beamcues["attack_sig"] = int(_beamcues.get("attack_sig", 0)) + 1
			if et == "cue" and String(e.kind).begins_with("beam_"):
				_beamcues[String(e.kind)] = int(_beamcues.get(String(e.kind), 0)) + 1
			if et == "bounce" and int(e.actor) >= 0 and int(e.actor) < 2:
				var bf = _S.fighters[int(e.actor)]
				# One record for one episode: a body skidding over rough ground sends a burst of bounce events (five or six in 0.7 s in
				# C1's match 3), all of them the same few ticks of the same fighter, and counting each was counting one skid six times.
				var dup: bool = false
				for ob in _bn:
					if int(ob["a"]) == int(e.actor):
						dup = true
				if not dup:
					_bn.append({"a": int(e.actor), "n": 0, "wy0": 1.0e9, "wy1": -1.0e9, "sy0": 1.0e9, "sy1": -1.0e9, "hy1": 0.0, "mode": cur.mode, "solo": _rig.solo_kind, "z0": cur.cam_z[0]})
		var bi: int = 0
		while bi < _bn.size():
			var b = _bn[bi]
			var bf2 = _S.fighters[int(b["a"])]
			var pi2: int = int(b["a"]) if cur.shows(int(b["a"])) else (0 if cur.shows(0) else 1)
			var sp2: Vector2 = cur.screen_pos(pi2, bf2.x, bf2.y + CamParams.CHEST, float(bf2.z))
			b["hy1"] = maxf(float(b["hy1"]), bf2.y - WorldTerrain.groundY(_S, bf2.x))   # his height above the ground under him
			b["wy0"] = minf(float(b["wy0"]), bf2.y)
			b["wy1"] = maxf(float(b["wy1"]), bf2.y)
			b["sy0"] = minf(float(b["sy0"]), sp2.y)
			b["sy1"] = maxf(float(b["sy1"]), sp2.y)
			b["n"] = int(b["n"]) + 1
			if int(b["n"]) >= 40:
				_bn_done.append(b)
				_bn.remove_at(bi)
			else:
				bi += 1
		if rig_human >= 0:
			_S.fighters[0].ai = saved_ai[0]
			_S.fighters[1].ai = saved_ai[1]
		if trace_seed == seed and float(t) / 60.0 >= trace_t0 and float(t) / 60.0 <= trace_t1:
			var f0 = _S.fighters[0]
			var f1 = _S.fighters[1]
			var p0: Vector2 = cur.screen_pos(0, f0.x, f0.y + CamParams.CHEST, float(f0.z))
			var p1: Vector2 = cur.screen_pos(1, f1.x, f1.y + CamParams.CHEST, float(f1.z))
			print("  [%s] T %.3f th %.3f sig %d/%d u %.0f solo %s/%d chase %d anc %.3f/%.3f/%.3f/%.3f c %.0f/%.0f cut %s fa %.2f sw %s r %.4f/%.4f %s sep %.2f e %.2f slam %d rush0 %s rush1 %s p0 (%.0f,%.0f) p1 (%.0f,%.0f) x0 %.0f x1 %.0f y0 %.0f y1 %.0f z0 %.0f z1 %.0f st %s/%s vx0 %.0f cam0 %.0f/%.0f/%.3f cam1 %.0f/%.0f/%.3f" % [_label, float(t) / 60.0, cur.theta, _rig.sigma_shown, _rig.sigma_u, _rig.u, _rig.solo_kind, _rig.solo_slot, _rig.chase_slot, cur.anchor[0].x, cur.anchor[0].y, cur.anchor[1].x, cur.anchor[1].y, cur.c.x, cur.c.y, cur.cut, _rig._flip_age, _rig.split_wanted, _rig.r_now, _rig._r_merge(), cur.mode, cur.sep, cur.e, _rig._slam_slot, f0.rush != null, f1.rush != null, p0.x, p0.y, p1.x, p1.y, f0.x, f1.x, f0.y, f1.y, float(f0.z), float(f1.z), f0.state, f1.state, f0.vx, cur.cam_x[0], cur.cam_y[0], cur.cam_z[0], cur.cam_x[1], cur.cam_y[1], cur.cam_z[1]])
		if _rig.dips != _dips_seen:
			_dips_seen = _rig.dips
			_dip_ts.append(float(t) / 60.0)
		modes[cur.mode] = int(modes.get(cur.mode, 0)) + 1
		if cur.slam:
			slams += 1
		if cur.mode == "split":
			split_ticks += 1
		if cur.mode == "solo":
			solo_ticks += 1
		# readability: a fighter under 0.8 of the split line in a one-view frame, outside launches and cinematics
		if cur.mode == "merged":
			counted += 1
			var z: float = cur.cam_z[0]
			if CamParams.BODY_H * z / vh < CamParams.R_SPLIT * 0.6 and _rig.r_now > 0.0:
				readable_bad += 1
		var mct: Array = _rig.mode_change_times()
		while ncm < mct.size():
			var tt: float = float(mct[ncm])
			var why: String = String(_rig.mode_change_reasons()[ncm])
			# Trigger-driven changes keep the dwell; a shot's ending, a slam, a fighter lost off the edge and the beam trial's struggle joining an open
			# split (one view while it lasts, eased: the EP, 2026-11-28, SplitRig's struggle_one_view; Orb's state has the trial on) do not.
			if tt - last_change_t < CamParams.MODE_CHANGE_GAP - 1e-6 and not _rig.launch_decision_at(tt) and not why.contains("slam") and not why.contains("out of frame") and not why.contains("struggle"):
				gaps_bad += 1
				print("  gap %.2f s at t=%.2f: %s (previous: %s)" % [tt - last_change_t, tt, _rig.mode_change_reasons()[ncm], _rig.mode_change_reasons()[ncm - 1] if ncm > 0 else "-"])
			last_change_t = tt
			ncm += 1
	_check(gaps_bad == 0, "%s: %d layout changes closer than %.1f s" % [_label, gaps_bad, CamParams.MODE_CHANGE_GAP])
	_check(float(readable_bad) / maxf(1.0, float(counted)) < 0.02, "%s: %d of %d merged ticks show a fighter under 60%% of the split line" % [_label, readable_bad, counted])
	var mods: Array = []
	for k in modes:
		mods.append("%s %d" % [k, modes[k]])
	stats[_label] = "%d ticks: %s; layout changes %d, slams %d, cut-ins %d, panels %d (%.1f a minute, %d refused) %s" % [t, ", ".join(PackedStringArray(mods)), _rig.mode_change_times().size(), slams, _rig.cut_ins, _rig.panels, float(_rig.panels) * 3600.0 / float(maxi(t, 1)), _rig.panels_dropped, str(_rig.panel_log.map(func(e): return e[1]))]
	_check(float(_rig.cut_ins) <= float(CamParams.OV_MAX_PER_MIN) * (float(t) / 3600.0) + 2.0, "%s: %d camera-only cut-ins in %.0f s (cap %d a minute)" % [_label, _rig.cut_ins, float(t) / 60.0, CamParams.OV_MAX_PER_MIN])
	var mingap: float = 1.0e9
	var per_s: int = 0
	for qi in range(_dip_ts.size()):
		if qi > 0:
			mingap = minf(mingap, float(_dip_ts[qi]) - float(_dip_ts[qi - 1]))
		var inw: int = 0
		for qj in range(_dip_ts.size()):
			if float(_dip_ts[qj]) >= float(_dip_ts[qi]) and float(_dip_ts[qj]) < float(_dip_ts[qi]) + 1.0:
				inw += 1
		per_s = maxi(per_s, inw)
	var mt: Array = _rig.mode_change_times()
	var lay_gap: float = 1.0e9
	var lay_near: int = 0
	for qi in range(mt.size()):
		if qi > 0:
			lay_gap = minf(lay_gap, float(mt[qi]) - float(mt[qi - 1]))
		for bt in _big_ts:
			if absf(float(bt) - float(mt[qi])) <= 1.0:
				lay_near += 1
				break
	stats["layout changes " + _label] = "%d in %.0f s (%.1f a minute), the closest %.2f s apart, %d within a second of a big event (%d such events)" % [mt.size(), float(t) / 60.0, float(mt.size()) * 3600.0 / float(maxi(t, 1)), lay_gap if mt.size() > 1 else -1.0, lay_near, _big_ts.size()]
	stats["dips " + _label] = "%d brightness dips in %.0f s, the closest %.2f s apart, at most %d in any second" % [_dip_ts.size(), float(t) / 60.0, mingap if _dip_ts.size() > 1 else -1.0, per_s]
	_journey_summary()
	if not _bn_done.is_empty():
		var rise: float = 0.0
		var scr: float = 0.0
		var big: int = 0
		var seen: int = 0
		for b in _bn_done:
			var wr: float = float(b["wy1"]) - float(b["wy0"])
			var sr: float = float(b["sy1"]) - float(b["sy0"])
			rise += wr
			scr += sr
			if wr >= 0.4 * CamParams.BODY_H:
				big += 1
				if sr >= 0.5 * wr * float(b["z0"]):
					seen += 1
		stats["bounce reading " + _label] = "%d bounces watched for 40 ticks: world rise mean %.0f u (%.2f bh), screen excursion mean %.0f px (%.2f of the screen height); of %d with a rise over 0.4 bh, %d moved on the screen at least half as much as the world did" % [_bn_done.size(), rise / float(_bn_done.size()), rise / float(_bn_done.size()) / CamParams.BODY_H, scr / float(_bn_done.size()), scr / float(_bn_done.size()) / vh, big, seen]
	_jolt_summary()
	if ticks > 0 and human < 0 and rig_human < 0:
		# Bounces that rose off the ground (over half a body height above the ground under them): a body sliding up a slope has a
		# world height that rises and nothing above the ground to read, and the camera follows the ground, as it should.
		var hops: Array = _bn_done.filter(func(b): return float(b["hy1"]) >= 0.5 * CamParams.BODY_H)
		var hsum: float = 0.0
		for hb in hops:
			hsum += float(hb["sy1"]) - float(hb["sy0"])
		stats["bounce hops " + _label] = "%d hops moved %.0f px on the screen on average; %d slides left out" % [hops.size(), hsum / maxf(1.0, float(hops.size())), _bn_done.size() - hops.size()]
		if hops.size() >= 6:
			var sc: float = 0.0
			for b in hops:
				sc += float(b["sy1"]) - float(b["sy0"])
			_check(sc / float(hops.size()) >= 30.0, "%s: bounces move %.0f px on the screen on average (want at least 30; %d hops, %d slides left out)" % [_label, sc / float(hops.size()), hops.size(), _bn_done.size() - hops.size()])
	if not _rushes.is_empty():
		var ds: Array = _rushes.map(func(r): return float(r["d"]))
		var vs: Array = _rushes.map(func(r): return float(r["v"]))
		var ns: Array = _rushes.map(func(r): return float(r["n"]))
		ds.sort()
		vs.sort()
		ns.sort()
		var fast: int = 0
		var in_split: int = 0
		for r in _rushes:
			if float(r["v"]) >= 20000.0:
				fast += 1
			if bool(r["split"]):
				in_split += 1
		var q: int = _rushes.size()
		stats["rushes " + _label] = "%d (%d started in a split): distance median %.0f / 90th %.0f / max %.0f u; ticks median %d / max %d; speed median %.0f / 90th %.0f / max %.0f u/s; %d at 20,000 u/s or more" % [q, in_split, ds[q / 2], ds[mini(q - 1, int(0.9 * float(q)))], ds[q - 1], int(ns[q / 2]), int(ns[q - 1]), vs[q / 2], vs[mini(q - 1, int(0.9 * float(q)))], vs[q - 1], fast]
	if _lr.size() >= 20:
		var small: int = 0
		var tight: int = 0
		var pxs: Array = []
		for q in _lr:
			pxs.append(float(q[0]))
			if float(q[0]) < 40.0 * vh / 720.0:
				small += 1
			if float(q[1]) < 0.15:
				tight += 1
		pxs.sort()
		stats["launch read " + _label] = "%d launched-fighter ticks on screen: height median %.0f / 5th %.0f / min %.0f px (at 720p); under 40 px on %d (%.0f%%); room ahead under 0.15 of the width on %d (%.0f%%)" % [_lr.size(), pxs[pxs.size() / 2] * 720.0 / vh, pxs[int(0.05 * float(pxs.size()))] * 720.0 / vh, pxs[0] * 720.0 / vh, small, 100.0 * float(small) / float(_lr.size()), tight, 100.0 * float(tight) / float(_lr.size())]
	var sig_panels: int = 0
	for e in _rig.panel_log:
		if e[1] == "signature":
			sig_panels += 1
	if _jolt_trace_seed == seed:
		print("  SIGPANELS %s %s" % [_label, str(_rig.panel_log.filter(func(q): return q[1] == "signature").map(func(q): return "%.2f/%d" % [float(q[0]), int(q[2])]))])
	stats["beam plays " + _label] = "%s; %d signature panels" % [str(_beamcues), sig_panels]
	# One signature panel at most for each signature asked for (a clash's later beams, the swat's and the split's are not
	# signatures), and the sig attacks are all given one when the panel is free.
	_check(sig_panels <= int(_beamcues.get("attack_sig", sig_panels)), "%s: %d signature panels for %d signatures asked for" % [_label, sig_panels, int(_beamcues.get("attack_sig", 0))])
	stats["contact " + _label] = "%s; %d bounce pushes" % [str(_contact), _rig.bounce_pushes]
	if ticks > 0 and human < 0 and rig_human < 0:
		var bc: Dictionary = {"seed": seed, "bounce": int(_contact.get("bounce", 0)), "pushes": _rig.bounce_pushes}
		if int(bc.bounce) == 0:
			bc = _bounce_seek(seed, pitch, limit, setup)
			stats["bounce row " + _label] = "no bounce on seed %d; the row read seed %d: %d bounces, %d bounce pushes" % [seed, int(bc.seed), int(bc.bounce), int(bc.pushes)]
		_check(int(bc.bounce) > 0 and int(bc.pushes) > 0, "%s: no bounce in a full-length match (%s; seeds %d to %d read: %s)" % [_label, str(_contact), seed, seed + BOUNCE_SEEDS - 1, str(bc)])
	SimCore.dispose(_S)
	_S = null


## The jolt scan (Orb's two-player playtest: "the camera would jolt left and right when one of us got knocked away"). Per
## tick and per pane in view: how far the camera moved relative to its own fighter, in screen widths, beyond what the
## fighter moved himself (so a smooth follow of a fast fighter is nothing, and a camera that shifts under a fighter who
## stood still is a jolt), the zoom change (log), and the divider's step. A tick over a threshold is classified by the
## first cause that applies: a hard cut is skipped; a solo shot starting or ending or changing hands; the layout
## changing (a split opening or a merge closing, a swing, a slam); a cut-in starting or ending; a fighter launched or
## chased; the seam; otherwise "other".
const JOLT_CAM: float = 0.05       # screen widths: the change in one tick of the camera's motion relative to its fighter
const JOLT_ZOOM: float = 0.055     # ln of the zoom change in one tick
const JOLT_DIV: float = 0.05       # screen widths of divider centre motion in one tick

func _jolt_tick(cur: SplitFrame, ev: Array) -> void:
	var prev: SplitFrame = _scan_prev
	var sig: Dictionary = {"solo": _rig.solo_kind, "slot": _rig.solo_slot, "mode": cur.mode, "ov": _rig._ov_kind, "chase": _rig.chase_slot, "e": cur.e_slot}
	var fx: Array = [Vector2(_S.fighters[0].x, _S.fighters[0].y), Vector2(_S.fighters[1].x, _S.fighters[1].y)]
	# A cut-in (the camera holds a point or a close-up on purpose) is its own shot: not scanned, and the first tick after it
	# has no velocity to compare.
	if cur.cut or prev == null or _rig._ov_kind != "" or _scan_sig.get("ov", "") != "":
		_scan_ok = [false, false]
	if prev != null and not cur.cut and prev.vw == cur.vw:
		var launched: bool = false
		for k in range(2):
			if _S.fighters[k].state == "launched":
				launched = true
		for e in ev:
			if String(e.type) == "launch":
				launched = true
			elif String(e.type) == "cue":
				var ck: String = String(e.kind)
				if ck == "zip_light" or ck == "zip_heavy":
					_scan_zip_until = float(_tick) / 60.0 + maxf(float(e.dur), 20.0) / 60.0 + 0.6
				elif ck == "zip_end":
					_scan_zip_until = float(_tick) / 60.0 + 0.4
		var rushing: bool = _S.fighters[0].rush != null or _S.fighters[1].rush != null or _rig._slam_slot >= 0 or cur.mode == "slam"
		if rushing:
			_scan_rush_t = float(_tick) / 60.0
		for i in range(2):
			if not bool(cur.active[i]) or not bool(prev.active[i]) or _share(cur, i) < 0.2 or _share(prev, i) < 0.2:
				_scan_ok[i] = false   # only a pane with a real share of the screen in both frames is something the player sees
				continue
			var z: float = cur.cam_z[i]
			var dcx: float = SimWrap.sdx(prev.cam_x[i], cur.cam_x[i])
			# What the pane follows: its own fighter in a split; in one view (pane 0 draws the screen) the fighter the shot is
			# on, or the pair's midpoint.
			var mdx: Array = [SimWrap.sdx(_scan_fx[0].x, fx[0].x), SimWrap.sdx(_scan_fx[1].x, fx[1].x)]
			var mdy: Array = [fx[0].y - _scan_fx[0].y, fx[1].y - _scan_fx[1].y]
			var dfx: float = mdx[i]
			var dfy: float = mdy[i]
			if cur.sep < 0.5:
				if cur.e_slot >= 0 and cur.e > 0.5:
					dfx = mdx[cur.e_slot]
					dfy = mdy[cur.e_slot]
				else:
					dfx = 0.5 * (mdx[0] + mdx[1])
					dfy = 0.5 * (mdy[0] + mdy[1])
			# The camera's motion relative to its fighter, and how much that changed since the last tick (a jolt is a change of
			# velocity, not a velocity: a camera that keeps pace with a fast fighter is not one).
			var rvel := Vector2((dcx - dfx) * z, ((cur.cam_y[i] - prev.cam_y[i]) - dfy) * z)
			var avel := Vector2(dcx * z, (cur.cam_y[i] - prev.cam_y[i]) * z)
			var rel: float = (rvel - _scan_rel[i]).length() / vw if _scan_ok[i] else 0.0
			# A camera that holds still while a fighter stops or starts is not jolting: both the camera's own velocity and
			# its velocity relative to the fighter have to change.
			var absj: float = (avel - _scan_abs[i]).length() / vw if _scan_ok[i] else 0.0
			rel = minf(rel, absj)
			_scan_rel[i] = rvel
			_scan_abs[i] = avel
			_scan_ok[i] = true
			var dz: float = absf(log(cur.cam_z[i]) - log(prev.cam_z[i]))
			var dd: float = 0.0
			if bool(cur.active[0]) and bool(cur.active[1]) and cur.line_alpha > 0.0 and prev.line_alpha > 0.0:
				dd = (cur.c - prev.c).length() / vw
			var which: String = ""
			var val: float = 0.0
			if _rig._ov_kind != "":
				which = ""
			elif rel > JOLT_CAM:
				which = "camera"
				val = rel
			elif dz > JOLT_ZOOM:
				which = "zoom"
				val = dz
			elif dd > JOLT_DIV and i == 0 and _rig._slam_slot < 0:   # the slam's door is a divider that sweeps shut on purpose
				which = "divider"
				val = dd
			if which != "":
				var cause: String = "other"
				if float(_tick) / 60.0 < _scan_zip_until:
					cause = "zip (the cue's window)"
				elif _rig._bc_on:
					cause = "brawl drift (the centre's focus)"
				elif rushing or float(_tick) / 60.0 - _scan_rush_t < 0.25:
					cause = "rush (the approach and the slam's door)"
				elif sig["solo"] != _scan_sig.get("solo", "") or sig["slot"] != _scan_sig.get("slot", -1):
					cause = "solo shot start, end or hand-over"
				elif sig["mode"] != _scan_sig.get("mode", ""):
					cause = "layout change (%s to %s)" % [_scan_sig.get("mode", ""), sig["mode"]]
				elif sig["ov"] != _scan_sig.get("ov", ""):
					cause = "cut-in start or end"
				elif sig["chase"] != _scan_sig.get("chase", -1) or sig["e"] != _scan_sig.get("e", -1):
					cause = "chase or expanded pane changed hands"
				elif launched:
					cause = "chase (a launch or knock-back in progress)"
				elif absf(cur.cam_x[i] - SimConst.HALF) > SimConst.HALF - 400.0:
					cause = "seam"
				if _jolt_trace_seed >= 0 and float(_tick) / 60.0 >= _jolt_t0 and float(_tick) / 60.0 <= _jolt_t1:
					print("  JOLT %s t=%.3f pane %d %s %.3f cause %s share %.2f/%.2f active %s e %.3f" % [_label, float(_tick) / 60.0, i, which, val, cause, _share(cur, i), _share(prev, i), str(cur.active), cur.e])
				_jolts.append({"t": float(_tick) / 60.0, "pane": i, "what": which, "v": val, "cause": cause, "mode": cur.mode, "solo": _rig.solo_kind, "sep": cur.sep, "e": cur.e, "chase": _rig.chase_slot, "dcx": dcx, "dfx": dfx, "z": z})
	_scan_prev = cur
	_scan_sig = sig
	_scan_fx = fx


## The share of the screen pane i owns in this frame, from a coarse grid.
func _share(fr: SplitFrame, i: int) -> float:
	if not bool(fr.active[1]) and i == 1:
		return 0.0
	if not bool(fr.active[0]) and i == 0:
		return 0.0
	if not (bool(fr.active[0]) and bool(fr.active[1])):
		return 1.0
	var n: int = 0
	for gx in range(8):
		for gy in range(5):
			var w1: float = fr.weight1(Vector2((float(gx) + 0.5) * vw / 8.0, (float(gy) + 0.5) * vh / 5.0))
			if (i == 1 and w1 >= 0.5) or (i == 0 and w1 < 0.5):
				n += 1
	return float(n) / 40.0


func _jolt_summary() -> void:
	if _jolts.is_empty():
		stats["jolts " + _label] = "none over %.2f screen widths of camera motion, %.2f zoom or %.2f divider in a tick" % [JOLT_CAM, JOLT_ZOOM, JOLT_DIV]
		return
	var by: Dictionary = {}
	var worst: Dictionary = {}
	for j in _jolts:
		var key: String = "%s: %s" % [j["what"], j["cause"]]
		by[key] = int(by.get(key, 0)) + 1
		if not worst.has(key) or float(j["v"]) > float(worst[key]["v"]):
			worst[key] = j
	var parts: Array = []
	for k in by:
		var w: Dictionary = worst[k]
		parts.append("%s %d (worst %.3f at t=%.2f, %s/%s)" % [k, by[k], float(w["v"]), float(w["t"]), w["mode"], w["solo"]])
	var bins: Array = [0, 0, 0, 0]   # camera jerk (screen widths): 0.05 to 0.1, 0.1 to 0.2, 0.2 to 0.4, over 0.4
	for j in _jolts:
		if j["what"] == "camera":
			var v: float = float(j["v"])
			bins[0 if v < 0.1 else (1 if v < 0.2 else (2 if v < 0.4 else 3))] += 1
	var big: Array = _jolts.filter(func(j): return j["what"] == "camera" and float(j["v"]) >= 0.2)
	big.sort_custom(func(x, y): return float(x["v"]) > float(y["v"]))
	var bl: Array = []
	for j in big.slice(0, 5):
		bl.append("%.2f t=%.1f %s/%s %s sep %.2f e %.2f" % [float(j["v"]), float(j["t"]), j["mode"], j["solo"], j["cause"], float(j["sep"]), float(j["e"])])
	if not bl.is_empty():
		stats["biggest jolts " + _label] = " | ".join(PackedStringArray(bl))
	stats["jolt sizes " + _label] = "camera jerk 0.05 to 0.1: %d, 0.1 to 0.2: %d, 0.2 to 0.4: %d, over 0.4: %d" % bins
	stats["jolts " + _label] = "%d: %s" % [_jolts.size(), "; ".join(PackedStringArray(parts))]


## Whether fighter i is on the screen this tick, in his own pane when two are shown.
func _on_screen(cur: SplitFrame, i: int) -> bool:
	var f = _S.fighters[i]
	var pi: int = i if cur.shows(i) else (0 if cur.shows(0) else 1)
	var pos: Vector2 = cur.screen_pos(pi, f.x, f.y + CamParams.CHEST, float(f.z))
	if pos.x < 0.0 or pos.x > vw or pos.y < 0.0 or pos.y > vh:
		return false
	if cur.shows(0) and cur.shows(1):
		var w1: float = cur.weight1(pos)
		return w1 >= 0.5 if i == 1 else w1 < 0.5
	return true


## Whether UI would draw an edge pointer at fighter `who` this tick (the chip of the other slot points at him).
func _pointed(cur: SplitFrame, who: int) -> bool:
	if _jr_lay == null:
		_jr_lay = UiLayout.new()
		_jr_lay.compute(Vector2(vw, vh), false)
	var anchors: Array = []
	for k in range(2):
		var f = _S.fighters[k]
		anchors.append(cur.hud_anchor(k, f.x, f.y, float(f.z)))
	for ch in UiSplit.pointers(_jr_lay, cur.split_record(), anchors, _jr_lay.s):
		if int(ch["slot"]) == 1 - who:
			return true
	return false


## A launched fighter's journey, from the tick he is launched to the tick he is not: its length along the path, and the
## ticks the launcher and the launched were off the screen, with whether UI would have pointed at them.
func _journey_tick(cur: SplitFrame, ev: Array) -> void:
	for v in range(2):
		var f = _S.fighters[v]
		if f.state == "launched" and _jr[v] == null:
			var att: int = 1 - v
			for e in ev:
				if String(e.type) == "launch" and int(e.actor) == v and int(e.target) >= 0:
					att = int(e.target)
			_jr[v] = {"t0": float(_tick) / 60.0, "v": v, "att": att, "x0": f.x, "px": f.x, "py": f.y, "len": 0.0, "ticks": 0, "att_off": 0, "vic_off": 0, "att_nop": 0, "vic_nop": 0, "mode_chase": 0}
		var j = _jr[v]
		if j == null:
			continue
		var dx: float = SimWrap.sdx(float(j["px"]), f.x)
		var dy: float = f.y - float(j["py"])
		j["len"] = float(j["len"]) + sqrt(dx * dx + dy * dy)
		j["px"] = f.x
		j["py"] = f.y
		j["ticks"] = int(j["ticks"]) + 1
		if _rig.solo_kind == "launch" or _rig.chase_slot == v:
			j["mode_chase"] = int(j["mode_chase"]) + 1
		var a: int = int(j["att"])
		if not _on_screen(cur, a):
			j["att_off"] = int(j["att_off"]) + 1
			if not _pointed(cur, a):
				j["att_nop"] = int(j["att_nop"]) + 1
		if not _on_screen(cur, v):
			var settling: bool = not _rig._solo_decisions.is_empty() and _rig.time - float(_rig._solo_decisions[-1]) < 0.8   # the ease back after a shot
			if settling or _rig.solo_kind in ["hold", "cut", "transform", "finisher", "ko", "wreck", "intro"] or _rig._ov_kind != "" or ((cur.mode == "opening" or cur.mode == "closing") and _rig.orientation_pending()):
				j["vic_design"] = int(j.get("vic_design", 0)) + 1   # a shot that is not on him by design (the hold, a set piece)
			else:
				j["vic_off"] = int(j["vic_off"]) + 1
				if not j.has("vic_first"):
					j["vic_first"] = float(_tick) / 60.0
				j["vic_last"] = float(_tick) / 60.0
				j["vic_info"] = "%s/%d %s sep %.2f e %.2f chase %d" % [_rig.solo_kind, _rig.solo_slot, cur.mode, cur.sep, cur.e, _rig.chase_slot]
			if not _pointed(cur, v):
				j["vic_nop"] = int(j["vic_nop"]) + 1
		if f.state != "launched":
			j["net"] = absf(SimWrap.sdx(float(j["x0"]), f.x))
			_jr_done.append(j)
			_jr[v] = null


## How readable a launched fighter is while the camera follows him: his height on the screen and the room ahead of him
## (from where he is to the edge of his pane, or the screen, in the direction he is going, in screen widths). Sampled on
## every tick a fighter is launched faster than the chase's gate.
func _launch_read_tick(cur: SplitFrame) -> void:
	for v in range(2):
		var f = _S.fighters[v]
		if f.state != "launched" or sqrt(f.vx * f.vx + f.vy * f.vy) < CamParams.LAUNCH_MIN_SPEED:
			continue
		var pi: int = v if cur.shows(v) else (0 if cur.shows(0) else 1)
		var pos: Vector2 = cur.screen_pos(pi, f.x, f.y + CamParams.CHEST, float(f.z))
		if pos.x < 0.0 or pos.x > vw or pos.y < 0.0 or pos.y > vh:
			continue   # off the screen: counted as lost elsewhere
		var px: float = cur.apparent_height(pi, f.x, f.y, float(f.z))
		var dirx: float = 1.0 if f.vx >= 0.0 else -1.0
		var room: float = 0.0
		var x: float = pos.x
		while true:
			x += dirx * 0.02 * vw
			if x < 0.0 or x > vw:
				break
			if cur.shows(0) and cur.shows(1):
				var w1: float = cur.weight1(Vector2(x, pos.y))
				if ((w1 >= 0.5) if v == 1 else (w1 < 0.5)) == false:
					break
			room += 0.02
		_lr.append([px, room])


var _lr: Array = []


func _journey_summary() -> void:
	var n: int = _jr_done.size()
	if n == 0:
		return
	var lens: Array = []
	var over4k: int = 0
	var att_any: int = 0
	var vic_any: int = 0
	var att_off: int = 0
	var vic_off: int = 0
	var att_nop: int = 0
	var vic_nop: int = 0
	var ticks: int = 0
	var worst_att: int = 0
	var worst_vic: int = 0
	var vic_design: int = 0
	for j in _jr_done:
		lens.append(float(j["len"]))
		if float(j["len"]) > 4000.0:
			over4k += 1
		att_off += int(j["att_off"])
		vic_off += int(j["vic_off"])
		att_nop += int(j["att_nop"])
		vic_nop += int(j["vic_nop"])
		ticks += int(j["ticks"])
		if int(j["att_off"]) >= 6:
			att_any += 1
		if int(j["vic_off"]) >= 6:
			vic_any += 1
			print("  victim lost: %s journey from t=%.2f s, victim slot %d, %d ticks off the screen of %d, path %.0f u, off from t=%.2f to %.2f (%s)" % [_label, float(j["t0"]), int(j["v"]), int(j["vic_off"]), int(j["ticks"]), float(j["len"]), float(j.get("vic_first", 0.0)), float(j.get("vic_last", 0.0)), str(j.get("vic_info", ""))])
		worst_att = maxi(worst_att, int(j["att_off"]))
		worst_vic = maxi(worst_vic, int(j["vic_off"]))
		vic_design += int(j.get("vic_design", 0))
	var nets: Array = []
	var net_over: int = 0
	for j in _jr_done:
		nets.append(float(j["net"]))
		if float(j["net"]) > 4000.0:
			net_over += 1
	nets.sort()
	var net_mean: float = 0.0
	for q in nets:
		net_mean += float(q)
	net_mean /= float(n)
	lens.sort()
	var mean: float = 0.0
	for l in lens:
		mean += float(l)
	mean /= float(n)
	var p90: float = float(lens[mini(n - 1, int(0.9 * float(n)))])
	stats["journeys net " + _label] = "end to end: mean %.0f u (%.0f bh), median %.0f u, 90th %.0f u, %d (%.0f%%) over 4,000 u; %.1f s long on average" % [net_mean, net_mean / CamParams.BODY_H, float(nets[n / 2]), float(nets[mini(n - 1, int(0.9 * float(n)))]), net_over, 100.0 * float(net_over) / float(n), float(ticks) / 60.0 / float(n)]
	stats["journeys " + _label] = "%d launches, path mean %.0f u (%.0f bh), 90th %.0f u, longest %.0f u, %d (%.0f%%) over 4,000 u; attacker off screen %d of %d ticks (%d journeys over 0.1 s, worst %d ticks), victim lost %d ticks (%d journeys, worst %d) and %d off by design (the hold, set pieces); no UI pointer on %d attacker and %d victim off ticks" % [
		n, mean, mean / CamParams.BODY_H, p90, float(lens[n - 1]), over4k, 100.0 * float(over4k) / float(n), att_off, ticks, att_any, worst_att, vic_off, vic_any, worst_vic, vic_design, att_nop, vic_nop]


## The sim's gameplay hash after a match is the same whether or not the rig ran beside it.
func _sim_unchanged() -> void:
	var seed: int = int(seeds[0]) if not seeds.is_empty() else 3
	var hashes: Array = []
	for with_rig in [false, true]:
		var S := SimCore.createSim()
		SimCore.newMatch(S, seed, {"p1": true, "p2": true}, {"horde": false})
		var rig := SplitRig.new()
		if with_rig:
			rig.reset(S, vw, vh)
		for _i in range(1800):
			SimCore.step(S)
			var ev: Array = S.out.fx.duplicate()
			S.out.fx.clear()
			S.out.feed.clear()
			if with_rig:
				rig.step(S, vw, vh, ev)
				rig.frame(0.5)
		hashes.append(SimHash.stateHash(S).gameplay)
		SimCore.dispose(S)
	_check(hashes[0] == hashes[1], "the sim's gameplay hash changed with the rig running: %s vs %s" % [hashes[0], hashes[1]])
	stats["sim hash with and without the rig"] = "%s == %s" % [hashes[0], hashes[1]]


# ------------------------------------------------------------------------------------------------ the composite

## Draw the recorded frames through SplitView and the stand-in panes, read the picture back and look for pops.
func _replay(label: String) -> void:
	var diffs: PackedFloat64Array = PackedFloat64Array()
	var modes: Array = []
	var prev: PackedFloat32Array = PackedFloat32Array()
	var shot_at: Dictionary = {}
	var last_mode: String = ""
	var panel_shots: int = 0
	for k in range(_queue.size()):
		var fr: SplitFrame = _queue[k][0]
		if fr.mode != last_mode:
			shot_at[k + 3] = fr.mode
			last_mode = fr.mode
		if not fr.panel.is_empty() and float(fr.panel["open"]) > 0.97 and panel_shots < 2 and (panel_shots == 0 or k > int(shot_at.keys().max()) + 20):
			shot_at[k] = "panel"
			panel_shots += 1
	for k in range(_queue.size()):
		var e: Array = _queue[k]
		var fr: SplitFrame = e[0]
		if dump_label == label and k >= dump_from and k <= dump_to:
			print("  DUMP k=%d mode %s cam1 %.3f/%.3f/%.5f f1 %s cam0 %.3f" % [k, fr.mode, fr.cam_x[1], fr.cam_y[1], fr.cam_z[1], e[2], fr.cam_x[0]])
		stand_in.render_frame(fr, [e[1], e[2]])
		await RenderingServer.frame_post_draw
		var img: Image = root.get_texture().get_image()
		if shots_dir != "" and dump_label == label and k >= dump_from and k <= dump_to:
			img.save_png("%s/dump_%s_%04d.png" % [shots_dir, label.replace(" ", "_").replace("=", ""), k])
		if shots_dir != "" and shot_at.has(k):
			img.save_png("%s/split_%s_%03d_%s.png" % [shots_dir, label.replace(" ", "_").replace("=", ""), k, shot_at[k]])
		img.resize(160, 90, Image.INTERPOLATE_BILINEAR)
		var g: PackedFloat32Array = PackedFloat32Array()
		g.resize(160 * 90)
		var data: PackedByteArray = img.get_data()
		var bpp: int = 4 if img.get_format() == Image.FORMAT_RGBA8 else 3
		for q in range(160 * 90):
			g[q] = 0.299 * data[q * bpp] + 0.587 * data[q * bpp + 1] + 0.114 * data[q * bpp + 2]
		if not prev.is_empty():
			var d: float = 0.0
			for q in range(g.size()):
				d += absf(g[q] - prev[q])
			diffs.append(d / float(g.size()))
			modes.append(fr.mode)
		prev = g
	var worst: float = 0.0
	var spikes: int = 0
	for k in range(1, diffs.size() - 1):
		var ratio: float = diffs[k] / (0.5 * (diffs[k - 1] + diffs[k + 1]) + 0.5)
		var authored: bool = modes[k] == "slam" or modes[k - 1] == "slam" or modes[k + 1] == "slam" or modes[k] == "swing"
		for dk in [-1, 0, 1]:
			if not _queue[clampi(k + dk, 0, _queue.size() - 1)][0].panel.is_empty():
				authored = true   # a strip wiping open or shut is a new thing on the screen on purpose
		if not authored:
			worst = maxf(worst, ratio)
			if ratio > SPIKE:
				spikes += 1
				print("  spike %s frame %d mode %s/%s ratio %.1f diffs %.2f %.2f %.2f sep %.3f" % [label, k, modes[k - 1], modes[k], ratio, diffs[k - 1], diffs[k], diffs[k + 1], _queue[k][0].sep])
	render_spikes[label] = worst
	stats["picture " + label] = "%d frames, worst spike ratio %.2f, spikes over %.0f: %d" % [_queue.size(), worst, SPIKE, spikes]
	_check(spikes == 0, "%s: %d picture spikes (worst ratio %.1f)" % [label, spikes, worst])
	_queue.clear()
