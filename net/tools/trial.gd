class_name NetTrial
extends RefCounted
## The net checks' trial setup (--setup=trial; docs/net/trial-setup.md): the matches Orb's trial build plays, with every
## trial switch in tools/trial-switches.json on. A switch with a setup key goes in SETUP, so it is on for that match and in
## its match key; the others have no setup key, so apply() turns them on in this process with their owners' tool forces,
## as a trial build's flipped data would. A sim switch this file doesn't know fails the check: a new trial switch must not
## pass the net checks untried. A Pile-On only switch (PILE_ON_ONLY) acts in no one-on-one match, and these are one-on-one: each
## net check that plays SETUP names "horde": false where it picks its setup (rollback_check, desync_check, enet_check through
## NetStraight.setupNamed), so its match is a duel in Orb's state too, where data/fight/horde.json is on. SETUP itself names no
## "horde": Simulation's fall_flight_check and horde_body_check merge it into their own Pile-On setups. The Pile-On trial
## (pileOnSetup(), apply(on, true): lan_check's Pile-On rows and rollback_check --setup=pileon) turns the Pile-On only switches on too.
## tally() counts what a check needs to see happen (streams, grabs, ballistic shots; in a Pile-On, kept-target changes, roof sends,
## the landings of the bodies sent and the bodies that flew on outside their places). Flights counts the rollbacks a flying body crossed.

const LIST: String = "res://tools/trial-switches.json"
## No "horde" here, on purpose: these switches are laid over a match's setup, Pile-On or not, and that setup names the mode.
const SETUP: Dictionary = {"flee": true, "beamSeg": true, "well": true, "walls": true, "meet": true, "dashThrough": true, "fallWhenDown": true, "waterFollows": true, "rushOver": true, "intro": false}   # flee_rules, beam_segments, the well, the walls and the meet by their setup keys; no intro, so the ticks go to the fight
const PER_MATCH: Dictionary = {"flee_rules": "flee", "beam_segments": "beamSeg", "well": "well", "walls": "walls", "rush_over": "rushOver", "meet": "meet", "dash_through": "dashThrough", "fall_when_down": "fallWhenDown", "water_follows": "waterFollows"}   # switch id -> its setup key (SimCore.newMatch reads it). The walls (ADR 0015;
                         # data/combat/depth.json "walls"): SimCore.newMatch copies setup.get("walls", the data's) into S.wallsOn, and SimReplay.dataHash folds depth.json in
                         # whenever they are on, so two PCs whose builds differ refuse each other's hello. In the Pile-On trial too (pileOnSetup merges SETUP)
                         # The meet (ADR 0015 part 2; data/fight/meet.json "enabled"): SimMeet.onFor reads setup.get("meet", the data's) into S.meetOn, and
                         # SimReplay.dataHash folds meet.json in whenever it is on. The row's second key (data/biomes/brunt.json repeatMarks) has no setup key: it is on in Orb's state only
const NOT_SIM: Array = ["slide_camera", "slide_stays", "clean_zoom", "town_streets", "start_level_mark", "plough_ground", "join_own", "cut_aim", "door_whole", "body_hit_marks", "air_above", "stars_high", "wet_copies", "town_paint", "one_pass", "floor_points", "beam_runs_out", "slide_house", "near_ramp", "ramp_settles", "lone_pad", "lens_floor", "house_footing", "house_into_hole", "wall_pieces", "launch_room", "slide_feet_earth", "line_water", "pad_page", "rematch_card", "forms_live", "full_sign", "plough", "slide_heap", "plough_debris", "trench_clods", "dig_jets", "dust_trail", "hot_steam", "rubble_calm", "random_planet", "skid_slabs", "skid_tear", "look_profiles", "split_line_choice", "dev_keys", "music", "brawl_hits", "fast_settle", "reduced_pan_cap", "reduced_layout_calm", "pile_on_calm", "calm_sweep", "height_tilt", "whole_body", "many_above", "finish_room", "pile_wider", "swing_still", "soft_blows", "throw_wide", "calm_brawl", "swing_line", "soft_line", "ground_depth", "ground_cracks", "streets_laid", "ground_scars", "place_mask", "see_through", "near_houses", "calm_town", "run_calm", "trees_whole", "own_opening", "crater_bands", "building_collapse", "struck_fall", "pile_on_teaching", "layout_calm_normal", "planet_map", "planet_map_over", "aura_pick", "partner_inset", "starts", "slide_proud", "tumble_brace", "throw_open", "pad_help", "net_seat", "slide_feet_sound", "chip_patter", "report_notice"]   # an aura look, a Settings row,
                         # the developer keys (ui/data/features.json), two audio rows (audio/data): nothing a match runs. Controls' fast settle (data/input/timing.json
                         # switches.fastSettle): how this PC's own pad becomes its intent, in the layout, before the link. The intent is what both PCs send and step (the sim's
                         # stick reads only the reader's dwell and levels), and the checks' bots send intents. Camera's two Reduce flashing pieces (data/camera/swing.json
                         # pieces.reducedPanCap and reducedLayoutCalm): the picture's pan and layout only, read by render/camera/split_rig.gd and nothing in sim/ or net/. Its
                         # throw framing (pieces.throwOpen): when the split opens and where a thrown body sits in its pane, by the same rig, which reads the sim and writes none of it. Its
                         # calm Pile-On (pieces.pileOnCalm): one player's horde view, by the same rig, which reads the sim (the seats, DirHorde.wouldPick with no side
                         # effect) and writes none of it. UI's
                         # planet map and Where you flew (ui/data/features.json planet_map, planet_map_over): the HUD's globe and the match-over card's, fed from the sim read
                         # only (ui/core/ui_sim_bridge.gd), read by ui/ alone. Rendering's swing line (data/render/sight-line.json swingLine): how often the tile
                         # ground reads its sight line through a swing, read by render/core/tile_ground.gd alone. Its ground depth (data/render/ground-depth.json
                         # enabled): the healthy ground's pattern and slope steps, read by render/core/ground_depth.gd and the tile ground's shader alone. Its ground
                         # cracks (data/render/ground-cracks.json enabled): drawn from the store's marks, read by render/core/ground_cracks.gd and the shader alone.
                         # Its streets (data/render/streets.json laid): the lane table's streets painted on the line they were laid on, read by render/core/ alone.
                         # Its ground scars (data/render/ground-scars.json enabled): the store's scorch, glow and slide cracks where they lie, read by render/ alone.
                         # Its place mask (data/render/places.json mask2d): where the tile ground takes a town's ground, read by render/core/tile_field.gd alone
                         # Its see-through (data/render/see-through.json enabled): how a building in the way is drawn, read by render/ alone (the walls read by it are the sim's own)
                         # Its collapse (data/render/collapse.json enabled): a fallen building drawn coming down in its tiers, read by render/ alone (VFX's chunks and dust read the sim's own event)
                         # UI's aura pick (ui/data/features.json aura_pick): the look a player picks before a network match, carried in the hello (NetHandshake aura) and drawn by VFX: never the sim, never a hash
                         # Camera's partner inset (data/camera/swing.json pieces.partnerInset): the strip's picture of the partner, drawn by render/ from Netcode's confirmed moments (net/moments.gd), which nothing hashes
                         # Its crater bands (data/render/crater-bands.json enabled): dug ground drawn as its layers, read by render/core/crater_bands.gd and the shader alone
                         # UI's Pile-On teaching (ui/data/features.json pile_on_teaching): a How to play page, the legend and Controls page less the refused presses, and a teaching line for a swing
                         # from behind, read by ui/ alone from the sim's own state and cues
                         # World's starts (data/biomes/starts.json enabled): the game reads the planet's baked start as it composes a setup (render/core/main.gd) and the arena travels in that
                         # setup, so both PCs build it. No check here composes a setup through the game. The random planet (World's data/biomes/world.json random.enabled): only the host's
                         # choice of planet for a new match (sim/world/default.gd draw), which travels in the setup; the sim's own default stays the fixed planet.
                         # Animation's two slide rows (data/anim/slide.json enabled, tumbleBrace): what a sliding or rolling body is drawn as, read by render/anim alone.
                         # UI's pad help (ui/data/features.json pad_help): which words How to play shows, read by ui/ alone. Controls' one seat (data/input/timing.json switches.netSeat):
                         # which of this PC's devices drives its own fighter and whose settings it plays with, before the link, as fast settle: the intent is what both PCs send and step.
                         # UI's report notice (ui/data/features.json report_notice): where the answer to the report keys is drawn, read by ui/ alone.
