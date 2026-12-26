class_name FlashCapture
extends RefCounted
## The capture hook for Tools' frame analyser, the half of the photosensitivity check that measures pixels
## (docs/tools/flash-check.md; the contract is at the top of tools/flash/capture-web.mjs). It exists only when the
## game is started with --flashcap, or on the web with /play/?flashcap=1 (main.gd); normal play never makes one.
##
## The page then offers
##   window.__flashcap = { ready, start(scenario, { reduced, seed }), step() -> Promise<tick>, tick, scenario, error, in_window }
## - ready: true once the scene is built and its first frame is up. The game does not run by itself in this mode: no
##   first-run card, no notice, no intro, and no tick until step() asks for one.
## - start(scenario, {reduced}): sets one of Tools' worst cases up as tools/flash/flash_worst.gd does (the same
##   seeds, the same slots human or AI, the same inputs through the real pad path, and the same few writes into the
##   sim: full ki for the beam cases, forms made ready, a tier raised, both fighters set down beside the tallest
##   tower and a blast through a row of buildings for `collapse`) and holds the sim. Scenarios: mash, clash, signature, transform, collapse, ai. An unknown one plays `ai` and says so in
##   `error`. `reduced` is the player's Reduce flashing (the flash register's reduced mode) and nothing else: Reduced motion stays off unless the page word motion=reduced asks for it (Legal RL-541).
## - step(): runs exactly one tick with that tick's inputs, draws it, and resolves with the tick when the next
##   animation frame starts, by which time the browser has shown the frame. `tick` is the tick on screen, and
##   `in_window` the flashes the register counts in its current second, for a cross-check.
##
## What it cannot do (say so wherever its clips are read):
## - It is not the game's own pacing. A tick is a frame here whatever the machine does; real play interpolates
##   between ticks at the display's rate. The frame is drawn at the end of its tick (interpolation 0.9999).
## - The crowd's run and startle cycles run on the shader's clock (TIME in crowd.gdshader), not on ticks, so between
##   two captured frames they move by however long the capture took. Nothing else in render/ or render/vfx does.
## - The picture is the page's canvas at whatever size the driver gave the window, at a device scale of 1. The hook
##   sets no size, and UI's scale follows the window.
## - The scenes are Tools' staging, not play: the writes into the sim above are made here too, so a capture match is
##   not a match the determinism tools know. The split view, the HUD and the camera are the game's own.
##
## The scenarios' rules are a copy of tools/flash/flash_worst.gd's (tools/ is not in an export). Tools' drift check
## fails when the two differ (docs/tools/flash-check.md): change them together.

const SCENARIOS: Array = ["mash", "mashcity", "clash", "signature", "signaturecity", "rushcity", "transform", "collapse", "mashdummy", "ring", "launchai", "clashcity", "signaturedummy", "blastdummy", "plumedesert", "plumeice", "plumevolc", "ai"]
const SEED: int = 12345
## Film scenes (clips for people, not Tools' worst cases; tools/clips): not in SCENARIOS, so the flash check's lists stay as sources.json has them (tools/flash/selftest.js). Which slots are the AI's (true) in each.
## `plain` is the match as the headless tools play it (AI against AI, nothing staged into it): the scene for showing in the web build what a headless tool found. Every other AI scene writes into its match.
const FILM_SCENES: Dictionary = {"beamduel": [false, false], "chase": [false, true], "chargehold": [false, true], "towers": [false, true], "plain": [true, true], "pileon1": [false, true], "pileon2": [false, false], "pileon2apart": [false, false], "pileon2scatter": [false, false]}
## The Pile-On clips (docs/rendering/pending/pileon-clips; tools/flash/sources.json pileonClips): one player or two on a scripted pad, in the mode Orb plays. Page words: planet=N and touch=N (the fixed
## first planet without them), sky=KEY (main's own). Read only in Orb's full state: a build without it is refused, or a pass would be a pass of another game. The rows the scene rests on, [file, keys]:
const PILEON: Array = ["pileon1", "pileon2", "pileon2apart", "pileon2scatter"]   # the last two: two players who part (_part), so the split screen opens; in pileon2 it never does
const PILEON_STATE: Array = [
	["data/camera/swing.json", ["pieces", "pileOnCalm"]], ["data/director/interrupts.json", ["target", "enabled"]], ["data/fight/horde.json", ["flight", "enabled"]],
	["data/biomes/roof.json", ["enabled"]], ["data/biomes/packland.json", ["enabled"]],
]
const FORM_TICKS: Array = [300, 1500]
## Which slots are the AI's (true) in each scenario.
const AI_SLOTS: Dictionary = {"mash": [false, false], "mashcity": [false, false], "clash": [false, false], "signature": [false, true], "signaturecity": [false, true], "rushcity": [false, true], "transform": [true, true], "collapse": [true, true], "ai": [true, true], "plumedesert": [false, false], "plumeice": [false, false], "plumevolc": [false, false], "mashdummy": [false, true], "ring": [false, true], "launchai": [false, true], "clashcity": [false, false], "signaturedummy": [false, true], "blastdummy": [false, true]}

var main: Node
var scenario: String = ""
var _clear_data: float = -1.0   # planet.json touchClear as the data has it (_stage_opening)
var steps: int = 0               # ticks stepped since the page loaded
var _held: Dictionary = {}       # what this hook has pressed, so a button is only sent when it changes
var _frames: int = 0
var _ready_told: bool = false
var VARIANT: int = 0                # a different run of a fixed scene: the pair set down VARIANT x 450 units further along the world (the page's start option)
var _shown_due: bool = false     # a tick was drawn last frame: its step() resolves now
const LOAD_LIMIT_MS: int = 240000   # a gen 2 planet loads in pieces after start_match: the most the hook waits for it before it reports the error
var _net_side: int = -1          # Netcode's two-sided capture: the page's net=host (0) or net=join (1), -1 without (_start_net)
var _pend: Dictionary = {}       # begin()'s arguments while the planet loads: what _finish_begin() sets up once it is made
var _load_since: int = 0         # when the wait began (Time.get_ticks_msec)
var _pads: Array = []            # the Pile-On scenes' pads, one a player (PadMix)
var _hold: Array = []            # the page's heldcam=A.B.C: the camera held where it stands at each of these ticks, until the next (_held_cam)
var _hold_at: int = -1
var _hold_fr: SplitFrame = null
var _hold_lie: Array = []        # ... and how the ground lay under it as it was held (_world_turn)
var _hold_lie_at: int = -1


func _init(m: Node) -> void:
	main = m
	JavaScriptBridge.eval("""window.__flashcap = {
		ready: false, tick: 0, scenario: '', error: '', in_window: 0, events: [], pad: [], _req: null, _want: 0, _done: 0, _waiting: [],
		start(scenario, opts) { this._req = { scenario: String(scenario), reduced: !!(opts && opts.reduced), seed: (opts && opts.seed) | 0, variant: (opts && opts.variant) | 0, skip: (opts && opts.skip) | 0, slots: (opts && Array.isArray(opts.slots)) ? opts.slots.map(String) : [] }; },
		step() { return new Promise((res) => { this._waiting.push(res); this._want += 1; }); },
		_shown(tick, inWindow) { this.tick = tick; this.in_window = inWindow; this._done += 1; const r = this._waiting.shift(); if (r) r(tick); }
	};""", true)


