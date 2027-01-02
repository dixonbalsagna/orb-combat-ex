class_name UiSimBridge
## The read-only bridge from the live sim to the HUD: copies what the greybox sim exposes today (stance, tier, charge,
## momentum, the prototype's ego meters, hiding) into the HUD's view models, and builds the planet strip's data.
## It only READS the sim state S. Wear regions, brink and the other spec-wounds events do not exist in the sim yet:
## they reach the HUD through hud.consume_all(events) when Simulation's wear slice lands (docs/architecture/wounds-plan.md S1).
##
## The prototype's "ki" is the HUD's Charge, and its unlabelled "power" bar is Momentum, drawn as the partial next tier pip.

const ROLE_EGO: Dictionary = {"hero": "anguish", "villain": "menace"}

## Roster ids (lower case) whose readout profile is a stand-in's alias rather than the real profile of the same id. The real Protagonist has a Respect
## meter, a portrait pack and a rally card the sim does not drive; the stand-in's meter is the sim's anguish. So the stand-in keeps reading as it does
## today, and the rename changes words only. Drop the row when the real fighter replaces the stand-in (docs/ui/hud-spec.md section 46).
const STAND_IN_PROFILES: Dictionary = {"protagonist": "stand_in_protagonist"}


## The readout profile id for a fighter's roster id.
static func profile_id(roster_id) -> String:
	var k: String = str(roster_id).to_lower()
	return str(STAND_IN_PROFILES.get(k, k))


## Readout profile ids and names for the current fighters, by roster id (f.id: the sim's name may be a mirror arm's label and, from the rename on,
## is the id too). The name is the roster id; the HUD looks up the words a player reads (UiData.display_name).
static func fighters(S) -> Array:
	UiData.set_name_mode("horde" if bool(S.hordeOn) else "")   # the names a player reads are the match's own: the pack's body is Pack fighter in a Pile-On, and a match never starts with the last match's mode
	var ids: Array = []
	var names: Array = []
	for f in S.fighters:
		ids.append(profile_id(f.id))
		names.append(str(f.id))
	return [ids, names]


## The live ticks for which the brawl's launcher still rests on fighter f (0: a launch is ready on him), or -1 when the brawl is off or the sim has no such slot. A READ ONLY copy
## of DirBrawl.launcherRest: that one sizes the fighter's director slots on the way (`_g` calls `_size`, which resizes f.act.dirI, a field the gameplay hash includes), so calling it
## from here changed the hash when an intro played (determinism.gd --intro, tick 60). This reads the slot only if it is already there, from the sim's own constant and config.
## The launcher's rest in seconds, from the director's data (launcher.restS), 0 when the brawl is off.
static func _launcher_rest_total() -> float:
	if _launch_at() < 0 or not DirBrawl.on():
		return 0.0
	return float((DirBrawl.cfg().get("launcher", {}) as Dictionary).get("restS", 0.0))


static func _launcher_rest_ticks(S, f) -> int:
	return _rest_ticks(S, f, _launch_at(), DirBrawl.on())


## The launcher's slot in a fighter's director ints: DirBrawl's LAUNCH_AT, or -1 when this build has none. A script's constants never change, and get_script_constant_map() builds the whole
## dictionary each call (25 us), so it is asked once (UiFast off asks every time, as before).
static var _launch_slot: int = -2


static func _launch_at() -> int:
	if UiFast.on and _launch_slot != -2:
		return _launch_slot
	var cmap: Dictionary = (DirBrawl as GDScript).get_script_constant_map()
	_launch_slot = int(cmap["LAUNCH_AT"]) if cmap.has("LAUNCH_AT") else -1
	return _launch_slot


## `slot` is _launch_at() and `brawl_on` DirBrawl.on(), both read once for the whole patch rather than for each fighter.
static func _rest_ticks(S, f, slot: int, brawl_on: bool) -> int:
	if slot < 0 or not brawl_on:
		return -1
	if not ("act" in f) or not ("dirI" in f.act):
		return -1
	var at: int = int(f.act.dirI[slot]) if f.act.dirI.size() > slot else 0
	if at <= 0:
		return 0
	var rest_s: float = float((DirBrawl.cfg().get("launcher", {}) as Dictionary).get("restS", 0.0))
	return maxi(0, int(round(rest_s * 60.0)) - (int(round(float(S.T) * 60.0)) - at))