const PILE_ON_ONLY: Array = ["pile_stand_clear", "pile_circle_clear", "kept_target", "roof_send", "pack_landing", "fall_flight", "far_flat_out", "entry_ease", "rest_swing", "rest_land", "pile_swarm", "pile_four", "rear_third", "pile_on_tips", "rest_lens", "down_grace", "pile_tough", "pile_juggle", "pile_knock", "pile_charge", "pile_charge_lands", "pile_charge_shrug", "pile_hits_spoil_less", "pile_charge_around", "pile_quick_tap", "pile_press_keeps", "pile_beams", "pile_beams_push", "pile_beams_end", "pile_after_beam", "pile_energy", "pile_host_waves", "pile_attack_speed", "pile_aimed_finish", "pile_finish_back", "pile_break_aim", "pile_aim_not_weaker", "pile_own_last", "pile_held_x", "pile_body_hits", "turn_under", "pile_stick_height", "pile_long_slide", "pile_stick_even", "pile_low_lands", "pile_up_again"]   # sim switches that act only in a Pile-On (horde) match. The kept target (data/director/interrupts.json target.enabled) is read in
                         # the sim only by DirHorde, behind S.hordeOn (its blocks of the hashed per-fighter integers are sized only in a horde match), so it changes nothing in a
                         # one-on-one match, and these are one-on-one: the checks that play SETUP name "horde": false. Its other keys are no match's: the pad's tap
                         # (data/input/timing.json switches.hapticTarget: this PC's rumble from the horde_target cue), the camera's target frame (data/camera/swing.json
                         # pieces.hordeTargetFrame) and the Settings rows (ui/data/features.json target_tap_live). The roof send (World's data/biomes/roof.json enabled):
                         # only DirHorde's felling send asks the launch planner for a roof, and the start by a town and the fold run in a horde match alone. The pack landing
                         # (World's data/biomes/packland.json enabled): WorldBrunt.packScope holds back only a felled pack body's landing, behind S.hordeOn. Either one on is part of
                         # WorldBrunt.dataHash, so of every match's data hash: two PCs whose builds differ in it refuse each other's hello, a one-on-one's too. The fall flight
                         # (Simulation's data/fight/horde.json flight.enabled): SimCore.newMatch copies it into S.fallOn behind S.hordeOn, so a one-on-one has no flight slot. Its file
                         # is in the data hash of a Pile-On alone (SimHorde.dataHash), so builds that differ in it refuse each other's Pile-On, and play a one-on-one. The far flat out
                         # (the same file's play.farFlatOut): only a circling pack body's push reads it (DirHorde.circlePush), so a one-on-one never does, and the same
                         # hash holds it. The eased entrance (play.entryEaseTicks, a number of ticks: Tools' row says how many): only an arriving pack body reads it
                         # (DirHorde._easeIn), and the same hash holds it. If these matches play Pile-On, apply() fails each of them: it must then be turned on and tried