## Once a frame, in place of the game's own frame (main._process): resolve the step drawn last frame, take a start
## request, and run one tick if a step is waiting.
func poll() -> void:
	var host: SimHost = main.host
	if _shown_due:
		_shown_due = false
		JavaScriptBridge.eval("window.__flashcap._shown(%d, %d);" % [host.ticks, host.vfx.flashes.in_window()], true)
	_frames += 1
	if not _ready_told and _frames >= 3:
		_ready_told = true
		JavaScriptBridge.eval("window.__flashcap.ready = true;", true)
	var st = JSON.parse_string(str(JavaScriptBridge.eval("(() => { const fc = window.__flashcap; const r = fc._req; fc._req = null; return JSON.stringify({ req: r, pending: fc._want - fc._done }); })()", true)))
	if not (st is Dictionary):
		return
	if st.get("req") is Dictionary:
		begin(str(st.req.get("scenario", "")), bool(st.req.get("reduced", false)), int(st.req.get("seed", 0)), int(st.req.get("skip", 0)), int(st.req.get("variant", 0)), Array(st.req.get("slots", [])))
	if not _pend.is_empty():   # a gen 2 planet is loading in pieces: no tick runs until it is made, so no step is taken and the scene is not set up (a step then ran 0 ticks and every capture waited for ever)
		if _loading():
			if Time.get_ticks_msec() - _load_since > LOAD_LIMIT_MS:
				_load_failed()
			else:
				main.frame(SimConst.DT)   # a slice of the load (main.frame steps it and returns; the match is built the frame its planet is made)
			return
		_finish_begin()
	if int(st.get("pending", 0)) > 0:
		step()


## Set a worst case up, as tools/flash/flash_worst.gd does, and hold the sim (nothing ticks until step()).
func begin(sc: String, reduced: bool, seed: int = 0, skip: int = 0, variant: int = 0, slots: Array = []) -> void:
	RenderTileField.steady_fill = true
	VARIANT = variant
	var err: String = ""
	if not SCENARIOS.has(sc) and not FILM_SCENES.has(sc):
		err = "no scenario '%s' (%s): playing ai" % [sc, ", ".join(PackedStringArray(SCENARIOS))]
		sc = "ai"
	scenario = sc
	VfxBiome.override_biome = ""      # the plume clips force a biome for their own run only (_plume)
	var ai: Array = AI_SLOTS[sc] if AI_SLOTS.has(sc) else FILM_SCENES[sc]
	var host: SimHost = main.host
	# a pairing other than the roster's first two: the page's `slots` (two fighter ids, tools/flash/capture-web.mjs --slots), as flash_worst.gd's --slots does
	var ai_set: Dictionary = {"p1": ai[0], "p2": ai[1]}
	for i in range(2, slots.size()):
		ai_set["p%d" % (i + 1)] = sc == "ring"   # the ring's bodies past the pair fight; any other scene's stand
	var su: Dictionary = _film_setup()
	if sc == "beamduel":   # the duel starts from the page's own world words (planet, tiles), the film words on top
		var ws: Dictionary = main._match_setup(seed if seed != 0 else SEED)
		ws.merge(su, true)
		su = ws
	if slots.size() >= 2:
		su["slots"] = slots
	if PILEON.has(sc):
		su = _pileon_setup(sc, seed if seed != 0 else SEED)
		err = _pileon_state()
	_net_side = ["host", "join"].find(_page_kv("net"))   # Netcode's two-sided capture (_start_net)
	if _page_kv("net") != "":
		if _net_side < 0 or sc != "plain":
			err = "net=%s plays only as net=host or net=join, with the plain scene (the others write into the sim, which the far game would not have)" % _page_kv("net")
			_net_side = -1
		else:
			ai_set = {"p1": false, "p2": false}   # both fighters are the AI sent as presses (NetLan.capture), not the sim's own
			su["v2"] = [true, true]               # ... which the AI driver needs
	_stage_opening(sc)
	main.start_match(seed if seed != 0 else SEED, ai_set, su)   # its own setup: no intro, not filed; empty unless a film word is in the address
	_pend = {"sc": sc, "reduced": reduced, "skip": skip, "err": err, "ai": ai, "seed": seed if seed != 0 else SEED}
	_load_since = Time.get_ticks_msec()
	if not _loading():   # a gen 1 world is made whole by start_match: set up at once, as it always was
		_finish_begin()


## Netcode's two-sided capture (docs/net/plans/online-webrtc.md section 4; Tools' friend-copy-plan section 3, row 12): with the page's
## net=host|join and ping=<profile> (a NetLoopback profile; p80j when none), this match plays over a simulated network to a second game in
## this program (NetLan.capture), and the clip is one side's screen with the friend's presses arriving late and the game rolling back.
## Only with `plain`, both fighters the AI sent as presses. The reach into net/ is in render/tools/flash_capture_net.gd, a file no desktop package carries (this file is packed
## everywhere, so it names no res://net path: Legal RL-374 (1)); a build without that file or without net/ says so in `error`.
const NET_STEP := "res://render/tools/flash_capture_net.gd"


func _start_net(side: int, profile: String, seed_: int) -> String:
	if not ResourceLoader.exists(NET_STEP):
		return "net= needs a build that packs net/"
	return load(NET_STEP).start(main.host, side, profile, seed_)


## Whether the match is still being made: the sim's planet load and the panes' pieces (main.frame steps both and runs no tick meanwhile).
func _loading() -> bool:
	return main.host.loading() or not main._build_queue.is_empty()


## The wait for the planet ran out: report it as the page's error and resolve the step that waits, so capture-web.mjs stops with the message instead of waiting for ever.
func _load_failed() -> void:
	var host: SimHost = main.host
	var msg: String = "the planet did not finish loading in %d s (phase %s, %d%%)" % [LOAD_LIMIT_MS / 1000, host.load_phase(), int(host.load_progress() * 100.0)]
	_pend = {}
	JavaScriptBridge.eval("window.__flashcap.error = %s; window.__flashcap._shown(%d, 0);" % [JSON.stringify(msg), host.ticks], true)