## Whether this body lies knocked out by their rival's own blow: DirExchange.ownKo (Encounter's own-ending; hashed state, so both PCs agree and a taken-back K.O. takes it with it). False while the sim has no such
## method, and in a Pile-On. Looked for once.
static var _own_ko: int = -1


static func own_ending_ko(S, f) -> bool:
	if _own_ko < 0:
		_own_ko = 0
		for mt in (DirExchange as GDScript).get_script_method_list():
			if str(mt["name"]) == "ownKo":
				_own_ko = 1
	return _own_ko == 1 and bool((DirExchange as GDScript).call("ownKo", S, f))


## How the match stands, for hub.set_result: read from the state and nothing else.
static func result(S) -> Dictionary:
	var r := {"ended": SimCore.ended(S), "winner": -1, "winners": [], "ko": [], "out": [], "name": ""}
	if S.hordeOn:
		r["horde_end"] = ["", "cleared", "down", "time"][int(S.horde.over)]
		r["horde_down"] = [S.fighters[0].hd.phase == 7, S.fighters[1].hd.phase == 7]
		r["wave"] = int(S.horde.wave)
	elif S.stage != null and S.stage.cross:
		for f in SimStage.bodies(S):
			var slot: int = int(str(f.keys).substr(1)) - 1
			if f.out:
				r["ko"].append(slot)
				if int(S.stage.over) < 0:
					r["out"].append(slot)
			if int(S.stage.over) >= 0 and SimCross.team(f) != int(S.stage.over):
				r["winners"].append(slot)
			if own_ending_ko(S, f):
				r["own"] = true
				r["flying"] = str(f.state) == "launched"
		r["winners"].sort()
		if not (r["winners"] as Array).is_empty():
			r["winner"] = int(r["winners"][0])
	elif S.game.ko != null and S.fighters.size() == 2:
		var lost: int = 0 if S.fighters[0] == S.game.ko else 1   # (two bodies: a match of more is a horde or a 2v2)
		r["ko"] = [lost]
		r["winner"] = 1 - lost
		r["winners"] = [1 - lost]
		r["name"] = str(S.fighters[1 - lost].name)
		r["own"] = own_ending_ko(S, S.game.ko)
		r["flying"] = str(S.game.ko.state) == "launched"
	return r


## A Pile-On seat's body now, from the director's own read (DirHorde.stage: 0 over half, 1 half or less, 2 a quarter or less, 3 last legs), for the plate's words; 0 for a pack body, outside a Pile-On, or with the plate's steps off. A read: it writes nothing and sizes nothing.
static func _horde_stage(S, i: int) -> int:
	if not bool(S.hordeOn) or i >= SimHorde.seats or not UiData.feature("horde_plate_stage"):
		return 0
	return DirHorde.stage(S.fighters[i])


## Copy per-fighter state into the HUD. Call once per tick or per frame; it writes only to the HUD's models.
## What LT does for a thrown player now (docs/design/the-skid.md §2): "open" it would dig, "dig" it is digging, "" nothing, outside a skid, before the waits are over, flat after a fall,
## getting up or knocked out. A read.
static func _skid_step(S, f) -> String:
	if not S.skidOn or f.skd == null or f.hp <= 0.0 or not SimSkid.skidding(f) or not SimSkid.opened(f) or f.skd.fallT > 0 or f.skd.stopT > 0:
		return ""
	return "dig" if f.skd.dig else "open"