# The Pile-On switches of rulings-2026-12-20 (docs/director/np-trial-rows-2026-12-20.md): each a true in data/fight/horde.json (pile_stick_even and pile_low_lands a number, their row's "to"), read only in a horde match. pileKey below.
const PILE_KEYS: Dictionary = {"pile_stand_clear": ["play", "standClear"], "pile_circle_clear": ["play", "clearCircle"], "pile_finish_back": ["juggle", "finish", "sendBack"], "pile_break_aim": ["juggle", "finish", "breakAim"], "pile_aim_not_weaker": ["juggle", "finish", "breakAtLeast"], "pile_own_last": ["juggle", "finish", "ownLast"], "pile_tough": ["toughByWave", "enabled"], "pile_juggle": ["juggle", "enabled"], "pile_knock": ["knock", "enabled"], "pile_charge": ["charge", "enabled"], "pile_charge_lands": ["charge", "landsOnRelease"], "pile_charge_shrug": ["charge", "shrugsLight"], "pile_hits_spoil_less": ["spoils", "enabled"], "pile_charge_around": ["chargeAround", "enabled"], "pile_quick_tap": ["quickTap", "enabled"], "pile_press_keeps": ["juggle", "pressKeeps", "lying"], "pile_held_x": ["blow", "held", "enabled"], "pile_beams": ["beams", "enabled"], "pile_beams_push": ["beams", "push", "enabled"], "pile_beams_end": ["beams", "endTouch"], "pile_after_beam": ["beams", "after", "enabled"], "pile_energy": ["energyOnFall", "enabled"], "pile_host_waves": ["play", "hostWaves"], "pile_attack_speed": ["pace", "offered"], "pile_aimed_finish": ["juggle", "finish", "enabled"], "turn_under": ["turnUnder", "enabled"], "pile_long_slide": ["juggle", "finish", "line", "slide", "enabled"], "pile_stick_height": ["juggle", "finish", "line", "stick", "enabled"], "pile_stick_even": ["juggle", "finish", "line", "stick", "blendBh"], "pile_low_lands": ["juggle", "finish", "line", "low", "pressBh"], "pile_up_again": ["juggle", "finish", "upAgain"]}
const NEEDS: Array = ["streams", "grabs", "ballistic"]   # what a trial run must have, or it tested nothing of the trial
const NEEDS_PILE_ON: Array = ["targets", "ballistic", "roofs", "roofHits", "landed", "carried", "eased"]   # ... in a Pile-On: kept-target changes, ballistic shots, sends down into a roof, the houses
                         # they went into, felled bodies that landed (the pack landing's), felled bodies that flew on in a flight slot (the fall flight's), and ticks of an arriving
                         # body in its eased end (the eased entrance's: every refill arrives, so every run has them). A Pile-On has no exchange, so no grab
                         # (DirGrapple.press refuses it, "horde_grab") and no beam stream; the bots' 1,300 ticks of seeds 1 to 6 had none of either. Roof sends need
                         # the bots to brawl near the start (NetBot.brawler): plain bots fly away from the town and had none in 1,500 ticks of seeds 2 and 3

static var _was: Dictionary = {}   # a Pile-On only switch's id -> the data's value before apply(true, true) turned it on; empty while none is on by apply
static var _to: Dictionary = {}    # a row's id -> the value a trial build gives its key (tools/trial-switches.json "to"), from the last apply()


## The Pile-On trial's match, as Orb's build plays Pile-On over the network: the LAN folder's setup (NetLan.SETUP), the trial's
## setup keys, and "horde": true (main.gd lan_match names it from the menu's mode).
static func pileOnSetup() -> Dictionary:
	var su: Dictionary = NetLan.SETUP.duplicate(true)
	su.merge(SETUP, true)
	su["horde"] = true
	return su