## The rest of begin(), once the match is built: the scene's switches, the players, the skipped ticks.
func _finish_begin() -> void:
	var sc: String = _pend["sc"]
	var reduced: bool = _pend["reduced"]
	var skip: int = _pend["skip"]
	var err: String = _pend["err"]
	var ai: Array = _pend["ai"]
	var net_seed: int = int(_pend.get("seed", SEED))
	var host: SimHost = main.host
	_pend = {}
	# Camera's travel budget (off by default): the page's `budget=1`, set by tools/flash/run-pixels.mjs --budget, so a run with and without it is the same sim
	# the clip's mode is UI's Reduce flashing as well as VFX's force_reduced: main.frame copies the option into the register and the look (the calm ground), and the option defaults to ON, so without
	# this a "normal" clip was the calm look too and read pixel-identical to a reduced one (2026-10-17). Reported in `switches`; capture-web.mjs refuses a clip whose mode did not take.
	main.ui_hud.opts["reduce_flashing"] = reduced
	# Reduced motion is the player's own option, off as the game ships: the page word motion=reduced turns it on by name
	if _page_kv("motion") == "reduced":
		main.ui_hud.opts["reduced_motion"] = true
	RenderAnim.reduced_motion = bool(main.ui_hud.opts.get("reduced_motion", false))
	var applied: Dictionary = {"budget": false, "hold": false, "mergezoom": false, "reduce_flashing": bool(main.ui_hud.opts["reduce_flashing"])}   # what the hook really switched on: capture-web.mjs refuses a clip whose switch was asked for and not applied
	if main.split_view != null and _page_flag("budget"):
		main.split_view.set_travel_budget(true)
		applied["budget"] = true
	# Camera's launch hold (off by default): the page's `hold=1`, set by tools/flash/run-pixels.mjs --hold, so a run with and without it is the same sim
	if main.split_view != null and _page_flag("hold"):
		main.split_view.set_launch_hold(true)
		applied["hold"] = true
	# Camera's merge-zoom limit (off by default): the page's `mergezoom=1`, set by tools/flash/run-pixels.mjs --merge-zoom
	if main.split_view != null and _page_flag("mergezoom"):
		main.split_view.set_merge_zoom_limit(true)
		applied["mergezoom"] = true
	# Camera's analysis switches (docs/camera/panel-flash.md section 7): the page's `nocam=1` (one view from the reference camera: the compositor detached, no dip, no strip, no cut, no dissolve),
	# `nopanel=1` (no strip), `nodissolve=1` (a cut as it was), `pfo=none` or a kind list joined by + (the strips that stay shut under Reduce flashing), `mlookoff=1` (no merge lookahead). Reported in `switches`.
	if main.split_view != null:
		if _page_flag("nopanel"):
			main.ui_hud.opts["camera_panels"] = "off"
			applied["nopanel"] = true
		if _page_flag("nodissolve"):
			main.split_view.set_cut_dissolve(false)
			applied["nodissolve"] = true
		if _page_kv("pfo") != "":
			main.split_view.set_panel_flash_off([] if _page_kv("pfo") == "none" else Array(_page_kv("pfo").split("+")))
			applied["pfo"] = _page_kv("pfo")
		if _page_flag("mlookoff"):
			main.split_view.set_merge_lookahead(false)
			applied["mlookoff"] = true
		if _page_flag("nocam") and main.split_view.is_attached():
			main.split_view.detach()
			applied["nocam"] = true
	_hold = Array(_page_kv("heldcam").split(".", false)).map(func(s): return int(s))
	_hold_at = -1
	_hold_fr = null
	_hold_lie_at = -1
	if not _hold.is_empty() and main.split_view != null and main.split_view.is_attached():
		main.set("film_cam", _held_cam)
		main.film_shake = false
		applied["heldcam"] = _hold
	elif _page_flag("scenery") and main.split_view != null and main.split_view.is_attached():
		main.set("film_cam", _closed_houses)
		main.film_shake = true
		applied["scenery"] = true
	if _net_side >= 0:
		var ping: String = _page_kv("ping") if _page_kv("ping") != "" else "p80j"
		var why: String = _start_net(_net_side, ping, net_seed)
		if why != "":
			err = why
		else:
			applied["net"] = "%s %s" % ["host" if _net_side == 0 else "join", ping]
	JavaScriptBridge.eval("window.__flashcap.switches = %s;" % JSON.stringify(applied), true)
	main.started = true              # the demo's prompt is not part of a worst case
	if _page_flag("nohud"):          # clip kit: the HUD layer and the take-over prompt hidden: a picture of the world and the fighters (film only; the sim is untouched)
		main.get_node("HUD").visible = false
	host.vfx.auto_quality = false
	host.vfx.destruction_enabled = VfxLook.DESTRUCTION_DEFAULT if PILEON.has(sc) else true   # (the Pile-On clips are the game as Orb plays it, not a worst case of every effect)
	_held.clear()
	host.release_all()
	for dev in range(2):             # the hub's two-human path: each pad's first press claims the next free slot
		if not ai[dev]:
			host.hub.pad_button(dev, "back", true)
			host.hub.pad_button(dev, "back", false)
			host.take_players()
	# `skip` ticks run without a picture first (the clip then starts at tick skip + 1): the fast-forward of a window subset, the same sim as a clip that drew them
	for i in range(maxi(0, skip)):
		if scenario != "":
			drive(scenario, host.ticks, host.S)
		host.acc = SimConst.DT * 0.9999
		main.frame(SimConst.DT)
	JavaScriptBridge.eval("window.__flashcap.scenario = %s; window.__flashcap.error = %s; window.__flashcap.tick = 0;" % [JSON.stringify(sc), JSON.stringify(err)], true)


## Clip kit (tools/clips): film words in the address that set the match up, read here because main.parse_args() keeps only its own keys. `peak=1` or `tier=N`: both fighters start at that tier; `power=1` (with `flatout=N`):
## the one energy model on, when the build has it. No word, no key: the setup stays empty and the clip is the one the hook always made.
func _film_setup() -> Dictionary:
	var su: Dictionary = {}
	if _page_flag("peak"):
		su["startTier"] = 4
	elif _page_kv("tier") != "":
		su["startTier"] = clampi(int(_page_kv("tier")), 1, 4)
	if _page_kv("power") != "" and _page_kv("power") != "0" and _page_kv("power") != "off":
		su["power"] = true
		if _page_kv("flatout") != "":
			su["flatOut"] = clampf(float(_page_kv("flatout")), 3500.0, 7000.0)
	return su


## The sim's own events of the tick just run, for a clip recipe's `event` windows: [tick, type, kind, x] in window.__flashcap.events (the driver takes them with events.splice(0)). Read only; only the types a clip is cut around.
const LOG_TYPES: Array = ["launch", "crater", "building_fall", "ko", "exchange_end", "cue", "clash_draw", "beam_outcome", "tier_up", "transform", "brink_enter", "knockback", "rush", "floors_fall"]


var _ev_buf: Array = []
var _ev_hooked: bool = false


## The host drains the tick's events and then clears them (SimHost.drained, before the clear): the hook listens there and keeps the types a clip is cut around.
func _on_drained(events: Array, _lines) -> void:
	for e in events:
		if LOG_TYPES.has(e.type):
			_ev_buf.append([int(e.tick), e.type, str(e.kind), snappedf(e.x, 1.0)])


func _log_events(host: SimHost) -> void:
	if not _ev_hooked:
		_ev_hooked = true
		host.drained.connect(_on_drained)
	if not _ev_buf.is_empty():
		JavaScriptBridge.eval("window.__flashcap.events.push(...%s);" % JSON.stringify(_ev_buf), true)
		_ev_buf.clear()
	var pad: Array = _pad_rows(host)
	if not pad.is_empty():
		JavaScriptBridge.eval("(window.__flashcap.pad = window.__flashcap.pad || []).push(...%s);" % JSON.stringify(pad), true)


## What each of the first two fighters was fed this tick, for the clip kit's button strip (tools/clips/make.mjs): [tick, slot, stick x * 100, stick y * 100, flags, rsDir, rsLevel, stanceMask] (the stance mask is the shoulders held: 1 LB, 2 RB, 4 RT, 8 LT).
## flags bits: 0 light (X) 1 heavy (Y) 2 sig (B) 3 dodge 4 guardPress 5 lightHeld 6 heavyHeld 7 sigHeld 8 rsHeld 9 rsStart 10 guard 11 sprint 12 power 13 context (A) 14 contextHeld 15 special 16 powerPress 17 transform. Read only.
const PAD_BITS: Array = ["light", "heavy", "sig", "dodge", "guardPress", "lightHeld", "heavyHeld", "sigHeld", "rsHeld", "rsStart", "guard", "sprint", "power", "context", "contextHeld", "special", "powerPress", "transform"]


func _pad_rows(host: SimHost) -> Array:
	var rows: Array = []
	for slot in range(mini(2, host.S.fighters.size())):
		var it = host.S.fighters[slot].input
		if it == null:
			continue
		var fl: int = 0
		for b in range(PAD_BITS.size()):
			if it.get(PAD_BITS[b]):
				fl |= 1 << b
		rows.append([host.ticks, slot, int(round(float(it.get("mx")) * 100.0)), int(round(float(it.get("my")) * 100.0)), fl, int(it.get("rsDir")), int(it.get("rsLevel")), int(it.get("stanceMask"))])
	return rows


## A switch of the page's own URL (`budget=1`, `hold=1`). main.parse_args() keeps only the keys of main.URL_ARGS, so the hook reads location.search itself.
func _page_kv(key: String) -> String:
	for pair in str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?").split("&", false):
		var kv: PackedStringArray = pair.split("=", true, 1)
		if kv[0] == key and kv.size() > 1:
			return kv[1]
	return ""


func _page_flag(key: String) -> bool:
	for pair in str(JavaScriptBridge.eval("location.search", true)).trim_prefix("?").split("&", false):
		var kv: PackedStringArray = pair.split("=", true, 1)
		if kv[0] == key and kv.size() > 1 and kv[1] == "1":
			return true
	return false