static func patch(hud: UiHud, S, input_hub = null) -> void:
	var move_names: Array = []
	var launch_slot: int = _launch_at()
	var brawl_on: bool = launch_slot >= 0 and DirBrawl.on()
	var drilled: int = 0 if DirThrower.on(S) else -1   # the player of Combat's practice thrower: player one (the thrower is the last in the list)
	var rest_total: float = _launcher_rest_total() if brawl_on else 0.0
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		if "sigName" in f:
			move_names.append(UiData.display_text(str(f.sigName)))   # today the move's name; from the rename on its key (PROTAGONIST.SIG), read as the name
		var tier: int = int(f.tier)
		var into: float = 0.0
		if tier < 4:
			into = clampf((float(f.power) - 25.0 * float(tier - 1)) / 25.0, 0.0, 1.0) * 100.0
		var ego_name: String = ROLE_EGO.get(str(f.role), "respect")
		var ego: float = float(f.menace) if ego_name == "menace" else float(f.anguish)
		var wear: Dictionary = {}
		if "wear" in f:
			# S1's fixed-point wear (units of 1/6000 of a wear point per region): the crown thins smoothly from it.
			for r in range(mini(4, f.wear.size())):
				wear[["head", "core", "arms", "legs"][r]] = float(f.wear[r]) / 6000.0
		var lp: Dictionary = {}
		var rest_ticks: int = _rest_ticks(S, f, launch_slot, brawl_on)
		if rest_ticks >= 0:
			lp["launcher_ready"] = rest_ticks == 0
			lp["launcher_rest_left"] = float(rest_ticks) / 60.0
			if rest_total > 0.0:
				lp["launcher_rest_total"] = rest_total
		if not lp.is_empty():
			var lm: UiFighterModel = hud.hub.model(i)
			# A launcher that is ready and still ready (or whose rest has not moved) leaves the model as it is: the patch would set the values it already holds.
			var same: bool = UiFast.on and lm != null and lm.launcher_known and lm.launcher_ready == lp["launcher_ready"] and lm.launcher_rest_left == lp["launcher_rest_left"] 				and (not lp.has("launcher_rest_total") or lm.launcher_rest_total == lp["launcher_rest_total"])
			if not same:
				hud.hub.patch(i, lp)
		hud.hub.patch(i, {
			"name": str(f.id), "ai": f.ai != null or (drilled >= 0 and i != drilled),   # (the practice thrower has no sim AI; to the HUD he is the computer)
			"skid": _skid_step(S, f), "frozen": S.dirS.stop > 0.0, "practice": i == drilled, "stance": int(f.stance), "tier": tier, "momentum": into,
			"charge": float(f.ki), "hidden": bool(f.hidden), "charging": str(f.state) == "charging", "flung": str(f.state) == "launched", "floored": str(f.state) in ["down", "dropped", "juggled"],
			"ego": ego, "aura": str(f.aura), "wear": wear,
			# A form is ready while the sim says so (f.act.formReady, I2a): the prompt does not wait for, or depend on, the transform_ready event.
			"horde_stage": _horde_stage(S, i),
			"avail_transform": bool(f.act.formReady) if "act" in f else false,
			# ... and it can be taken only between exchanges, on the ground or charging, with nobody out (SimExchange._transforms' own condition).
			"last_stand_left": float(f.lastStandLeft) / 60.0 if "lastStandLeft" in f else 0.0,   # the sim's own count of live ticks left (SimFighter.sigFree), 60 to the second
			"stance_mask": int(f.input.stanceMask) if (f.input != null and "stanceMask" in f.input) else 0,   # the held stance buttons (the layout's resolved mask; the AI's is 0 until its stance slice)
			"energy": int(f.act.mode) == 1 if "act" in f else false,   # the intent's mode: 1 while the mode control is held (or latched on a toggle)
			"rs_held": bool(f.input.rsHeld) if (f.input != null and "rsHeld" in f.input) else false,   # full_sign
			"form_free": S.dirS.ex == null and S.game.ko == null and (str(f.state) == "free" or str(f.state) == "charging"),
		})
	if S.hordeOn:
		var count = S.horde.get("count")   # Encounter's: the run's own count of waves; null until it has one
		hud.hub.horde_total = int(count) if count != null else 0
	if S.hordeOn:   # which of Pile-On's bodies are in: each one's own away flag (cues mark only a change, and a rollback sends none)
		var in_run: Array = []
		for f in S.fighters:
			in_run.append(not f.out)
		hud.hub.set_horde_in(in_run)
	var windows: Array = beat_windows(S)
	for i in range(mini(2, windows.size())):
		hud.hub.patch(i, {"beats": windows[i]})
	hud.hub.set_result(result(S))
	hud.hub.set_move_names(move_names)
	hud.hub.set_clash_mid(clash_mid(S))   # the beam struggle's meeting point (-1 until Encounter's park is applied)
	var w = S.world
	if UiFast.on:
		hud.hub.set_damage(int(w.structuresLost), int(w.craters))
	else:
		hud.hub.consume({"type": "world", "structures": int(w.structuresLost), "craters": int(w.craters)})
	hud.set_many_foes(bool(S.hordeOn) or S.fighters.size() > 2)   # more than one opponent: a pack, or two against two
	patch_input(hud, input_hub)   # the arming, when the host passes its input hub (SimHost.hub)
	planet_map(hud, S)