## Turn the trial switches on (true) or back to the data's (false) in this process. "" when every row of the list is
## handled, else why not. With pileOn, for the Pile-On trial's matches, the Pile-On only switches too.
static func apply(on: bool, pileOn: bool = false) -> String:
	var txt: String = FileAccess.get_file_as_string(LIST)
	var doc = JSON.parse_string(txt) if txt != "" else null
	if not (doc is Dictionary) or not (doc.get("rows") is Array):
		return "the trial setup cannot read %s" % LIST
	var unknown: Array = []
	var v: int = 1 if on else -1
	for r in doc.rows:
		var id: String = String(r.get("id", ""))
		_to[id] = r.get("to")
		match id:
			"beam_trial":
				DirBeamSpace.setForce(v)
			"grab_charge":
				DirInterrupt.setGrabChargeForce(v)
			"pad_answers":
				DirBlast.setPadForce(v)   # Controls' press.padAnswers (data/director/interrupts.json): a player's context press is never silent, duels and Pile-On alike
				SimInputData.padAnswersForce = v   # ... and its input half (data/input/timing.json switches.padAnswers)
			"own_ending":
				DirExchange.setOwnForce(v)
			"struggle_burst":
				DirBeam.burstForce = v   # a beam struggle that ends on time goes off at the point and throws them (data/director/interrupts.json beamStruggle.burst; Combat): duels alone, for a Pile-On has no struggle
			"struggle_crater":
				struggleCrater(on)   # the struggle's crater where the beams meet (World's data/biomes/craters.json struggleMeet) and its end's cue (data/director/interrupts.json beamStruggle.endEvent): duels alone, as struggle_burst
			"landmark_swing":
				DirSwing.setLmForce(v)
			"ground_throw":
				DirStick.throwForce = v   # the throw (data/director/stick.json fullSend.groundThrow; Encounter's DirStick): duels alone, Pile-On is left out of it (DirStick.throwOn)
			"throw_hold":
				DirSwing.holdForce = v   # the ring holds still for a thrown body (data/director/swing.json throwHold; read only with the throw on, so duels alone)
			"skid_shots":
				DirBlast.skidForce = v   # shots in a skid don't count toward a barrage (data/director/interrupts.json blast.barrage.notInSkid; Encounter's DirBlast): duels and co-op's fights; Pile-On is left out
			"hands_off":
				DirHands.setForce(v)   # hands off a skidding body that holds LT (data/director/interrupts.json handsOff; Encounter's DirHands): duels, co-op's fights and the computer; Pile-On is left out of it (DirHands.on)
			"pack_over_pace":
				_interruptKey(id, ["walls", "overPace"], "pack", on)   # an enemy streaking in ends outside a building and never crosses one in a tick (data/director/interrupts.json walls.overPace; Encounter's DirWalls)
			"over_pace":
				_interruptKey(id, ["walls", "overPace"], "enabled", on)   # a lunge over a building keeps to a step a tick (data/director/interrupts.json walls.overPace; Encounter's DirWalls)
			"charge_last_step":
				_interruptKey(id, ["brawl", "chargeClose"], "lastStep", on)   # a charge let go whose last step falls short takes one more tick (data/director/interrupts.json brawl.chargeClose.lastStep; Encounter's DirBrawl): duels and Pile-On alike
			"throw_flight":
				DirGrapple.flyForTests = v   # a throw up or down as a flight, and the beam dodge's way up (data/director/interrupts.json grapple.throw.fly; Encounter's DirGrapple): duels and co-op's fights; the pack doesn't grab
			"walk_climb":
				SimWalk.setForce(v)   # the walk's climb limit (data/fight/walk.json; sim/core/walk.gd): every match, duels and Pile-On alike
			"plain_fight":
				DirPlainFight.setForce(v)   # the plain fight (data/director/plain_fight.json; Encounter's DirPlainFight): duels and Pile-On alike
			"planet_change":
				planetChange(_held(id, on, WorldDeep.on()))   # the changed ground (World: deep ocean, rivers, holes that fill, rounded ranges, its own first fights): every match
			"giant_peaks":
				WorldRanges.isOn()   # the data first, so a later load can't put the switch back
				WorldRanges.setGiantRule(_held(id, on, not WorldRanges.rule.is_empty()))   # one giant mountain a new planet (World's data/biomes/giants.json): every match's ground
			"crater_cut_only":
				craterCutOnly(_held(id, on, WorldCraters.globeCutOnly()))   # craters only ever cut (World's data/biomes/craters.json globe.cutOnly): every match's ground, duels and Pile-On alike
			"heap_records":
				heapRecords(_held(id, on, WorldCraters.globeHeapRecords()))   # a fallen house's rubble as a record at its planet point (the same file's globe.heapRecords): every match on the globe
			"crater_rim_ease":
				rimEase(_held(id, on, WorldCraters.G_RIM_EASE))
			"town_room":
				WorldTownRoom.setOn(_held(id, on, WorldTownRoom.on()))   # room between buildings and the towns' looks (World's data/biomes/town-room.json): every match's buildings
			"trench":
				trench(_held(id, on, WorldTrench.on()))   # a sliding body digs a trench (World's data/biomes/trench.json enabled; stayDown and the rest follow it): every match
			"face_cap":
				faceCap(_held(id, on, WorldContact.K_FACECAP))   # a thrown body never leaves a rising face steeper than the face (World's data/biomes/contact.json bounce.faceCap): every match
			"throw_before":
				throwBefore(_held(id, on, WorldContact.K_THROWBEFORE))   # thrown from a through-hole, the aim reads the ground as it was (leave.throwBefore): every match
			"slide_crest":
				crestBack(_held(id, on, WorldContact.K_CREST))
			"trench_sized":
				WorldTrench.setSized(on)   # a send may carry its own trench size (World's data/biomes/trench.json sized): every match, though only Pile-On's finisher asks for it
			"water_built_bed":
				builtBed(_held(id, on, WorldFill.K_BUILT_BED))   # a hole dug on dry ground is stood in, not on top of (World's data/biomes/water.json floor.builtBed): every match, duels and Pile-On alike
			"slide_out":
				WorldContact.setSlideOut(on, float(r.get("to", 900.0)))   # a fast body slides out past the journey's caps (World's data/biomes/contact.json tumble.endBelow): every match
			"landing_reach":
				WorldContact.errors()   # loaded first, or the load would put the file's value back
				var lr: bool = _held(id, on, WorldContact.K_REACH > 0.0)   # a landing's blast harms houses only near it (World's data/biomes/contact.json area.reach): every match
				WorldContact.K_REACH = float(WorldContact._parsed.get("area", {}).get("reach", {}).get("bh", 32.0)) * 75.0 if lr else 0.0
			"beam_reach":
				WorldStructures.setBeamReach(_held(id, on, WorldStructures.beamReachLive()))   # a beam fells houses only near its firer and where it strikes (World's data/biomes/stages.json beamReach): every match
			"beam_groove":
				craterBlock("beamGroove", on)   # a beam along the ground cuts a groove (World's data/biomes/craters.json beamGroove): every match
			"body_depth":
				craterBlock("bodyDepth", on)   # a thrown body's landing and skid take what they pass near
			"beam_depth":
				craterBlock("beamDepth", on)   # a beam harms what it passes near, not every row behind (the same file's beamDepth)
			"many_starts":
				pass   # data/fight/intro.json manyStarts only lets a setup ask a start height; no match here asks one, and the cards are the menu's
			"bed_slide":
				WorldContact.setBed(on)   # a body sliding on the sea bed is slowed by the water (data/biomes/contact.json water.bed; World's WorldContact): every match, duels and Pile-On alike
			"people_run":
				WorldCollateral.setWarn(on, float(r.get("to", 8.0)))   # people run before a fight reaches them (World's data/biomes/collateral.json bystanders.warnBh): every match
			"ballistic_shots":
				SimShots.ballistic()   # the data first, so a later load can't put the switch back
				SimShots.ballisticOverride = v
			"sign_off_globe":
				pass   # UI's form-ready sign against the planet map (ui/data/features.json): where it is drawn, read by ui/ alone
			"lan_card_hold", "lan_card_drop", "lan_gone_after_end":
				pass   # UI's end card (ui/data/features.json): which button stays lit, what is said after the end, and when NetLan calls a silent friend gone at the card: nothing a match runs
			"hold_sooner":
				NetLan.holdForce = v   # each PC guesses less far on a near line (data/net/lan.json holdSooner; NetLan.aheadFor): no sim state, so the checks' pairs both take it
			_:
				if PER_MATCH.has(id):
					if SETUP.get(PER_MATCH[id]) != true:
						unknown.append(id + " (its setup key isn't in SETUP)")
				elif PILE_ON_ONLY.has(id):
					if pileOn:
						if not pileOnSwitch(id, on, r.get("to", true)):
							unknown.append(id + " (Pile-On only: pileOnSwitch() doesn't turn it on)")
					# (not pileOn: the one-on-one trial's matches are named duels, where it never acts. It used to fail here once the data's
					# horde switch was on, as in Orb's state, because SETUP names no "horde"; the checks now name it where they pick a setup)
				elif not NOT_SIM.has(id):
					unknown.append(id)
	if not unknown.is_empty():
		return "the trial setup doesn't know trial switch(es) %s: add each to net/tools/trial.gd" % ", ".join(unknown)
	return ""