## Exactly one tick, drawn at its end. The frame is on screen when the next animation frame starts (poll).
func step() -> void:
	var host: SimHost = main.host
	var before: int = host.ticks
	if scenario != "":
		drive(scenario, host.ticks, host.S)
	if not _ev_hooked:
		_ev_hooked = true
		host.drained.connect(_on_drained)   # the clip kit's event log (read only), connected before the first tick it should hear
	host.acc = SimConst.DT * 0.9999    # one tick's time short of a tick: the frame below runs one tick and draws its end
	main.frame(SimConst.DT)
	steps += 1
	_log_events(host)
	if main.film_cam.is_valid():
		_probe_shown(host)
	if steps == 1:   # what main.frame copied from the option on the first tick: the register's flag and the look's, which capture-web.mjs checks against the clip's mode
		JavaScriptBridge.eval("window.__flashcap.mode = %s;" % JSON.stringify({"reduce_flashing": host.vfx.reduced_flashing, "flash_calm": PaneWorld.flash_calm, "reduced_motion": host.vfx.reduced_motion}), true)
	if host.ticks != before + 1:
		JavaScriptBridge.eval("window.__flashcap.error = %s;" % JSON.stringify("a step ran %d ticks, not one (an overlay or a pause holds the game)" % (host.ticks - before)), true)
	_shown_due = true


# ------------------------------------------------------------------ the scenarios (tools/flash/flash_worst.gd)

## A tap: down for the first two ticks of every `gap`, shifted by `phase`.
static func _tap(t: int, gap: int, phase: int) -> bool:
	return ((t + phase) % gap) < 2


func _btn(dev: int, name: String, down: bool) -> void:
	var k: String = "%d:%s" % [dev, name]
	if down == _held.has(k):
		return
	if down:
		_held[k] = true
	else:
		_held.erase(k)
	main.host.hub.pad_button(dev, name, down)


func _stick(dev: int, x: float) -> void:
	var k: String = "%d:stick" % dev
	var v: float = signf(x)
	if _held.get(k, 0.0) == v:
		return
	_held[k] = v
	main.host.hub.pad_stick(dev, v, 0.0)


## The clash: both human, ki kept full, a signature and its answer from range, so beams meet more than once and inside the measured window.
## Since sig-off-face (rulings-2026-12-20 sections 5 and 7: RT + B is the plain B) the signature is the stick's beam held to its top: RB and the
## right stick toward the rival, held for the top stage's ticks (its ladder by its power, ownMove.stageTicks), then let go. Two beams let go
## together don't meet as an answer, so the second is the answer: 10 ticks after the first is let go, the other presses RB toward the shooter
## (the stick's fire-back while the beam's window is open; with the beam trial on, Orb's state, its own beam, held 20 ticks and let go,
## meeting the first in the air). The stick is the pad's, read on the screen: each fighter's push toward the rival starts as the world's way and turns over once if the
## game reads it as away (its hold not taken two ticks in), then holds. Nothing for the first 90 ticks (a clip's first 60 frames count no
## change); then every 250 ticks the shooter and the answer, the shooter taking turns; the last 70 of each they walk apart if near, so the
## next is from range. The same in tools/flash/flash_worst.gd.
func _clash(t: int, S: SimState) -> void:
	for f in S.fighters:
		f.ki = 100.0
	var c: int = maxi(0, t - 90) / 250
	var u: int = (t - 90) % 250
	var on: bool = t >= 90 and u < 180
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	if t >= 90 and u >= 180 and absf(dx) < 900.0:
		_stick(0, -signf(dx))
		_stick(1, signf(dx))
	else:
		_walk(S, 1500.0)
	var a: int = c % 2   # the shooter, taking turns
	var A = S.fighters[a]
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[maxi(1, DirBeamMove.stageCount(A)) - 1]) + 2
	for d in range(2):
		var f = S.fighters[d]
		var o = S.fighters[1 - d]
		var h0: int = 0 if d == a else hold + 10   # the hold's first tick
		var h1: int = hold if d == a else hold + 30   # ... and its let-go
		var holding: bool = on and u >= h0 and u < h1
		var sk: String = "%d:sign" % d
		if not _held.has(sk):
			_held[sk] = 1.0
		if holding and u == h0 + 2 and (d == a or DirBeamSpace.on()) and DirStick._g(f, DirStick.ST_ON) == 0:   # (a hold is due: the shooter's, or the answer's own beam with the trial on; the trial off, the answer is the fire-back, no hold)
			_held[sk] = -float(_held[sk])   # read as away: the screen's right is the other way for this fighter
			holding = false   # (a tick let go, then pushed again)
		var ws: float = signf(SimWrap.sdx(f.x, o.x)) * float(_held[sk])
		_btn(d, "rb", holding)
		_rstick(d, ws if holding else 0.0)


## The right stick, along x (the strike stick: its beam with RB held), sent only when it changes.
func _rstick(dev: int, x: float) -> void:
	var k: String = "%d:rstick" % dev
	var v: float = signf(x)
	if _held.get(k, 0.0) == v:
		return
	_held[k] = v
	main.host.hub.pad_stick_right(dev, v, 0.0)


func _walk(S: SimState, near: float) -> void:
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)   # b minus a: positive when fighter 1 is to the right
	var far: bool = absf(dx) > near
	_stick(0, signf(dx) if far else 0.0)
	_stick(1, -signf(dx) if far else 0.0)


## The inputs and the staging for tick t of a scenario.
func drive(sc: String, t: int, S: SimState) -> void:
	match sc:
		"pileon1", "pileon2", "pileon2apart", "pileon2scatter":      # the Pile-On clips: each player on his own scripted pad (PadMix)
			main.host.film_in = _pileon_in(S, sc, t)
		"beamduel":     # Camera's film scene: both charge, a signature, the answer, the beam struggle (_duel)
			_duel(t, S)
		"mash":         # both human, walking into reach and mashing light, with a heavy now and then
			_mash(t, S)
		"mashcity":     # the same, in the re-laid city, set down beside its tallest tower
			if t == 0:
				_to_the_city(S)
			_mash(t, S)
		"clash":
			_clash(t, S)
		"signature":    # player one firing the signature on a cycle against the AI
			_signature(t, S)
		"signaturecity":    # the same, started beside the tallest tower
			if t == 0:
				_to_the_city(S)
			_signature(t, S)
		"rushcity":    # player one sprints along the front street past the towers, turning every 150 ticks
			if t == 0:
				_to_the_city(S)
			_rush(t, S)
		"transform":    # AI against AI, the form made ready for both three times
			_ready_forms(S, t, [60, 500, 1000])
		"collapse":     # AI against AI, a blast through a row of buildings every 150 ticks
			_stage_collapse(S, t)
		"clashcity":    # the clash, started beside the tallest tower
			if t == 0:
				_to_the_city(S)
			_clash(t, S)   # the clash's own staging (the stick's beam held to its top and its answer; RT + B is the plain B since sig-off-face)
		"signaturedummy":    # player one fires the signature on a cycle at the idle dummy, beside the tallest tower
			if t == 0:
				_to_the_city(S)
			_signature(t, S)
		"blastdummy":   # player one mashes the energy blast point-blank on the idle dummy
			_blast_dummy(t, S)
		"mashdummy":  # player one against the idle training dummy: mash, burst, energy mash, blast, launcher chain
			_mash_dummy(t, S)
		"ring":         # player one against the ring: the AI and his guards
			_ring(t, S)
		"chase":        # clip kit (tools/clips): player one launches the AI, then taps X at it while it is in the air (the chase tap, its hang and its carry)
			_chase(t, S)
		"chargehold":   # clip kit: player one closes to within 6 body heights of the rival, holds the right stick toward him for 60 ticks and lets go, every 240 ticks (the stick's charged strike)
			_chargehold(t, S)
		"towers":       # clip kit: beside the tallest tower, player one launches the AI east through the row of towers (with `peak=1&power=1` words: the top-power launch)
			_towers(t, S)
		"launchai":     # player one launches the AI
			_launch_ai(t, S)
		"plumedesert":    # a desert crater's plume, at the close framing (Legal's fx07)
			_plume(t, S, "desert")
		"plumeice":       # an ice-sheet impact's plume
			_plume(t, S, "ice_sheet")
		"plumevolc":      # a volcanic impact's plume, with its steady ember chips
			_plume(t, S, "volcanic")
		"ai":           # the real AI match, forms readied at 300 and 1500, a tier raised at 900
			if "_bb_pb" in main.host and not main.host._bb_pb.is_empty():
				return   # a playback of a saved match (the black box page patch) is that match, with nothing staged into it
			_ready_forms(S, t, FORM_TICKS)
			if t == 900:
				S.fighters[0].tier = 3.0
			if t == 1200:
				S.fighters[1].stage[1] = 2
	# a variant of a fixed scene is a different run of it (Legal RL-131): the pair set down 450 units further along the world for each step of the variant (another place, another
	# scenery, another camera phase); 0 is the scene as it was
	if t == 0 and VARIANT != 0:
		_apply_variant(S, VARIANT)