## The arming, from Controls' input hub (read-only: `armed_stance`, `armed_share`, `energy_latched` per slot): an armed stance (Full touch: a tap arms it for the
## next blow, 90 ticks) is in the intent's mask but is not held, so the badge says NEXT BLOW with a ring that runs down. `stance_armed` is the share left, and
## stays a little above 0 for as long as a stance is armed: the share reaches exactly 0.0 on the last tick before the lapse while the arming still counts, so
## the test is `armed_stance != 0`, never `share > 0`. Energy's latch is not an arming (the stance is simply energy); nothing is patched for it here.
## `hub` is the host's SimInputHub (SimHost.hub); null does nothing.
static func patch_input(hud: UiHud, hub) -> void:
	if hub == null:
		return
	if hub.has_method("auto_target_of"):
		for slot in range(2):
			hud.follow_auto_target(slot, hub.auto_target_of(slot))   # both stick clicks flip it mid-match: the Settings row follows
	for slot in range(mini(2, hud.hub.models.size())):
		var armed: int = int(hub.armed_stance(slot))
		if UiFast.on and armed == 0 and hud.hub.models[slot].stance_armed == 0.0:
			continue   # nothing armed and the badge already says so: the patch would set the value it holds
		# The share is read only for an armed stance (it is unused otherwise): one lookup less a slot.
		var share: float = maxf(float(hub.armed_share(slot)), 0.02) if armed != 0 else 0.0
		hud.hub.patch(slot, {"stance_armed": share})


## Seconds to contact of every pending blow in the running exchange, per fighter struck (the beat ring): the director's `strike` and `chainStrike` beats
## not yet done and within UiBeatRing.LEAD of landing. A strike by the attacker (role A) or the defender (role D) lands on the other fighter. Reads only.
static func beat_windows(S) -> Array:
	var out: Array = [[], []]
	var ex = S.dirS.ex
	if ex == null:
		return out
	for b in ex.beats:
		if b.done or (b.op != "strike" and b.op != "chainStrike"):
			continue
		var attacker_a: bool = true if b.op == "chainStrike" else (str(b.args.a) == "A")
		var target = ex.D if attacker_a else ex.A
		var slot: int = S.fighters.find(target)
		var to_go: float = float(b.t) - float(ex.t)
		if slot >= 0 and slot < 2 and to_go >= -0.02 and to_go <= UiBeatRing.LEAD:
			out[slot].append(to_go)
	return out


## The mix of a fighter's last presses for the Show recipe option (the host's `hud.recipe_fn`): SimPressRead.classify's mix_long, or {} while the
## sim has no press log for him (it has not been added to the fighter yet). A stub until the alchemist exists.
static func recipe(S, slot: int) -> Dictionary:
	if slot < 0 or slot >= S.fighters.size():
		return {}
	var f = S.fighters[slot]
	if "pressLog" in f and f.pressLog is Array:
		return SimPressRead.classify(f.pressLog, int(S.tick)).get("mix_long", {})
	return {}


## Feed lines drained from S.out.feed by the host. Pass each line as the host appends it to its own list.
static func feed(hud: UiHud, lines: Array) -> void:
	for l in lines:
		hud.hub.feed_line(float(l.t), str(l.tag), str(l.sub))


## The planet strip's data. cam_x and cam_w are the reference camera's centre and its view width in world units.
## The beam struggle's meeting point (Clash.mid: 0 at the first fighter's hands, 1 at the second's; -1 when there is no struggle or the field is not there yet). Read only.
static func clash_mid(S) -> float:
	if S == null or S.game == null:
		return -1.0
	var c = S.game.clash if "clash" in S.game else null
	if c == null:
		return -1.0
	var v = c.get("mid") if c is Object or c is Dictionary else null
	return float(v) if v != null else -1.0


## What the strip needs of the world changes rarely, and the full list of buildings is walked to get it: the fallen buildings' x (the strip draws a mark for each; its layer redraws only when
## their number changes), and the biome segments (a constant). A planet of hundreds of buildings made that walk a visible share of a phone's frame. With UiFast on the list is kept for the
## sim object, the building count and the sim's own count of structures lost, and looked at again every STRIP_DEAD_MS regardless (a planet turn or the campaign's wear change buildings
## without that count moving), so a mark that is not a battle's can lag by at most a quarter of a second.
const STRIP_DEAD_MS := 250
static var _strip_for: int = 0
static var _strip_n: int = -1
static var _strip_lost: int = -1
static var _strip_ms: int = 0
static var _strip_dead: Array = []
static var _strip_segs: Array = []
static var _aura_color: Dictionary = {}