## A Pile-On only switch on in this process, or back to the data's; false for one this file can't turn on. The kept target
## (data/director/interrupts.json target.enabled; its only reader in the sim is DirHorde.targetOn()) has no tool force, so the
## data's dictionary is set, as Encounter's horde_check and Controls' target_tap_test do; its other keys (the pad's tap, the
## camera's frame, the Settings rows) are no match's. The roof send and the pack landing have World's: WorldBrunt.setRoof, setPackLand.
## The fall flight is fallFlight below, the far flat out farFlatOut, the eased entrance entryEase (to: the row's value, its ticks). The rest swing
## (data/fight/horde.json rest.swing.enabled; read only by DirSwing.atRest, from DirHorde.tick's rest) has the swing's own tool force, as landmark_swing. The rear third is rearThird.
static func pileOnSwitch(id: String, on: bool, to = true) -> bool:
	if id == "kept_target":
		_interruptKey(id, ["target"], "enabled", on)
	elif id == "roof_send":
		WorldBrunt.setRoof(_held(id, on, WorldBrunt.roofOn()))
	elif id == "pack_landing":
		WorldBrunt.setPackLand(_held(id, on, WorldBrunt.packLandOn()))
	elif id == "fall_flight":
		fallFlight(_held(id, on, SimHorde.data().flight.enabled == true))
	elif id == "far_flat_out":
		farFlatOut(_held(id, on, SimHorde.data().play.get("farFlatOut", false) == true))
	elif id == "entry_ease":
		var now: int = int(SimHorde.data().play.get("entryEaseTicks", 0))
		if on and not _was.has(id):
			_was[id] = now
		entryEase(int(to) if on else int(_was.get(id, now)))
		if not on:
			_was.erase(id)
	elif id == "rest_swing":
		DirSwing.setRestForce(1 if on else -1)
	elif id == "rest_land":
		DirSwing.setLandForce(1 if on else -1)   # (read only by DirSwing.atRest)
	elif id == "pile_swarm":
		DirSwarm.setForce(1 if on else -1)   # (read only for a pack body: DirHorde.aiInput, _spoil and the rear third's gap)
	elif id == "pile_four":   # four enemy places: the file's number, and what a match whose setup names none gets (SimHorde.placesOf)
		var had: int = int(SimHorde.data().places)
		if on and not _was.has(id):
			_was[id] = had
		SimHorde.data()["places"] = int(to) if on else int(_was.get(id, had))
		SimHorde.placesData = int(SimHorde.data().places)
		if not on:
			_was.erase(id)
		_hordeHash()
	elif id == "rear_third":
		rearThird(_held(id, on, DirHorde.rearOn()))
	elif id == "pile_on_tips":
		DirSwing.setTipForce(1 if on else -1)   # the tips and the shown list (tip; read only in a Pile-On: DirHorde._fell, DirSwing.tick behind S.hordeOn)
	elif id == "rest_lens":
		var lc: Dictionary = SimHorde.data().rest.swing.lens   # the data's switch, not the tool's force, so lens.minPlanet's gate stands (rulings-2026-12-18 section 9)
		lc["enabled"] = _held(id, on, bool(lc.get("enabled", false)))
		_hordeHash()
	elif id == "pile_body_hits":
		bodyHits(_held(id, on, SimBodyHit.enabled()))
	elif PILE_KEYS.has(id):
		pileKey(id, on, to)
	elif id == "down_grace":
		DirHorde.setGraceForce(1 if on else -1)   # the down's grace (horde.json down.lastGrace; read only in a Pile-On: DirHorde, behind S.hordeOn)
	else:
		return false
	return true


## The fall flight's switch on or off in this process as in a build whose data/fight/horde.json says so: the data, SimHorde's copy of the switch
## and the file's hash (made as SimHorde._ensure makes it), so the hello compares what two such builds would. A new match reads it; one running
## keeps its own (S.fallOn). The setup's "hordeFlight" would do it without the hash, but Orb's build names none.
static func fallFlight(on: bool) -> void:
	var d: Dictionary = SimHorde.data()
	d.flight["enabled"] = on
	SimHorde.flightOn_ = on
	_hordeHash()


## The far flat out's switch (data/fight/horde.json play.farFlatOut: a circling pack body beyond play.farBh of its mark flies flat out) on or off in this
## process as in a build whose file says so: the data, which DirHorde reads on every push, and the file's hash, as for the fall flight.
static func farFlatOut(on: bool) -> void:
	SimHorde.data().play["farFlatOut"] = on
	_hordeHash()


## The eased entrance (the same file's play.entryEaseTicks: an arriving pack body slows evenly to its stop over its last so many ticks; 0, a straight
## rush) at ticks in this process, as in a build whose file says so: the data, which DirHorde reads on every arriving tick, and the file's hash.
static func entryEase(ticks: int) -> void:
	SimHorde.data().play["entryEaseTicks"] = float(ticks)   # as the file's JSON gives a number
	_hordeHash()


## The rear third's switch (data/fight/horde.json play.rear.enabled: a pack wind-up from the rear third is warned and waits for its gap; Encounter's
## rear-third park) on or off in this process as in a build whose file says so: the data, which DirHorde reads on every wind-up, and the file's hash.
static func rearThird(on: bool) -> void:
	SimHorde.data().play.rear["enabled"] = on
	_hordeHash()


## Bodies hit bodies (data/fight/bodyhit.json "enabled": a body sent flying hits the others it meets; Simulation's SimBodyHit finds the touch, Encounter's
## DirBodyHits decides what the struck one does) on or off in this process as in a build whose file says so: the director's copy of the data, and the
## core's copy with its switch and its hash (SimBodyHit.setOn). A new Pile-On reads it into S.bodyHitOn; one running keeps its own.
static func bodyHits(on: bool) -> void:
	DirBodyHits.data()["enabled"] = on
	SimBodyHit.setOn(on)


## The part of data/fight/horde.json a PILE_KEYS path ends in (the aimed finish sits one deeper than the others).
static func _pileBlock(at: Array) -> Dictionary:
	var block: Dictionary = SimHorde.data()
	for i in range(at.size() - 1):
		block = block[at[i]]
	return block


## One of the PILE_KEYS switches on or off in this process as in a build whose data/fight/horde.json says so: the data and the file's hash, as for the
## fall flight; the juggle also has SimHorde's copy of its switch (the flight slots a seat read it when a setup names no "juggle"). to: the row's value; a number
## is written as one, and the data's own comes back with it off, as the eased entrance's.
static func pileKey(id: String, on: bool, to = true) -> void:
	var at: Array = PILE_KEYS[id]
	var block: Dictionary = _pileBlock(at)
	if not (to is bool):
		var now: float = float(block.get(at[-1], 0.0))
		if on and not _was.has(id):
			_was[id] = now
		block[at[-1]] = float(to) if on else float(_was.get(id, now))
		if not on:
			_was.erase(id)
		_hordeHash()
		return
	var v: bool = _held(id, on, bool(block.get(at[-1], false)))
	block[at[-1]] = v
	if id == "pile_juggle":
		SimHorde.jugOn_ = v
	_hordeHash()