## Both human, walking into reach and mashing light every 4 ticks each (staggered), with a heavy now and then.
func _mash(t: int, S: SimState) -> void:
	_walk(S, 250.0)
	_btn(0, "west", _tap(t, 4, 0))
	_btn(1, "west", _tap(t, 4, 2))
	_btn(0, "north", t % 37 < 2)
	_btn(1, "north", t % 41 < 2)


## P1 fires the signature on a cycle against the AI. Since sig-off-face (RT + B is the plain B) the signature is the stick's beam held to its top, as in
## _clash: RB and the right stick toward the rival, held for the top stage's ticks and a little more (the push turns over once if the game reads it as
## away, three ticks lost), then let go. From tick 20, every 150 ticks, so the first beam's outcome is inside the signature window (ticks 61 to 180);
## the light tapped in the rest of each. The same in render/tools/flash_capture.gd and tools/flash/flash_worst.gd.
func _signature(t: int, S: SimState) -> void:
	_walk(S, 1800.0)
	var f = S.fighters[0]
	f.ki = 100.0
	var u: int = (t - 20) % 150
	var hold: int = int((DirBeamMove.cfg().stageTicks as Array)[maxi(1, DirBeamMove.stageCount(f)) - 1]) + 6
	var holding: bool = t >= 20 and u < hold
	if not _held.has("0:sign"):
		_held["0:sign"] = 1.0
	if holding and u == 2 and DirStick._g(f, DirStick.ST_ON) == 0:
		_held["0:sign"] = -float(_held["0:sign"])   # read as away: the screen's right is the other way for this fighter
		holding = false   # (a tick let go, then pushed again)
	_btn(0, "rb", holding)
	_rstick(0, signf(SimWrap.sdx(f.x, S.fighters[1].x)) * float(_held["0:sign"]) if holding else 0.0)
	_btn(0, "west", t >= 20 and u >= hold + 40 and _tap(t, 6, 0))


## Player one sprints.
func _rush(t: int, S: SimState) -> void:
	# P1 sprints (stick held, dodge held: the sprint) along the front street, turning every 150 ticks so the run stays in the city; the AI fights him
	_stick(0, 1.0 if (t / 150) % 2 == 0 else -1.0)
	_btn(0, "lt", true)


## Player one against the idle training dummy (Legal RL-139: a mash-on-the-dummy scene for each fighter, in both modes), on a cycle of 600 ticks: the light mashed at the fastest tap
## (every 4 ticks), the medium mashed, the light held (the burst), the light mashed with energy held (RB: the energy mash in reach), the blast (energy held, the heavy), then a heavy
## to launch (the heavy tapped every 45 ticks from tick 480 of the cycle: with energy on one heavy is planned as a knock back as often as a launch, so a single tap no longer launched, GW1a) and the light after it (the launcher chain). Ki kept full; he walks to the dummy and stays in reach.
func _mash_dummy(t: int, S: SimState) -> void:
	_walk_in(S, 200.0)
	S.fighters[0].ki = 100.0
	var u: int = t % 600
	_btn(0, "rb", u >= 300 and u < 480)
	_btn(0, "west", (u < 120 and _tap(t, 4, 0)) or (u >= 240 and u < 300) or (u >= 300 and u < 420 and _tap(t, 4, 0)) or (u >= 500 and _tap(t, 6, 0)))
	_btn(0, "north", u >= 120 and u < 240 and _tap(t, 6, 0))
	_btn(0, "east", (u >= 420 and u < 480 and u % 30 < 12) or (u >= 480 and u % 45 < 8))


## Player one against the ring, the AI and his guards: the light mashed, the medium now and then, the signature once in a cycle of 300.
func _ring(t: int, S: SimState) -> void:
	_walk_in(S, 250.0)
	S.fighters[0].ki = 100.0
	var u: int = t % 300
	_btn(0, "rt", u >= 200 and u < 260)
	_btn(0, "east", u >= 203 and u < 215)
	_btn(0, "west", (u < 200 or u >= 260) and _tap(t, 4, 0))
	_btn(0, "north", t % 53 < 2)


## Player one launches the AI: a heavy every 45 ticks against the real AI (in the 1,800 ticks of the seed it launches the AI twice and is launched once; a launch is rare).
func _towers(t: int, S: SimState) -> void:
	if t == 0:
		_to_the_city(S)
	_launch_ai(t, S)


func _chase(t: int, S: SimState) -> void:
	_launch_ai(t, S)
	_btn(0, "west", String(S.fighters[1].state) == "launched" and _tap(t, 6, 0))


func _chargehold(t: int, S: SimState) -> void:
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	var u: int = t % 240
	if u < 120:
		_stick(0, signf(dx) if absf(dx) > 450.0 else 0.0)
		main.host.hub.pad_stick_right(0, 0.0, 0.0)
	elif u < 180:
		_stick(0, 0.0)
		main.host.hub.pad_stick_right(0, signf(dx), 0.0)
	else:
		_stick(0, 0.0)
		main.host.hub.pad_stick_right(0, 0.0, 0.0)


func _launch_ai(t: int, S: SimState) -> void:
	_walk_in(S, 250.0)
	S.fighters[0].ki = 100.0
	_btn(0, "east", t % 45 < 8)


## Player one goes to the other fighter and stops in reach (the other is the AI's or the dummy's): he walks, and sprints (dodge held) when a launch has sent them 900 units or more apart.
func _walk_in(S: SimState, near: float) -> void:
	var dx: float = SimWrap.sdx(S.fighters[0].x, S.fighters[1].x)
	_stick(0, signf(dx) if absf(dx) > near else 0.0)
	_btn(0, "lt", absf(dx) > 900.0)


## Player one mashes the energy blast (energy held, the heavy tapped every 10 ticks) point-blank on the idle training dummy, ki kept full: the flames and the burn of a blast at close range,
## again and again (Legal RL-141: a mashed blast on the dummy).
func _blast_dummy(t: int, S: SimState) -> void:
	_walk_in(S, 120.0)
	S.fighters[0].ki = 100.0
	_btn(0, "rb", true)
	_btn(0, "east", _tap(t, 10, 0))


## The pair set down again `variant` x 450 units along the world from where the scene put them.
## A crater's plume in a biome at the close framing (Legal's fx07: a staged desert crater, an ice impact and a volcanic impact, in both modes): the pair stands 220 units apart on flat ground and the second
## is thrown down onto it every 150 ticks (a slam and the crater it digs), the biome forced for the run (World's fine ids are not in every match; VfxBiome.override_biome). The same in
## tools/flash/flash_worst.gd and render/tools/flash_capture.gd (the drift check).
func _plume(t: int, S: SimState, biome: String) -> void:
	if t == 0:
		VfxBiome.override_biome = biome
		for i in range(2):
			var f = S.fighters[i]
			f.x = SimWrap.wrap(2250.0 * SimConst.PS + (-110.0 if i == 0 else 110.0))
			f.y = WorldTerrain.groundY(S, f.x) + 10.0
			f.vx = 0.0
			f.vy = 0.0
			f.tier = 3.0
	if t % 150 == 30:
		var tg = S.fighters[1]
		tg.y = WorldTerrain.groundY(S, tg.x) + 300.0
		DirLaunch.doLaunch(S, S.fighters[0], tg, {"ux": 0.25, "uy": -0.97, "name": "SLAM DOWN"}, 2600.0, false)