static func _fallen(S) -> Array:
	var dead: Array = []
	for b in S.buildings:
		if not b.alive:
			dead.append(float(b.x))
	return dead


static func _segments() -> Array:
	var segs: Array = []
	for s in WorldBiomes.SEG:
		segs.append([float(s[0]), float(s[1]), str(s[2])])
	return segs


static func strip_data(S, cam_x: float, cam_w: float) -> Dictionary:
	var dead: Array
	var segs: Array
	if UiFast.on:
		var now: int = Time.get_ticks_msec()
		var id: int = S.get_instance_id()
		var lost: int = int(S.world.structuresLost)
		if id != _strip_for or S.buildings.size() != _strip_n or lost != _strip_lost or now - _strip_ms >= STRIP_DEAD_MS or now < _strip_ms:
			_strip_for = id
			_strip_n = S.buildings.size()
			_strip_lost = lost
			_strip_ms = now
			_strip_dead = _fallen(S)
		if _strip_segs.is_empty():
			_strip_segs = _segments()
		dead = _strip_dead
		segs = _strip_segs
	else:
		dead = _fallen(S)
		segs = _segments()
	var fs: Array = []
	for i in range(S.fighters.size()):
		var f = S.fighters[i]
		if SimHorde.isFlight(i) and f.out:
			continue   # a free flight slot of Pile-On's: parked straight up, nobody there
		var o = S.fighters[1 - i] if S.fighters.size() == 2 else null
		var seen: float = float(f.x)
		if o != null and o.lastSeen != null:
			seen = float(o.lastSeen.x)
		fs.append({"x": float(f.x), "slot": i, "hidden": bool(f.hidden), "aura": _aura(str(f.aura)), "seen_x": seen})
	return {"W": SimConst.W, "segs": segs, "cam_x": cam_x, "cam_w": cam_w, "dead": dead, "fighters": fs, "calls": calls(S)}


## The planet map's feed (UiPlanetMap.feed) and the field its land is read from: the sim's own line and its bake, read and never written. Nothing with the map's feature off.
static func planet_map(hud: UiHud, S) -> void:
	if not UiData.feature("planet_map"):
		return
	var line: bool = S != null and S.frame != null
	var field = SimField._F if line else null
	if field != null and int(field.seed) != int(S.frame.seed):
		field = null
	var feed: Dictionary = UiPlanetMap.feed(S, calls(S) if line else [])
	if not feed.is_empty():
		feed["places"] = _map_places(field)
	hud.planet_map_live(feed, field)


## The planet's cities and towns as directions, read off the field's planet once for each planet.
static var _places_of = null
static var _places: Array = []

static func _map_places(field) -> Array:
	if field == null:
		return []
	if not is_same(field, _places_of):
		_places_of = field
		_places = []
		var P = field.P
		for k in range(P.n):
			_places.append({"dir": Vector3(P.px[k], P.py[k], P.pz[k]), "city": int(P.kind[k]) == WorldPlanet.KIND_CITY})
	return _places


## The brink's call as places on the ring (the strip and the globe): where each body of the viewer's team in the OTHER fight of a 2v2 stands while it is on its brink, his partner calling. Read only; [] in 1v1 and with
## the feature brink_mark off. The viewer's team is that of the first person in this fight (any fighter with no computer driving it), else of the first fighter.
static func calls(S) -> Array:
	var out: Array = []
	if not UiData.feature("brink_mark") or S == null or not ("stage" in S) or S.stage == null:
		return out
	var st = S.stage
	if int(st.cur) == SimStage.WHOLE or st.fights.size() < 2:
		return out
	var team: int = _view_team(S)
	for i in range(st.fights.size()):
		if i == int(st.cur):
			continue
		for g in st.fights[i].fighters:
			if g.brink and not g.out and SimCross.team(g) == team:
				out.append(float(g.x))
	return out


static func _view_team(S) -> int:
	var first = null   # the first of the list, the fallback when every body has a computer
	for f in S.fighters:
		if f.ai == null:
			return SimCross.team(f)
		if first == null:
			first = f
	return SimCross.team(first) if first != null else 0


static func _aura(hex: String) -> Color:
	if not UiFast.on:
		return Color.html(hex)
	if not _aura_color.has(hex):
		_aura_color[hex] = Color.html(hex)
	return _aura_color[hex]