## The one planet change (World; docs/world/pending/planet-change/) on or off in this process as in a build whose files say so.
static func planetChange(on: bool) -> void:
	WorldDeep.setOn(on)
	WorldRanges.setOn(on)
	WorldFill.setFlood(on)
	var bank = WorldLakes.data().get("bank")   # the lakes' bank rule is the new planets' (lakes.json bank.on is false until the re-recording)
	if bank is Dictionary:
		bank["on"] = on
	WorldStartData.data()["set"] = "new-planet" if on else ""
	WorldStarts._bakedLoaded = false   # that set has a baked file of its own


## Craters only ever cut (World's data/biomes/craters.json globe.cutOnly: a crater's level floor lowers the ground and never raises it, and a newer rim is not
## laid inside an older bowl; docs/world/crater-new-base.md) on or off in this process as in a build whose file says so: the data, both copies of it (the
## parsed file, which WorldContact.dataHash folds in whole while the crater module is on, and WorldCraters' switch, which the store reads on every ground
## read). There is no hash to make again: WorldContact.dataHash is made on every call and names the switch while it is on, so two PCs whose builds
## differ in it refuse each other's hello, a one-on-one's too. A match running keeps the store it has; the switch changes how it is read.
## World's data/biomes/water.json floor.builtBed: the flag the sim reads and the data the state's hash folds.
static func builtBed(on: bool) -> void:
	WorldFill.K_BUILT_BED = on
	var f = WorldFill.data().get("floor")
	if f is Dictionary:
		f["builtBed"] = on


static func craterCutOnly(on: bool) -> void:
	var g = WorldCraters.parsed().get("globe")
	if g is Dictionary:
		g["cutOnly"] = on
	WorldCraters.setCutOnly(on)


## Heaps as records (World's data/biomes/craters.json globe.heapRecords: a fallen house's rubble is a KIND_HEAP store record at its own planet point, not
## the strip's; docs/world/heaps-as-records.md) on or off in this process as in a build whose file says so, as craterCutOnly: the parsed file and
## WorldCraters' switch. Unlike the cut, it writes: a house that falls with it on lays a record in the store (hashed, and kept by a snapshot like any
## other), so a match must start with it as it will play. WorldContact.dataHash names it while it is on, so builds that differ refuse each other's hello.
static func heapRecords(on: bool) -> void:
	var g = WorldCraters.parsed().get("globe")
	if g is Dictionary:
		g["heapRecords"] = on
	WorldCraters.setHeapRecords(on)


## The struggle's crater (World's data/biomes/craters.json struggleMeet.enabled: a beam struggle wears and digs the ground where the beams meet;
## docs/world/struggle-meet.md) on or off in this process as in a build whose file says so: the parsed file, which WorldContact.dataHash folds in whole, and
## the module's own data, which WorldStruggleMeet reads on every struggle. With it the cue of the struggle's end, which carries the crater.
static func struggleCrater(on: bool) -> void:
	var v: bool = _held("struggle_crater", on, WorldStruggleMeet.block().get("enabled", false) == true)
	for d in [WorldCraters.parsed(), WorldCraters.data()]:
		var m = d.get("struggleMeet")
		if m is Dictionary:
			m["enabled"] = v
	_interruptKey("struggle_crater_cue", ["beamStruggle"], "endEvent", on)
	DirBeam._bsOn = null   # (with the beam trial on, the struggle reads a copy of that block, made once)


## The trench (World's data/biomes/trench.json enabled: a body sliding along the ground digs as it goes; docs/world/trench.md) on or off in this process as
## in a build whose file says so, as craterCutOnly: the parsed file, loaded first so a later load can't put the switch back, and WorldTrench's switch.
## WorldContact.dataHash folds the trench's data in while it is on, so builds that differ refuse each other's hello.
static func trench(on: bool) -> void:
	WorldTrench.data()["enabled"] = on
	WorldTrench.setOn(on)


const WALL_EPS: float = 1.0   # a body within this of a building's face (the walls' contact leaves him 0.01 from it) is at it


## The bodies at a wall (ADR 0015, with S.wallsOn), one bit a fighter: against a standing building's side within WALL_EPS along the line, or standing on
## its roof, as Simulation's contact sweeps him (SimDepth's half extents, at his own depth). It only reads: WorldStructures.along and sweep write nothing.
static func atWall(S: SimState) -> int:
	if not S.wallsOn:
		return 0
	var m: int = 0
	for k in range(S.fighters.size()):
		var f = S.fighters[k]
		if f.out:
			continue
		var list: Array = WorldStructures.along(S, f.x, f.x, SimDepth.rx + WALL_EPS)
		if list.is_empty():
			continue
		for d in [-1.0, 1.0]:
			var hit: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, SimWrap.wrap(f.x + d * WALL_EPS), f.y, f.z, SimDepth.rx, SimDepth.ry, SimDepth.rz, true)
			if hit.hit and String(hit.face) != "top" and String(hit.face) != "bottom":
				m |= 1 << k
		var down: Dictionary = WorldStructures.sweep(S, list, f.x, f.y, f.z, f.x, f.y - WALL_EPS, f.z, SimDepth.rx, SimDepth.ry, SimDepth.rz, true)
		if down.hit and String(down.face) == "top":
			m |= 1 << k
	return m


## The heap records in the store (WorldStore.KIND_HEAP: a fallen house's rubble, with heaps as records on; none with it off).
static func heaps(S: SimState) -> int:
	var n: int = 0
	for k in range(int(S.storeN)):
		if int(S.store[k * WorldStore.STRIDE]) == WorldStore.KIND_HEAP:
			n += 1
	return n


## The value the last apply() found for a row's key in a trial build (its "to"); null for a row it never read.
static func trialValue(id: String):
	return _to.get(id)


## data/fight/horde.json's hash made again from the data in this process, as SimHorde._ensure makes it from the file.
static func _hordeHash() -> void:
	var h := SimHash.Hasher.new()
	h.text("fight/horde.json")
	FighterData._canon(h, SimHorde.data())
	SimHorde._hash = h.hex()


## The flight slots (SimHorde) with a body flying in them, one bit a slot: 0 with the fall flight off.
static func flying(S: SimState) -> int:
	var m: int = 0
	if S.fallOn:
		for k in range(SimHorde.placeEnd(), S.fighters.size()):
			if not S.fighters[k].out:
				m |= 1 << k
	return m


## The pack bodies in their eased entrance (DirHorde._easeIn: an arriving body whose arrival tick, hd.t, is fixed), one bit a fighter: 0 with the ease off.
static func easing(S: SimState) -> int:
	var m: int = 0
	if S.hordeOn and S.horde != null and DirHorde.entryEase() > 0:
		for k in range(SimHorde.seats, SimHorde.placeEnd()):
			var f = S.fighters[k]
			if not f.out and f.hd != null and f.hd.kind != 0 and f.hd.phase == 1 and f.hd.t != 0:
				m |= 1 << k
	return m