func _apply_variant(S: SimState, variant: int) -> void:
	for f in S.fighters:
		f.x = SimWrap.wrap(f.x + 450.0 * float(variant))
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.vx = 0.0
		f.vy = 0.0


## The transform scene keeps the opening it was written on (planet.json touchClear off, as WorldPin.oldOpening does; the web export leaves that class out). With window 9b's opening band the two lock in
## one brawl from tick 420 and take no further form, so the scene played 2 transforms of its 4. Memory only, before the match is made; every other scene has the data's own opening. The same in
## tools/flash/flash_worst.gd and render/tools/flash_capture.gd (the drift check).
func _stage_opening(sc: String) -> void:
	var cfg: Dictionary = WorldPlanet.cfg()
	if _clear_data < 0.0:
		_clear_data = float(cfg.get("touchClear", 0.0))
	var want: float = 0.0 if sc == "transform" else _clear_data
	if float(cfg.get("touchClear", 0.0)) != want:
		cfg["touchClear"] = want
		WorldPlanet.forget()


func _ready_forms(S: SimState, t: int, ticks: Array) -> void:
	if ticks.has(t):
		for f in S.fighters:
			f.act.formReady = true


## At the start of a match the nearest building is far off the screen: both fighters are set down beside the tallest
## tower, so the blasts that follow are in view.
func _to_the_city(S: SimState) -> void:
	var tall = null
	for b in S.buildings:
		if b.alive and (tall == null or b.h > tall.h):
			tall = b
	if tall == null:
		return
	for i in range(2):
		var f = S.fighters[i]
		f.x = SimWrap.wrap(tall.x - 900.0 + 60.0 * float(i))
		f.y = WorldTerrain.groundY(S, f.x) + 10.0
		f.vx = 0.0
		f.vy = 0.0


func _stage_collapse(S: SimState, t: int) -> void:
	if t == 0:
		_to_the_city(S)
		return
	# A blast from tick 90 and every 150 after it, and its second 3 ticks later: a blast cannot finish a standing building (stages.json leaveFrac leaves a tenth
	# for the next), and the re-laid city's buildings are tall (thousands of hit points), so the blast is doubled, and aimed at the front row (the plane's row: a blast reaches only the buildings near it in depth).
	var u: int = t - 90
	if u < 0 or (u % 150 != 0 and u % 150 != 3):
		return
	var front: Array = []
	for b in S.buildings:
		if b.alive and b.row == WorldStructures.PLANE_ROW:
			front.append(b)
	if front.is_empty():
		return
	var cx: float = S.fighters[0].x
	front.sort_custom(func(a, b): return absf(SimWrap.sdx(cx, a.x)) < absf(SimWrap.sdx(cx, b.x)))
	var k: int = (u / 150) % maxi(1, front.size() / 3)
	var b0 = front[mini(front.size() - 1, k * 3)]
	S.fighters[0].tier = 3.0
	WorldStructures.explode(S, b0.x, WorldTerrain.groundY(S, b0.x) + 40.0, 800.0, S.fighters[0])


# ------------------------------------------------------------------ film scene: the beam duel (Camera; docs/camera/pending/clip-scenes)
# Both charge, P1 fires a right-stick beam (RB held, the stick at the rival for BD_HOLD ticks, let go: the way a player fires since beams moved off B), P2 answers
# and the real beam struggle runs. The answer: as main stands, a fire-back put in P2's queue as the beam leaves (a write into the sim, like the other scenes' ki and
# set-downs); with the beam trial on (DirBeamSpace), P2's own stick beam four ticks after P1's, the only answer the trial takes. Both are held at one height until
# both have let go, so two level beams are on one line. Words: bdshot=1|2|3 the film camera's framing (absent
# or 0: the game's own camera), bdgap the pair's distance (1000), bdalt their height over the higher of the two grounds (300), bdx P1's x
# (the seed's start), bdcity=1 set down beside the tallest tower first. The HUD is hidden for the scene.

const BD_CHARGE_TO: int = 70   # both charge from the start; P1 presses on this tick
const BD_HOLD: int = 14         # ticks the stick is held before it is let go (stage 1, as beam_trial_check holds it)
const BD_ANSWER: int = 4        # P2 answers this many ticks after: after the beam leaves (queued), or after P1's press (the trial)
var _bd_tb: int = -1           # the tick P1's beam left
var _bd_shot: int = 1
var _bd_t0: float = -1.0
var _bd_mid: Vector2 = Vector2.ZERO


func _kvf(key: String, d: float) -> float:
	var v: String = _page_kv(key)
	return float(v) if v != "" else d


func _duel(t: int, S: SimState) -> void:
	var host: SimHost = main.host
	var A = S.fighters[0]
	var D = S.fighters[1]
	if t == 0:
		_bd_shot = int(_kvf("bdshot", 0.0))
		if _page_kv("bdcity") == "1":
			_to_the_city(S)
		if _page_kv("bdx") != "":
			A.x = SimWrap.wrap(_kvf("bdx", 0.0))
		D.x = SimWrap.wrap(A.x + _kvf("bdgap", 1000.0))
		for f in [A, D]:
			f.y = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, D.x)) + _kvf("bdalt", 300.0)
			f.vx = 0.0
			f.vy = 0.0
			f.ki = 100.0
			f.act.v2 = true   # the stick's act path
		main.get_node("HUD").visible = false
		if _bd_shot > 0:
			main.set("film_cam", _film)   # a dynamic set: with Camera's main.gd and sim_host.gd hunks (docs/camera/pending/clip-scenes) it takes, without them it is a no-op and the hook still compiles
		_bd_tb = -1
		_bd_t0 = -1.0
	var trial: bool = DirBeamSpace.on()
	if t <= BD_CHARGE_TO + BD_ANSWER + BD_HOLD:
		var yc: float = maxf(WorldTerrain.groundY(S, A.x), WorldTerrain.groundY(S, D.x)) + _kvf("bdalt", 300.0)
		for g in [A, D]:
			g.y = yc
			g.vy = 0.0
	if _bd_tb < 0 and S.beams.size() > 0:
		_bd_tb = t
	if not trial and _bd_tb >= 0 and t == _bd_tb + BD_ANSWER:
		SimAct.push(D, SimAct.SIG, 0, 0, S.tick)   # P2 fires back as the beam leaves: the fronts meet, the struggle starts
	var ins: Array = []
	for k in range(2):
		var f = A if k == 0 else D
		var o = D if k == 0 else A
		var i := SimIntent.new()
		i.charge = t < BD_CHARGE_TO
		var r: int = t - (BD_CHARGE_TO + BD_ANSWER * k)
		if (k == 0 or trial) and r >= 0 and r <= BD_HOLD:
			i.charge = false
			i.rsDir = SimStrikeRead.RIGHT if SimWrap.sdx(f.x, o.x) >= 0.0 else SimStrikeRead.LEFT
			i.rsMask = DirStick.RB
			i.stanceMask = DirStick.RB
			i.rsAim = DirBeamSpace.sectorTo(S, f, o)
			i.rsStart = r == 0
			i.rsHeld = r < BD_HOLD
			i.rsRelease = r == BD_HOLD
		ins.append(i)
	host.set("film_in", ins)


static func _ss(x: float) -> float:
	var u: float = clampf(x, 0.0, 1.0)
	return u * u * u * (u * (u * 6.0 - 15.0) + 10.0)


## The frame's camera put where the shot wants it: the world point (wx, wy) at (u, v) of the screen, zoom z, pitch p.
func _place(fr: SplitFrame, wx: float, wy: float, wz: float, u: float, v: float, z: float, p: float) -> void:
	var cx: float = wx
	var cy: float = wy - 0.2 * fr.vh / z
	for k in range(8):
		var q: Vector2 = SplitFrame.project(cx, cy, z, p, fr.vw, fr.vh, wx, wy, wz)
		cx = SimWrap.wrap(cx + (q.x - u * fr.vw) / z)
		cy -= (q.y - v * fr.vh) / z
	fr.cam_x[0] = cx
	fr.cam_y[0] = cy
	fr.cam_z[0] = z
	fr.pitch = p


func _film(fr: SplitFrame, S: SimState, a: float) -> void:
	var tt: float = float(main.host.ticks) + a
	if _bd_t0 < 0.0:
		_bd_t0 = tt
	var t: float = tt - _bd_t0
	var A = S.fighters[0]
	var D = S.fighters[1]
	var dx: float = SimWrap.sdx(A.x, D.x)
	var span: float = maxf(absf(dx), 300.0)
	var mid := Vector2(SimWrap.wrap(A.x + dx * 0.5), (float(A.y) + float(D.y)) * 0.5 + CamParams.CHEST)
	# the subjects' point, eased: the fighters hardly move, and the camera never takes a step from them
	if _bd_mid == Vector2.ZERO or t < 1.0:
		_bd_mid = mid
	else:
		_bd_mid = Vector2(SimWrap.wrap(_bd_mid.x + SimWrap.sdx(_bd_mid.x, mid.x) * 0.06), lerpf(_bd_mid.y, mid.y, 0.06))
	var fz: float = (float(A.z) + float(D.z)) * 0.5
	var u: float = _ss((t - 62.0) / 70.0)   # held on the charge, the move as he fires, settled as the beams lock; the struggle is held still
	var fit: float = fr.vw / span
	var dir: float = signf(dx) if dx != 0.0 else 1.0
	match _bd_shot:
		1:   # low and side-on, the ground along the bottom, a slow push in and drift
			var z: float = fit * lerpf(0.70, 0.79, u)
			var wx: float = SimWrap.wrap(_bd_mid.x + dir * span * lerpf(0.03, -0.03, u))
			_place(fr, wx, _bd_mid.y, fz, 0.5, lerpf(0.62, 0.60, u), z, lerpf(0.0, 3.0, u))
		2:   # high and wide, looking down on the town under them, craning down a little and easing in
			var z: float = fit * lerpf(0.58, 0.68, u)
			_place(fr, _bd_mid.x, _bd_mid.y, fz, 0.5, lerpf(0.30, 0.35, u), z, lerpf(17.0, 11.0, u))
		_:   # tight on P1 charging, across to P2 charging, then pulling back to both as the beams meet
			var tight: float = 2.3
			var wide: float = fit * 0.70
			var ax := Vector2(float(A.x), float(A.y) + CamParams.CHEST)
			var dpt := Vector2(float(D.x), float(D.y) + CamParams.CHEST)
			var c: float = _ss((t - 36.0) / 30.0)    # across, P1 to P2
			var w: float = _ss((t - 100.0) / 50.0)   # back, to both
			var hx: float = SimWrap.wrap(ax.x + SimWrap.sdx(ax.x, dpt.x) * c)
			var hy: float = lerpf(ax.y, dpt.y, c)
			var lift: float = sin(PI * c) * 0.35   # the move across opens a little in its middle, so it reads as a move and not a whip
			var zt: float = tight * (1.0 - lift)
			var z: float = exp(lerpf(log(zt), log(wide), w))
			var wx: float = SimWrap.wrap(hx + SimWrap.sdx(hx, _bd_mid.x) * w)
			var wy: float = lerpf(hy, _bd_mid.y, w)
			var su: float = lerpf(0.5 - 0.12 * dir, 0.5 + 0.12 * dir, c)
			_place(fr, wx, wy, fz, lerpf(su, 0.5, w), lerpf(0.52, 0.58, w), z, lerpf(-1.0, 4.0, w))
	fr.focus_z[0] = fz
	fr.mode = "merged"
	fr.sep = 0.0
	fr.e = 0.0
	fr.e_slot = -1
	fr.share = 0.0
	fr.sliver = 0.0
	fr.active = [true, false]
	fr.panel = {}
	fr.fade = 0.0
	fr.flash = 0.0
	fr.line_alpha = 0.0
	fr.gap = 0.0
	fr.shake = PackedFloat64Array([0.0, 0.0])
	fr.many_off = []
	fr.cut = t < 1.0


# ------------------------------------------------------------------ the Pile-On clips and the two page words that find a reading's cause

## The match the Pile-On menu starts, on the fixed first planet or the page's own, and a pad a player. A player's pad is keyed by the clip's seed, so the same seed is the same fight at any picture size.
func _pileon_setup(sc: String, seed: int) -> Dictionary:
	var su: Dictionary = WorldDefault.apply({"horde": true, "v2": [true, true], "assists": [[], []], "aiLevel": "medium"}, seed, true)
	if _page_kv("planet") != "":
		su["planet"] = int(_page_kv("planet"))
		su["touch"] = int(_page_kv("touch")) if _page_kv("touch") != "" else 3
	_pads = [PadMix.new(0, seed * 31)]
	if sc != "pileon1":
		_pads.append(PadMix.new(1, seed * 31 + 7))
	return su


## What the two pads hold at tick t. Each pad is asked once a tick: it remembers its last press, so a second ask in the same tick would swallow the blow.
func _pileon_in(S: SimState, sc: String, t: int) -> Array:
	var held: Array = [_pad_intent(S, _pads[0], t), _pad_intent(S, _pads[1], t) if _pads.size() > 1 else null]
	if sc != "pileon2apart" and sc != "pileon2scatter":
		return held
	return [_part(S, sc, 0, t, held[0]), _part(S, sc, 1, t, held[1])]


## Two players who part on purpose (2026-12-13: until then no clip had ever read a parting). Only the flying changes; a player who isn't parting or coming back does what his pad holds.
##   pileon2apart    every 8 s the two fly apart for 1.6 s, fight their own enemies for 3 s, come back for 2 s and fight on together
##   pileon2scatter  each by himself, every second and a half: one time in five he breaks away left, one in five right, one in ten up; over 60 body heights apart, both come back
func _part(S: SimState, sc: String, s: int, t: int, held: SimIntent) -> SimIntent:
	var me = S.fighters[s]
	var other = S.fighters[1 - s]
	if me.out or other.out or t < 60:
		return held
	var dx: float = SimWrap.sdx(me.x, other.x)
	var home: Array = [signf(dx) if dx != 0.0 else -1.0, clampf((other.y - me.y) / 400.0, -1.0, 1.0), absf(dx) > 900.0]
	var go: Array = []
	if sc == "pileon2apart":
		var q: int = t % 480
		if q < 96:
			go = [-1.0 if s == 0 else 1.0, 0.35 if s == 0 else -0.1, q > 8]
		elif q >= 276 and q < 396 and absf(dx) > 220.0:
			go = home
	elif absf(dx) > 4500.0:
		go = home
	else:
		var u: float = SimRng.keyed(int(_pads[0].seed / 31) * 97 + s, "part", t / 90)
		if u < 0.4:
			go = [-1.0 if u < 0.2 else 1.0, 0.2, true]
		elif u < 0.5:
			go = [0.2 if s == 0 else -0.2, 1.0, true]
	if go.is_empty():
		return held
	var i := SimIntent.new()
	i.mx = go[0]
	i.my = go[1]
	i.dash = go[2]
	return i