## One session's rollbacks that a flying body crossed: the same flight slot had a body in it in every tick the rollback took back, in the state it
## restored and before every tick it ran again, up to the one it came from. A check calls rolledBack from
## the session's onRollback and before from its beforeTick.
class Flights:
	extends RefCounted
	var rollbacks: int = 0
	var crossed: int = 0          # the rollbacks a flying body crossed
	var eased: int = 0            # the rollbacks whose restored state held a body in its eased entrance (easing): its arrival tick and the rush's end came back from the snapshot
	var heaped: int = 0           # the rollbacks whose span laid a heap record (heaps as records): restored with fewer than the last tick began with, so the re-run lays it again
	var _heapsAt: int = 0         # the heap records the latest tick began with
	var walled: int = 0           # the rollbacks that re-ran a tick at whose start a body was at a wall (the walls, ADR 0015): its contact came back from the snapshot and was met again
	var stopped: int = 0          # the rollbacks that re-ran a tick at whose start a seat stood in its finish's stop (Pile-On's aimed finish): both bodies came back from the snapshot held, and were let go again
	var _stopAt: Dictionary = {}  # tick -> a seat was in such a stop at its start, on its latest run
	var _wallAt: Dictionary = {}  # tick -> a body was at a wall at its start, on its latest run
	var _last: Dictionary = {}    # tick -> the flight slots in use before it, on its latest run
	var _upTo: int = -1           # the tick the rollback in hand came from; -1 none
	var _still: int = 0           # the flight slots in use all through it so far

	func rolledBack(S: SimState, s: int, frame: int) -> void:
		rollbacks += 1
		_upTo = frame
		eased += 1 if NetTrial.easing(S) != 0 else 0
		heaped += 1 if NetTrial.heaps(S) < _heapsAt else 0
		_still = NetTrial.flying(S)
		for t in range(s, frame):
			_still &= int(_last.get(t, 0))
		for t in range(s, frame):
			if bool(_wallAt.get(t, false)):
				walled += 1
				break
		for t in range(s, frame):
			if bool(_stopAt.get(t, false)):
				stopped += 1
				break

	func before(S: SimState, t: int) -> void:
		_heapsAt = NetTrial.heaps(S)
		_wallAt[t] = NetTrial.atWall(S) != 0
		_wallAt.erase(t - 128)
		_stopAt[t] = NetTrial.inStop(S)
		_stopAt.erase(t - 128)
		var m: int = NetTrial.flying(S)
		_last[t] = m
		_last.erase(t - 128)
		if _upTo >= 0:
			_still &= m
			if t >= _upTo:
				crossed += 1 if _still != 0 else 0
				_upTo = -1


## A seat of a Pile-On stands in its finish's stop (juggle.finish.landing, Encounter's DirFinish).
static func inStop(S: SimState) -> bool:
	if not S.hordeOn or not S.jugOn:
		return false
	for k in range(SimHorde.seats):
		if DirFinish.holding(S.fighters[k]):
			return true
	return false


## The value switch id takes: true when turned on (the data's value, now, kept the first time), else the value kept, or now.
static func _held(id: String, on: bool, now: bool) -> bool:
	if on:
		if not _was.has(id):
			_was[id] = now
		return true
	var v: bool = bool(_was.get(id, now))
	_was.erase(id)
	return v


## A key of data/director/interrupts.json (`at` names its block) on, or back to the file's. DirInterrupt.data() is the file, or while grab and charge
## is on a copy of it with grabCharge.set merged in, made once: a key written to whichever was in play stays in the other, and a second on would take it
## for the file's. So the file's data is read and written, and the copy too.
static func _interruptKey(id: String, at: Array, key: String, on: bool) -> void:
	DirInterrupt.data()
	var file: Dictionary = DirInterrupt._data
	for k in at:
		file = file[k]
	var v: bool = _held(id, on, bool(file.get(key, false)))
	file[key] = v
	if DirInterrupt._dataOn != null:
		var copy: Dictionary = DirInterrupt._dataOn
		for k in at:
			copy = copy[k]
		copy[key] = v


## What is on, for the check's log.
static func line(pileOn: bool = false) -> String:
	return "trial: beam in space %s, grab and charges %s, landmark swing %s, ballistic shots %s, plain fight %s, craters only cut %s, heaps as records %s, flee and stream by the setup %s; right stick %s (data/input/timing.json); %s" % [
		DirBeamSpace.on(), DirInterrupt.grabChargeOn(), DirSwing.lmOn(), SimShots.ballistic(), DirPlainFight.on(), WorldCraters.globeCutOnly(), WorldCraters.globeHeapRecords(), JSON.stringify(SETUP), SimInputData.right_stick_on(),
		("Pile-On: horde %s, kept target %s, roof send %s, pack landing %s, fall flight %s, far flat out %s, entrance eased over %d ticks, rest swing %s, rear third %s, tips %s, rest lens %s, down grace %s, body hits %s" % [str(pileOnSetup().get("horde")), DirHorde.targetOn(), WorldBrunt.roofOn(), WorldBrunt.packLandOn(), SimHorde.flightsFor({}) > 0, SimHorde.data().play.get("farFlatOut", false) == true, DirHorde.entryEase(), DirSwing.restOn(), DirHorde.rearOn(), DirSwing.tipOn(), DirSwing.lensOn(), DirHorde.graceOn(), SimBodyHit.enabled()]) + ", " + ", ".join(PILE_KEYS.keys().map(func(id): return "%s %s" % [id, _pileBlock(PILE_KEYS[id]).get(PILE_KEYS[id][-1], false)])) if pileOn else "Pile-On only, not in these one-on-one matches: " + ", ".join(PILE_ON_ONLY)]


## Count one stepped tick's trial events into c (call before the tick's feed and fx are cleared): streams and trial beams
## by beam (each once), grabs (a reach, a clinch, a throw) from the feed, ballistic shots and kept-target changes (the
## horde_target cue, by its reason) from the fx; and in a Pile-On, the sends down into a roof (the launch plan's pick, ROOF SMASH),
## the houses they went into, the felled bodies' landings (a pack body's land or bounce), which the pack landing holds back, and the
## felled bodies that left their places and flew on (the horde_carry cue).
static func tally(S: SimState, c: Dictionary) -> void:
	if not c.has("_seen"):
		c.merge({"_seen": {}, "streams": 0, "trialBeams": 0, "grabs": 0, "clinches": 0, "throws": 0, "ballistic": 0, "targets": 0, "why": {}, "roofs": 0, "roofHits": 0, "landed": 0, "carried": 0, "far": 0, "eased": 0, "heaps": 0, "_heaps": 0, "walled": 0, "_walls": false, "bodyHits": 0})
	var hn: int = heaps(S)   # heap records laid (heaps as records): the store's count only grows within a match, so a drop is a new match (or a crater's bowl took one)
	if hn > int(c._heaps):
		c.heaps += hn - int(c._heaps)
	c._heaps = hn
	if S.wallsOn:   # body-ticks at a wall (the walls, ADR 0015)
		c._walls = true
		var wm: int = atWall(S)
		while wm != 0:
			c.walled += wm & 1
			wm >>= 1
	if S.hordeOn and S.horde != null and SimHorde.data().play.get("farFlatOut", false) == true:
		var farBh: float = float(SimHorde.data().play.get("farBh", 19.0)) * DirBands.BH
		for k in range(SimHorde.seats, SimHorde.placeEnd()):   # a circling pack body beyond farBh of its mark: one that flies flat out this tick (DirHorde.circlePush)
			var f = S.fighters[k]
			if not f.out and f.hd != null and f.hd.kind != 0 and f.hd.phase == 2 and DirBands.dist(f, S.fighters[S.horde.mark[k]]) > farBh:
				c.far += 1
	var ez: int = easing(S)   # an arriving body in its eased end, a tick each
	while ez != 0:
		c.eased += ez & 1
		ez >>= 1
	for b in S.beams:
		var id: int = b.get_instance_id()
		if c._seen.has(id):
			continue
		c._seen[id] = true
		if b.get("segOn") == true:
			c.streams += 1
		if float(b.get("sv")) > 0.0:
			c.trialBeams += 1
	for e in S.out.fx:
		if e.type == "shot_fire" and SimShots.ballistic() and SimShots.bal.has(e.kind):
			c.ballistic += 1
		elif e.type == "cue" and e.kind == "horde_target":
			c.targets += 1
			c.why[e.text] = int(c.why.get(e.text, 0)) + 1
		elif e.type == "cue" and e.kind == "horde_carry":
			c.carried += 1
		elif e.type == "body_hit":
			c.bodyHits += 1
		elif (e.type == "land" or e.type == "bounce") and S.fighters[int(e.actor)].hd != null and S.fighters[int(e.actor)].hd.kind != 0:
			c.landed += 1
		elif e.type == "launch_plan" and e.chosen == "ROOF SMASH":
			c.roofs += 1
		elif e.type == "building_hit" and S.fighters[int(e.actor)].splashed.has(WorldBrunt.MARK_ROOF):
			c.roofHits += 1
	for l in S.out.feed:
		if l.tag.contains(" REACHES FOR "):
			c.grabs += 1
		elif l.tag == "CLINCH":
			c.clinches += 1
		elif l.tag.contains(" THROWS "):
			c.throws += 1


static func summary(c: Dictionary, pileOn: bool = false) -> String:
	return "trial events in the straight runs: %d streams (%d beams in space), %d grabs (%d clinches, %d throws), %d ballistic shots%s%s%s" % [
		int(c.get("streams", 0)), int(c.get("trialBeams", 0)), int(c.get("grabs", 0)), int(c.get("clinches", 0)), int(c.get("throws", 0)), int(c.get("ballistic", 0)),
		(", %d kept-target changes %s, %d roof sends (%d into a house), %d landings of felled bodies, %d flew on outside their places, %d ticks of a body circling beyond farBh, %d ticks of an eased entrance, %d body hits" % [int(c.get("targets", 0)), JSON.stringify(c.get("why", {}), "", true), int(c.get("roofs", 0)), int(c.get("roofHits", 0)), int(c.get("landed", 0)), int(c.get("carried", 0)), int(c.get("far", 0)), int(c.get("eased", 0)), int(c.get("bodyHits", 0))]) if pileOn else "",
		(", %d heap records laid" % int(c.get("heaps", 0))) if WorldCraters.globeHeapRecords() else "",
		(", %d body-ticks at a wall" % int(c.get("walled", 0))) if bool(c.get("_walls", false)) else ""]


## The kinds of NEEDS (in a Pile-On, NEEDS_PILE_ON) the runs never had.
static func missing(c: Dictionary, pileOn: bool = false) -> Array:
	return (NEEDS_PILE_ON if pileOn else NEEDS).filter(func(k): return int(c.get(k, 0)) == 0)


static func rimEase(on: bool) -> void:
	var g = WorldCraters.parsed().get("globe")
	if g is Dictionary:
		g["rimEase"] = on
	WorldCraters.G_RIM_EASE = on


## World's data/biomes/contact.json leave.crestBack: the flag the sim reads and the data its hash folds.
## A block of craters.json that is read only while it is on: put in from the file, or taken out again.
static func craterBlock(key: String, on: bool) -> void:
	var p: Dictionary = WorldCraters.parsed()
	if on:
		if not p.has(key):
			_was[key] = false
			var block: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/biomes/craters.json")).get(key, {})
			block["enabled"] = true
			p[key] = block
	elif _was.has(key):
		_was.erase(key)
		p.erase(key)

static func faceCap(on: bool) -> void:
	WorldContact.errors()   # loaded first, or the load would put the file's value back
	WorldContact.K_FACECAP = on
	if WorldContact._parsed.has("bounce"):
		if on:
			WorldContact._parsed.bounce["faceCap"] = true
		else:
			WorldContact._parsed.bounce.erase("faceCap")


static func throwBefore(on: bool) -> void:
	WorldContact.errors()   # loaded first, or the load would put the file's value back
	WorldContact.K_THROWBEFORE = on
	if WorldContact._parsed.has("leave"):
		if on:
			WorldContact._parsed.leave["throwBefore"] = true
		else:
			WorldContact._parsed.leave.erase("throwBefore")


static func crestBack(on: bool) -> void:
	WorldContact.errors()   # loaded first, or the load would put the file's value back
	WorldContact.K_CREST = on
	if WorldContact._parsed.has("leave"):
		WorldContact._parsed.leave["crestBack"] = on