## "" when the build's data holds every row the scene rests on (PILEON_STATE), else what is off: capture-web.mjs stops on it.
func _pileon_state() -> String:
	var off: Array = []
	for e in PILEON_STATE:
		var v = JSON.parse_string(FileAccess.get_file_as_string("res://" + String(e[0])))
		for k in e[1]:
			v = v.get(k) if v is Dictionary else null
		if not (v is bool and v):
			off.append("%s %s" % [e[0], ".".join(PackedStringArray(e[1]))])
	return "" if off.is_empty() else "a Pile-On clip is read in Orb's full state (node tools/orb-state.mjs <tree> before the export); this build has off: %s" % ", ".join(PackedStringArray(off))


## `heldcam=A.B.C`: from tick A the camera stays where it stood then, from B where the rig has it at B, and so on, while the match, the effects and the ground go on as they would: what a reading still
## counts then is not the camera's doing. The rig itself runs on untouched, so the fight is the clip's own, tick for tick. Never the rig's own frame changed: on a cut it hands out its live one
## (SplitFrame.lerp_frames). The way the world is turned stays the match's (place). A held picture has no shake.
func _held_cam(fr: SplitFrame, _S: SimState, _a: float) -> void:
	var at: int = -1
	for h in _hold:
		if main.host.ticks >= int(h):
			at = int(h)
	if at < 0:
		return
	if at != _hold_at:
		_hold_at = at
		_hold_fr = fr.duplicate()
		_hold_fr.cut = false
	var f: SplitFrame = _hold_fr.duplicate()
	f.place = fr.place
	main.split_frame = f


## `scenery=1`: the same camera, shake and all, over the world alone: no body, shadow, effect, beam, particle or interface, and no house opened or cut down before a fighter (_probe_shown hides the rest).
func _closed_houses(fr: SplitFrame, _S: SimState, _a: float) -> void:
	var f: SplitFrame = fr.duplicate()
	f.cutaway = [{"request": false}, {"request": false}]
	main.split_frame = f


## After a frame is made and before it is drawn. Scenery alone: everything that isn't the world is hidden. Camera held: a player in the fight whose chest is in no view goes in window.__flashcap.lost as
## [tick, seat], so a low reading with nobody in the picture can be told from a calm one.
func _probe_shown(host: SimHost) -> void:
	if _hold.is_empty():
		if main.film_shake:
			main.get_node("HUD").visible = false
			for p in main.all_panes():
				for v in p.fighter_views + p.shadows + p.fallen_views + p.other_views + p.other_shadows:
					v.visible = false
				for nd in [p.vfx_layer, p.beams, p.particles]:
					nd.visible = false
		return
	var f: SplitFrame = main.split_frame
	if _hold_at < 0 or f == null:
		return
	_world_turn(host, f)
	var lost: Array = []
	var a: float = host.alpha()
	for k in range(mini(2, host.S.fighters.size())):
		if host.S.fighters[k].ai != null or (host.S.hordeOn and host.S.fighters[k].out):
			continue
		var seen: bool = false
		for i in range(2):
			if f.shows(i):
				var at: Vector2 = f.screen_pos(i, host.fighter_x(k, a), host.fighter_pose(k, a).y + CamParams.CHEST, host.fighter_z(k, a))
				var mine: bool = not f.shows(1 - i) or (f.weight1(at) > 0.5) == (i == 1)
				seen = seen or (mine and Rect2(0.0, 0.0, f.vw, f.vh).has_point(at))
		if not seen:
			lost.append([host.ticks, k])
	if not lost.is_empty():
		JavaScriptBridge.eval("(window.__flashcap.lost = window.__flashcap.lost || []).push(...%s);" % JSON.stringify(lost), true)


## How far the world has turned under the held camera since it was held: [tick, degrees] a frame in window.__flashcap.turn. The fight's line turns on the planet as two fighters fly apart, and everything drawn turns
## with it (`place`, which a held camera leaves alone: the bodies are placed by it too), so a held picture is not a still one there. The ground as it is drawn at the camera's own column, against how it lay then, as
## one angle: a line that only slid along itself hasn't turned.
func _world_turn(host: SimHost, f: SplitFrame) -> void:
	var tg = main.pane._tiles
	if tg == null or tg.field == null or host.S.frame == null:
		return
	var lie: Array = tg.field.frame_at(f.cam_x[0], RenderTileGround._shown_frame(host.S))
	if _hold_lie_at != _hold_at:
		_hold_lie_at = _hold_at
		_hold_lie = lie
	var d: float = 0.0
	for i in range(3):
		d += ((lie[i] as Vector3) - (_hold_lie[i] as Vector3)).length_squared()
	JavaScriptBridge.eval("(window.__flashcap.turn = window.__flashcap.turn || []).push([%d, %.2f]);" % [host.ticks, rad_to_deg(2.0 * asin(minf(1.0, sqrt(d / 8.0))))], true)


## Encounter's mixed pad (docs/director/runs/56cf49b9/roof-row/zz_rawide.gd.txt), as it is: four presses a second, 60 in 100 light, 20 medium, 20 heavy; defends half the blows due, by guard, a late guard or
## a dodge, and goes for a wind-up it has seen for 12 ticks. Every draw is keyed by the pad's seed and the tick: no draw is taken from the match's stream.
class PadMix:
	var seat: int = 0
	var seed: int = 1
	var plans: Dictionary = {}
	var seen: Dictionary = {}
	var last_press: int = -1000

	func _init(p_seat: int, p_seed: int) -> void:
		seat = p_seat
		seed = p_seed


func _pad_near(S: SimState, seat: int):
	var a = S.fighters[seat]
	var best = null
	var bd: float = INF
	for k in range(SimHorde.seats, S.fighters.size()):
		var M = S.fighters[k]
		if M.out or M.hd == null or M.hd.phase == 6:
			continue
		var d: float = DirBands.dist(a, M)
		if d < bd:
			bd = d
			best = M
	return best


func _pad_intent(S: SimState, p: PadMix, t: int) -> SimIntent:
	var i := SimIntent.new()
	var a = S.fighters[p.seat]
	if a.out or a.hd == null or a.hd.phase == 7:
		return i
	var M = _pad_near(S, p.seat)
	var reach: float = DirHorde.lungeReach(S)
	if M != null:
		var dx: float = SimWrap.sdx(a.x, M.x)
		if DirBands.dist(a, M) > reach * 0.7:
			i.mx = 1.0 if dx > 0.0 else -1.0
			i.my = clampf((M.y - a.y) / 400.0, -1.0, 1.0)
			i.dash = absf(dx) > 1500.0
	var target = null
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if f.out or f.hd == null or f.hd.phase != 3 or S.horde.mark[k] != p.seat:
			continue
		var key: int = k * 1000003 + f.hd.at
		if not p.seen.has(key):
			p.seen[key] = t
			var how: int = 0
			if SimRng.keyed(p.seed, "pad.defend", key) < 0.5:
				var u: float = SimRng.keyed(p.seed, "pad.how", key)
				how = 1 if u < 0.6 else (2 if u < 0.8 else 3)
			p.plans[key] = [how, f.hd.at]
		if t - int(p.seen[key]) >= 12 and target == null:
			target = f
	for key in p.plans.keys():
		var pl: Array = p.plans[key]
		var due: int = int(pl[1]) - S.tick
		if due < -3:
			p.plans.erase(key)
			continue
		match int(pl[0]):
			1:
				if due <= 10:
					i.guard = true
					i.guardPress = due == 10
			2:
				if due == 4:
					i.guard = true
					i.guardPress = true
			3:
				if due == 6:
					i.dodge = true
	if i.guard or i.dodge:
		return i
	if t - p.last_press >= 15 and M != null and (DirBands.dist(a, M) <= reach or target != null):
		p.last_press = t
		if SimRng.keyed(p.seed, "pad.wide", t) < 0.1:
			return i
		if target != null:
			i.mx = 1.0 if SimWrap.sdx(a.x, target.x) > 0.0 else -1.0
		var u: float = SimRng.keyed(p.seed, "pad.button", t)
		if u < 0.6:
			i.light = true
		elif u < 0.8:
			i.heavy = true
		else:
			i.sig = true
	return i
