class_name RenderAnim
extends RefCounted
## The mannequin runtime's hub (slice A1 of docs/animation/pose-pipeline.md): one AnimFighter per fighter, fed by the
## per-tick fx events and solved once a frame however many panes draw it. FighterView asks for its pose here. Render only:
## it reads S and the events, never writes them.
##   --noanim              keep the placeholder box figures (A/B runs, tools)
##   --noragdoll           switch the active ragdoll and the overhaul layers off (A/B runs)
##   --anim-style=NAME     a timing profile from data/anim/profiles.json (snappy or fluid)
## Tools set `enabled` and `style_override` directly.

static var enabled: bool = true
static var style_override: String = ""
static var _args_read: bool = false
static var _style_arg: String = ""
static var _quality_arg: String = ""
static var _fighters: Dictionary = {}
static var _sid: int = 0
static var _last_tick: int = -1
## Cost counters for tools: microseconds spent in AnimFighter.solve, and how many solves.
## Tools set this to scan every bone for NaN each solve (the game checks two).
static var debug_checks: bool = false
static var joint_audit: bool = false   # the joint-limit lint: every fighter notes which stage first took a joint past its limits (AnimFighter.audit)
## The active ragdoll (docs/animation/overhaul-plan.md): tools turn it off for the A/B; the host sets reduced_motion from the
## player's setting (it scales the ragdoll to 35% and turns the contact smear off).
static var ragdoll_enabled: bool = true
static var blow_join: bool = false        # --blowjoin: the blow's own snap is smoothed as a join (how it played before 2026-10-01 unit T), for an A/B
static var last_stand_poses: bool = true   # the last stand's body cue (docs 9.20); --no-last-stand-poses switches it off
static var pair_live: bool = true           # the launch pair play their own waves live (strikes, entries, blast presses, taunts: docs/animation/pair-live.md); --no-pair-live switches it off (the before)
static var hand_tips: bool = true             # a blow shows the hand state of its tip (data/anim/tips.json: the rival's heavies close to a fist); --no-hand-tips switches it off
static var intro_gestures: bool = true         # the sim's intro_gesture events play the fighter's own motion for the intent (docs/animation/intro-gestures.md); inert until the composer sends them; --no-intro-gestures switches it off
static var strength_styles: bool = false      # force a brawl beat's strength and burst number over the beat's own explicit `style` (`speed` for a light, `heavy` for a wound blow): the nine cells' looks (Y the medium row, B the super row, a held X's blows the burst row, the wind-ups whole, the held charge, the armour read) on a sim that still stamps the style. false (the shipped default) is today's picture.
static var fighter_ease: bool = true          # each fighter's own ease rows (data fighters.json `ease`): fluid arcs for one, snappy lines for the other, inside the one clock; false is the before
static var free_arm_slew: bool = true         # the free arm of a blow turns at a bounded rate (data joints.json slew); false is the before
static var source_limits: bool = true          # the contact solve and the join smoothing keep their limbs inside the joint limits themselves (no hard correction left for the last pass); false is the before
static var hand_retreat: bool = true          # a hand blow whose target is behind the shoulder gives ground the same way (its own switch: Combat rules on it, and the answer is data too, limbs.hand.min_fwd 0); false is the before
static var rd_variety: bool = true           # RG0 (docs/animation/ragdoll-physics-paper.md): each launch flails its own way (a hash of the slot and the launch number) and a bounce folds or arches by the side that hit; false is the before
static var rd_weight: bool = true            # RG1: the ragdoll has weight: impulses by the opponent's tier over the body's mass, and a blow travels down the body (head first, legs last); false is the before
static var rd_oop: bool = true             # RG3: six more degrees of freedom out of the plane (spine twist and side bend, head roll, each upper arm's twist, the pelvis's twist): a flailing body turns about its long axis as a rag does. On by default (Orb, 2026-10-25); --no-rd-oop is the before
static var air_brake: bool = true            # RG2: the sim's air brake braces a launched fighter against his velocity (an `air_brake` event; inert without one); --no-air-brake is the before
static var chain_poses: bool = true          # RG4: World's interior contacts and its lodge play the ceiling's slam and rebound and the climb out (data/anim/chain.json); inert without those events; --no-chain-poses is the before
static var wall_body: bool = true            # the body at a building: the curl, the slap, held in the wall and prying loose, the fold going through (data/anim/wall_body.json); inert without the projectile meeting (S.meetOn); --no-wall-body is the before
static var won_follow: bool = true   # a won struggle: the hand stays while his beam runs, then eases down with a recoil (false: won_ticks, as before)
static var wall_limp: bool = true   # a limp body takes no brace and no roof balance from the wall layer (off: as it was, for the check's control)
static var tumble_brace: bool = false       # OFF: a skid that slows into a tumble braces too (no `land` event is sent there; the body reads f.tumbleT); --tumble-brace turns it on
static var slide_proud: bool = false        # OFF: the proud fighter performs his slide, beat by beat by the speed he has left (data/anim/slide.json); --slide-proud turns it on
static var roll_over: bool = false          # OFF: a felled body that rolls in the match is seen to roll over once (--roll-over; data/anim/slide.json roll)
static var slide_all: bool = false          # OFF: the performed slide on every body that slides lying down, not the Anti-hero alone; a beaten pack body plays it without the try (--slide-all; slide_proud has to be on)
static var slide_untouched: bool = false    # OFF: a skid nobody answers: no try and no fall, the ground jolts the shoulders, hips and boots, and a hop stays low; --slide-untouched turns it on (slide_proud has to be on)
static var slide_tumble: bool = false       # OFF: a skid that goes over partway is turned over once (--slide-tumble; slide_proud has to be on)
static var slide_takeoff: bool = false      # OFF: a take-off from a skid: the kick-off and the leaning rise (--slide-takeoff; slide_proud has to be on)
static var slide_rungs: bool = false        # OFF: a skid's "can take off" and "too tired" states, and the hard breath when stamina is paid (--slide-rungs; slide_ladder has to be on)
static var slide_ladder: bool = false       # OFF: in a match with the skid's ways out (f.skd), the postures follow its open, close, fall and get-up; --slide-ladder turns it on (slide_proud has to be on)
static var grip_layer: bool = true            # the clinch's grip layer (docs/animation/clinch-sizing.md slice C2): the sim's hold read mixes the clinch poses in and puts each gripping hand on its region of the partner; inert without a read; --no-grip-layer is the before
static var recoil_flips: bool = true          # recoil exits and ricochets (docs/combat/choreography-feel.md): Encounter's cue `recoil` turns the struck body over in an arc (back flip, handspring, back tuck, skip, ricochet); inert without the cue; --no-recoil-flips is the before
static var stick_pre: bool = true             # the right stick's strike drawn before the request starts (Controls' hub.strike_pre(slot), published only with switches.quickRead): the host fills `strike_pre`; --no-stick-pre is the before
static var strike_pre: Dictionary = {}       # slot -> {dir, depth} from the host each frame; {} with the quick read off
static var beam_shove: bool = true            # the body of a beam's shove (Encounter's cue beam_shove on the one thrown back): thrown back, then digging in, fitted to the slide; --no-beam-shove is the before
static var juggle_poses: bool = true         # a broken pack body's juggle, slam and guard, and the seat's slam piece (docs/animation/juggle.md); --no-juggle-poses is the before. Nothing changes until the sim sends the juggle's cues
static var horde_strikes: bool = true        # a seat's own X, Y and B in a horde match draw their strike (no exchange: a private record of the blow, from f.hd.w and f.hd.at); docs/animation/horde-strikes.md; --no-horde-strikes is the before
static var finish_hold: bool = true          # the striker held in the shape of the way the aimed finisher sent the body (Encounter's horde_blow cause; docs/animation/finish-hold.md); --no-finish-hold is the before. Nothing changes with the finisher off
static var horde_poses: bool = true          # a horde match's pack and players on the body: the wind-up tells, the swing, the reel, the fallen and downed poses, the flinch, the worn stages (docs/animation/horde-poses.md); --no-horde-poses is the before. Nothing changes with the horde switch off
static var snap_poses: bool = true           # the gravity well's snap on the body (Encounter's lunge cue marked snap, snap_miss, charge_in_place; wave snap1; docs/animation/snap-poses.md); --no-snap-poses is the before
static var pile_charge: bool = true          # the charged strike held in Pile-On (Encounter's cue horde_charge; docs/animation/pile-charge.md); --no-pile-charge is the before
static var plant_poses: bool = true          # the charge planted in place under grabCharge (Encounter's cue charge_plant): the look 4 ticks after the plant (docs/animation/charge-plant.md); --no-plant-poses is the before
static var brawl_charge: bool = true         # the brawl's charged stick on the body: the charged piece's chamber while held, and the contact drawn when the blow's send ends the exchange under it (docs/animation/brawl-charged-release.md); --no-brawl-charge is the before
static var brawl_aim: bool = true            # that contact is solved onto the rival where he was hit; --no-brawl-aim leaves it as the pose has it
static var ender_contact: bool = true        # a launcher that ends the brawl as it lands draws its contact: a rising strike for an arm, a rising kick or knee for a leg; --no-ender-contact is the before
static var contact_makeup: bool = true      # a blow in reach that a joint limit leaves short of the defender is closed by the body (docs/animation/contact-makeup.md); --no-contact-makeup is the before
static var ender_heavy: bool = false         # the same drawing of contacts for the other brawl enders (charged heavies), each with its own key: off, ten of the twenty-three read worse than today; --ender-heavy
static var press_ack: bool = true            # the anticipation of a press that has to wait (Encounter's cue press_ack, text queued): the first frames of the wind-up on the press tick, handed over to the real one; --no-press-ack is the before
static var flight_loco: bool = true           # flight locomotion (data/anim/locomotion.json): the lean spring, the braking flare, the dash's coil, the bank and the hover's breath, read from the sim's velocity; --no-flight-loco is the before
static var ground_loco: bool = true           # ground locomotion (data/anim/ground_motion.json): the gait, the kick-off and the landing by surface, read from the sim's velocity and ground; --no-ground-loco is the before
static var secondary_motion: bool = true      # follow-through of the head, upper back and forearms on every change of velocity and every blow (data/anim/secondary.json); --no-secondary is the before
static var pop_juggle: bool = true            # the popped fighter's rise, hang, fall, slam, burst and landing drawn from Encounter's cue `pop` (data/anim/pop.json); --no-pop is the before
static var air_recover: bool = true         # a launched body that gets control back in the air at speed catches itself (data/anim/locomotion.json `recover`); --no-air-recover is the before
static var hit_variants: bool = true          # hit reactions with variety (data/anim/reactions.json): a variant by the blow's weight, direction and body part, never the last one twice, and a recovery; --no-hit-variants is the before
static var beam_hand: bool = true            # in a struggle that ends in a blast (beamStruggle.burst) the firing hand stays out while the beam pours, and the winner's through the blast; --no-beam-hand is the before
static var struggle_dig: bool = true         # the beam struggle's dig-in (S.game.clash.mid): the pushed-back fighter sinks, trembles and is dragged back along the ground, the winner leans in; --no-struggle-dig is the before
static var grip_feed: bool = true            # the grip fed from the sim's grapple (DirGrapple.now and its cues) as five stages: the reach, the tie-up by grade, the pummel, the leader's set and the cave; inert with the grapple off; --no-grip-feed is the before
static var shiver_by_weight: bool = true       # the struck body's shake follows the hit-stop's weight (2 ticks a little over half, 8 as before, 24 at 1.6) and a blow with no stop of its own (a mash's later blows) still shakes, small; --no-shiver-weight is the before
static var carry_solve: bool = true            # a listed blow's forward carry goes through the contact solve (the hand stays on the defender while the body drives on) and its striking arm's release is rate-limited (data/anim/follow_through.json); --no-carry-solve is the before
static var follow_through: bool = true        # a listed blow's body carries its weight on after the contact and settles (data/anim/follow_through.json), and a mashed string's next wind-up lets the last blow's contact solve go over a few ticks instead of in one; --no-follow-through is the before
static var rush_ring: bool = true            # the last solved poses are kept during any rush, not only a styled blow (press_pose, for VFX's copies along a lunge); --no-rush-ring is the before
static var step_latch: bool = true          # a body set back to reach a defender stays set back through the hold and the follow of the blow (it followed the limb home and hopped forward up to 16 units in one tick at the hold's end); --no-step-latch is the before
static var rush_brace: bool = true           # the braced stop at the end of a lunge or a zip (data/anim/agency.json rush_brace, docs/animation/rush-brace.md); --no-rush-brace is the before
static var lead_in: bool = true               # the body's lead-in to a listed blow (data/anim/lead_in.json): hips, spine, legs and the free arm ease toward the contact key over the last ticks, the striking limb still lands on the contact tick; --no-lead-in is the before
static var kick_retreat: bool = true          # a kick whose hips are past its target gives ground instead of swinging the thigh back through its limit (data sockets.json limbs.foot.min_fwd); false is the before
static var mash_press: bool = true            # a run of mashed blows leans in (data styles.<style>.press_run); false is the before
static var march: bool = true                  # a mashed heavy takes a footfall (data styles.super.march); false is the before
static var dig_in: bool = true               # the held X digs in: the legs keep the set pose through a burst's stream (data styles.burst.dig); false is the before
static var plain_pin: bool = true              # a plain light (one light, no flurry, no chain) keeps its hand set on the target for the data's `beat.plain_light.pin_ticks` while the body goes on (the perfect follow-up's window opens as it lets go); a beat's own `plain: true` does the same. false is today's picture
static var hook_seen: bool = false            # set by the first brawl beat that carries a strength and no style row of its own: Encounter's hook (the brawl asks by cell and no longer names a style) has landed, so the nine cells' looks are the picture with no switch to flip
static func second_pass() -> bool:
	return strength_styles or hook_seen
static var medium_wind: bool = true          # Combat's eight rules for a medium on Y's 12-tick wind-up (data/anim/medium_wind.json): a flatter chamber, a half step; false is the before (tools)
static var press_styles: bool = true         # the three press styles (tech, speed, heavy) move the body through a strike (docs/animation/press-styles.md); ON by default since 2026-10-08 (brawl B1 stamps every blow's beat); --no-press-styles switches it off (the before), Shift+F7 flips it with VFX's looks
static var flight_lead: bool = true         # a fast launched body flies head first (docs 9.23); --no-flight-lead switches it off (the before)
static var zip_lead_cap: bool = true        # the zip's pitch does not tip a fast body back onto its feet after the lead stood it up (AnimZip._off_the_feet); --no-zip-lead-cap is the before
static var agency_poses: bool = true       # the agency slice's events (knockback, embed, the far taunt, the charges) play their poses (docs 9.22); --no-agency-poses switches them off
static var intro_poses: bool = true        # the opening's fall, landing and staredown (docs 9.19); --no-intro-poses switches them off
static var air_arrival: bool = true   # the air arrival for a hovering start; --no-air-arrival (or window.__noair in a study) draws the ground landing
static var target_body: bool = true    # the kept target's body cue in Pile-On (Encounter's cue horde_target, with its switch on): the head and chest turn to the target, the target squares up, the ready stance with nobody (docs/animation/target-body.md); --no-target-body is the before. Nothing changes with the switch off
static var ground_poses: bool = true       # World's ground-contact events play their poses and sequences (docs 9.18); --no-ground-poses switches them off
static var step3_cues: bool = true         # Encounter's step 3 cue events (perfect_block, reversal, dodge_cancel, burst, burst_absorbed) play their pose sequences: ON (they are the only feedback for live mechanics); --no-step3-cues switches them off
static var wave1_live: bool = false        # --wave1-live: wave 1's key sets are in the pick lists (go-live step 1, docs/combat/pending/golive-step1.md); OFF by default
static var force_target: String = ""      # a lab switch (--target=arm_r): every blow aims at this socket instead of its key set's own
static var force_keyset: String = ""      # a lab switch (--keyset=strike.elbow): every blow plays this key set, to test a limb that no pick uses yet
static var reduced_motion: bool = false
## Feet planted on the slope under a standing fighter, and a skid pitched to the ground (overhaul unit D); tools turn it off for the A/B.
static var ground_feet: bool = true
## The quality switch (overhaul unit H): a level from data/anim/quality.json switches whole layers off for the web's low setting and
## old laptops. Tools switch single layers off with `layers_off` to measure what each costs (solve_bench).
static var quality: String = "high"
static var layers_off: Dictionary = {}
static var _quality_off: Dictionary = {}
## The player's own animation level (Settings: Performance), apart from VFX's: "" follows VFX (low when VFX is LOW, else high), or a level name from data/anim/quality.json.
static var quality_pref: String = ""


static func set_quality(level: String) -> void:
	AnimData.load_all()
	quality = level
	_quality_off.clear()
	for nm in AnimData.quality_levels.get(level, []):
		_quality_off[String(nm)] = true


## The level main.gd sets each frame: the player's own when there is one, else as VFX's quality has it (low at its lowest).
static func quality_for(vfx_low: bool) -> String:
	AnimData.load_all()
	if quality_pref != "" and AnimData.quality_levels.has(quality_pref):
		return quality_pref
	return "low" if vfx_low else "high"


## The slide's two switches: data/anim/slide.json `enabled` and `tumbleBrace` (the keys a trial build turns on), with the command line over them
## (--slide-proud and --tumble-brace turn one on, --no-slide-proud and --no-tumble-brace keep the data from doing it). It only ever turns a switch on,
## so a tool that has set one keeps it.
static func slide_switches(d: Dictionary) -> void:
	var a: PackedStringArray = OS.get_cmdline_user_args()
	slide_proud = slide_proud or a.has("--slide-proud") or (bool(d.get("enabled", false)) and not a.has("--no-slide-proud"))
	tumble_brace = tumble_brace or a.has("--tumble-brace") or (bool(d.get("tumbleBrace", false)) and not a.has("--no-tumble-brace"))
	roll_over = roll_over or a.has("--roll-over") or (bool(d.get("roll", {}).get("enabled", false)) and not a.has("--no-roll-over"))
	slide_all = slide_all or a.has("--slide-all") or (bool(d.get("all", false)) and not a.has("--no-slide-all"))
	slide_untouched = slide_untouched or a.has("--slide-untouched") or (bool(d.get("untouched", false)) and not a.has("--no-slide-untouched"))
	slide_ladder = slide_ladder or a.has("--slide-ladder") or (bool(d.get("ladder", false)) and not a.has("--no-slide-ladder"))
	slide_tumble = slide_tumble or a.has("--slide-tumble") or (bool(d.get("tumble", false)) and not a.has("--no-slide-tumble"))
	slide_takeoff = slide_takeoff or a.has("--slide-takeoff") or (bool(d.get("takeoff", false)) and not a.has("--no-slide-takeoff"))
	slide_rungs = slide_rungs or a.has("--slide-rungs") or (bool(d.get("rungs", false)) and not a.has("--no-slide-rungs"))


## Whether an overhaul layer runs: the master switch (--noragdoll), the quality level and the tools' own switches.
static func layer(name: String) -> bool:
	if not ragdoll_enabled:
		return false
	if name == "feet" and not ground_feet:
		return false
	return not _quality_off.has(name) and not layers_off.has(name)
static var solve_usec: int = 0
static var solve_count: int = 0
static var consume_usec: int = 0   # the bench: wall time inside consume, and how many calls
static var consume_count: int = 0
static var tick_fast: bool = true   # the per-tick work (the ragdoll step, the cloth and follow-through springs) worked out once a tick; --no-tick-fast is the version before (docs/animation/tick-cost.md)
static var beam_aim_poses: bool = true       # the right stick's beam (docs/animation/stick-class.md): a firing pose by aim (up and down at 45 degrees, behind him) and a snap pose, from data/anim/pair_live.json `roles.<fighter>.beam`; a fighter with none casts as ever; --no-beam-aim-poses is the before


static func _read_args() -> void:
	if _args_read:
		return
	_args_read = true
	for a in OS.get_cmdline_user_args():
		if a == "--noanim":
			enabled = false
		elif a == "--noragdoll":
			ragdoll_enabled = false
		elif a == "--no-beam-aim-poses":
			beam_aim_poses = false
		elif a == "--no-last-stand-poses":
			last_stand_poses = false
		elif a == "--no-agency-poses":
			agency_poses = false
		elif a == "--no-pair-live":
			pair_live = false
		elif a == "--press-styles":
			press_styles = true
		elif a == "--no-intro-gestures":
			intro_gestures = false
		elif a == "--no-press-styles":
			press_styles = false
		elif a == "--no-hand-tips":
			hand_tips = false
		elif a == "--no-flight-lead":
			flight_lead = false
		elif a == "--no-zip-lead-cap":
			zip_lead_cap = false
		elif a == "--no-intro-poses":
			intro_poses = false
		elif a == "--no-air-arrival":
			air_arrival = false
		elif a == "--no-target-body":
			target_body = false
		elif a == "--no-ground-poses":
			ground_poses = false
		elif a == "--rd-oop":
			rd_oop = true
		elif a == "--no-rd-oop":
			rd_oop = false
		elif a == "--no-air-brake":
			air_brake = false
		elif a == "--no-chain-poses":
			chain_poses = false
		elif a == "--no-wall-body":
			wall_body = false
		elif a == "--tumble-brace":
			tumble_brace = true
		elif a == "--slide-proud":
			slide_proud = true
		elif a == "--slide-untouched":
			slide_untouched = true
		elif a == "--slide-ladder":
			slide_ladder = true
		elif a == "--no-grip-layer":
			grip_layer = false
		elif a == "--no-recoil-flips":
			recoil_flips = false
		elif a == "--no-stick-pre":
			stick_pre = false
		elif a == "--no-beam-shove":
			beam_shove = false
		elif a == "--no-beam-hand":
			beam_hand = false
		elif a == "--no-horde-strikes":
			horde_strikes = false
		elif a == "--no-juggle-poses":
			juggle_poses = false
		elif a == "--no-finish-hold":
			finish_hold = false
		elif a == "--no-horde-poses":
			horde_poses = false
		elif a == "--no-snap-poses":
			snap_poses = false
		elif a == "--no-pile-charge":
			pile_charge = false
		elif a == "--no-plant-poses":
			plant_poses = false
		elif a == "--no-brawl-charge":
			brawl_charge = false
		elif a == "--no-brawl-aim":
			brawl_aim = false
		elif a == "--no-contact-makeup":
			contact_makeup = false
		elif a == "--no-ender-contact":
			ender_contact = false
		elif a == "--ender-heavy":
			ender_heavy = true
		elif a == "--no-press-ack":
			press_ack = false
		elif a == "--no-lead-in":
			lead_in = false
		elif a == "--no-follow-through":
			follow_through = false
		elif a == "--no-rush-ring":
			rush_ring = false
		elif a == "--no-step-latch":
			step_latch = false
		elif a == "--no-rush-brace":
			rush_brace = false
		elif a == "--no-carry-solve":
			carry_solve = false
		elif a == "--no-flight-loco":
			flight_loco = false
		elif a == "--no-ground-loco":
			ground_loco = false
		elif a == "--no-secondary":
			secondary_motion = false
		elif a == "--no-tick-fast":
			tick_fast = false
		elif a == "--no-bake-frame":
			bake_frame = false
		elif a == "--no-pop":
			pop_juggle = false
		elif a == "--no-air-recover":
			air_recover = false
		elif a == "--no-hit-variants":
			hit_variants = false
		elif a == "--no-struggle-dig":
			struggle_dig = false
		elif a == "--no-grip-feed":
			grip_feed = false
		elif a == "--no-shiver-weight":
			shiver_by_weight = false
		elif a == "--step3-cues":
			step3_cues = true
		elif a == "--no-step3-cues":
			step3_cues = false
		elif a == "--wave1-live":
			wave1_live = true
		elif a.begins_with("--target="):
			force_target = a.substr(9)
		elif a == "--blowjoin":
			blow_join = true
		elif a.begins_with("--keyset="):
			force_keyset = a.substr(9)
		elif a.begins_with("--anim-quality="):
			_quality_arg = a.substr(15)
		elif a.begins_with("--anim-style="):
			_style_arg = a.substr(13)


## The LT zip (docs/animation/zip.md): the sim's zip tells the body of the zipper what it is (AnimZip.start: reading, btn, via and the phase ticks), that it ended early
## (caught, countered, cancelled) and that the fighter it strikes is held (carried by a tackle, lifted by a held A). A no-op unless press_styles is on.
static func zip_start(S: SimState, f, spec: Dictionary) -> void:
	AnimZip.start(fighter(S, f), spec, S.T)


static func zip_end(S: SimState, f, reason: String) -> void:
	AnimZip.end(fighter(S, f), reason, S.T)


static func zip_held(S: SimState, f, kind: String, dur: float) -> void:
	AnimZip.held(fighter(S, f), kind, S.T, dur)


static func is_enabled() -> bool:
	_read_args()
	if _quality_arg != "" and quality != _quality_arg:
		set_quality(_quality_arg)
	return enabled


static func style() -> String:
	_read_args()
	if style_override != "":
		return style_override
	return _style_arg if _style_arg != "" else AnimData.default_profile


## True when a style was forced (--anim-style or a tool): then every part uses that profile instead of Orb's per-part mix.
static func style_forced() -> bool:
	_read_args()
	return style_override != "" or _style_arg != ""


## The facing a view should draw this fighter with: the opponent's side in an exchange, the travel direction on the run
## (the sim's own `face` when the mannequin is off).
static func face_for(S: SimState, f) -> float:
	if not is_enabled():
		return f.face
	return fighter(S, f).update_face(S, f)


static func profile() -> Dictionary:
	return AnimData.profile(style())


static func _sync(S: SimState) -> void:
	S = _root(S)   # a view of another fight is its match's state: it must not look like a new match
	if S.get_instance_id() != _sid or S.tick < _last_tick:
		_fighters.clear()
		_sid = S.get_instance_id()
	_last_tick = S.tick


## The other fights of a stage (sim/core/stage.gd, docs/architecture/fight-swap.md and cross-fights.md): S holds one fight at a time, fight 0 between ticks, and the others sit in `S.stage.fights[k]` as records. Every layer reads its
## pair, its exchange and its clock from the S it is given (`S.fighters`, `S.dirS`, `S.T`, `S.game`, `S.beams`, the world), so the bodies of fight k are drawn by handing them a READ-ONLY VIEW of S whose swapped fields are
## that fight's own record, the same fields `SimStage._swap` exchanges: `RenderAnim.solve(view, view.fighters[i])` and `RenderAnim.consume(view, events_of_fight_k)`. Nothing is swapped in S (the view is a copy of
## its references; it never writes the sim) and S.stage.cur stays what it was. The view is the same object every frame for a fight, refreshed on each ask; `fight_view(S, k)` is S itself for the fight S holds, and for any match
## with no stage. A view has `stage` null and a meta `root` (the real S) and `fight` (k), so `_sync` does not reset the bodies and a body's input slot is `fight * 2 + its place` (AnimFighter.gslot).
const _VIEW_FIELDS: Array = ["fighters", "dirS", "T", "dt", "rng", "game", "world", "beams", "shots", "shotSeq", "mood", "pause", "hs", "cata", "epoch", "popHist", "waterWin", "waterTick", "aftermathJobs", "out"]
static var _views: Dictionary = {}
static var _view_props: Array = []


static func fight_view(S: SimState, k: int) -> SimState:
	var root: SimState = _root(S)
	var st = root.stage
	if st == null or k == int(st.cur) or k < 0 or k >= st.fights.size():
		return root
	var V: SimState = _views.get(k)
	if V == null or V.get_meta("root") != root:
		V = SimState.new()
		V.set_meta("root", root)
		V.set_meta("fight", k)
		_views[k] = V
	if _view_props.is_empty():
		for p in root.get_property_list():
			if (int(p.usage) & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0 and String(p.name) != "stage":
				_view_props.append(String(p.name))
	for n in _view_props:
		V.set(n, root.get(n))
	var r = st.fights[k]
	for n in _VIEW_FIELDS:
		V.set(n, r.get(n))
	V.stage = null
	return V


## The match's own state: S itself, or the one a view was made from.
static func _root(S: SimState) -> SimState:
	if S != null and S.has_meta("root"):
		return S.get_meta("root")
	return S


## Which fight a state's bodies belong to (0 for a match with no stage).
static func fight_of(S: SimState) -> int:
	return int(S.get_meta("fight")) if S.has_meta("fight") else 0


## A seat's target changed (Encounter's cue horde_target: text the cause, source "keys|had|own", keys the new target's, empty for nobody). The seat's own head and chest read the sim's target every frame (AnimFighter._target_layer), so
## what this adds is the other half: the new target squares up to the seat (docs/animation/target-body.md). Render only; nothing is written to the sim.
static func horde_target_cue(S: SimState, who: int, e) -> void:
	var key: String = String(e.source).split("|")[0]
	var af: AnimFighter = fighter(S, S.fighters[who])
	af.debug["tg_changes"] = int(af.debug.get("tg_changes", 0)) + 1
	if key == "":
		return
	for k in range(S.fighters.size()):
		if k != who and String(S.fighters[k].keys) == key:
			fighter(S, S.fighters[k]).on_square_up(S, who, int(e.tick))
			return


## The horde: a slot is given a new body (the cue horde_arrive, or horde_join with "fresh"; docs/animation/horde-strikes.md). SimHorde.fresh rewrites the same fighter object, and the per-body state here is keyed by that object, so the
## body is forgotten and built again on its next ask: none of the last body's springs, ragdoll, cue or blow state, and its own fighter's lists. The version counter goes on (a view skips bone writes when it has the version it last wrote).
static func horde_fresh(S: SimState, f) -> void:
	if not horde_poses or not S.hordeOn:
		return
	var id: int = f.get_instance_id()
	var old = _fighters.get(id)
	if old == null:
		return
	_fighters.erase(id)
	fighter(S, f).version = old.version + 1


## Pile-On: a body that has gone away (out of the run, not drawn) is not worked on until it is back. On its first tick away its animation state is forgotten, as a slot's new body's is (horde_fresh), so it comes back
## started afresh on purpose: none of the springs, ragdoll or cue state it left with, frozen part way. The version goes on, so its view writes it anew. A body that has not been built yet is not built.
## Part of the horde's pictures: with --no-horde-poses (the before) an away body is ticked and keeps its state, as it did.
static func _rest(S: SimState, f) -> void:
	var id: int = f.get_instance_id()
	var old = _fighters.get(id)
	if old == null or old.resting:
		return
	_fighters.erase(id)
	var af: AnimFighter = fighter(S, f)
	af.version = old.version + 1
	af.resting = true


## A felled body was carried to a flight slot (cue horde_carry: actor the flight slot j, text the place k it left; docs/sim/fall-flight-api.md): the sim swapped the two slots' fighter objects. Every pose and bit of animation state
## is kept by the fighter object, so the states have swapped with them: nothing is copied, dropped or restarted, and both falls run on (the other body may be one that landed in the flight slot on this very tick). What goes by slot is
## set here for both: the input slot, and the versions, put past either's so each slot's view writes the bones of the body it now holds. `AnimFighter.slot` stays as it was built: it only seeds a body's small variations.
static func horde_carry(S: SimState, j: int, k: int) -> void:
	if k < 0 or k >= S.fighters.size():
		return
	var pair: Array = [[_fighters.get(S.fighters[j].get_instance_id()), j], [_fighters.get(S.fighters[k].get_instance_id()), k]]
	var top: int = 0
	for p in pair:
		if p[0] != null:
			top = maxi(top, p[0].version)
	for p in pair:
		if p[0] != null:
			p[0].version = top + 1
			p[0].gslot = fight_of(S) * 2 + int(p[1])
			p[0].debug["horde_carries"] = int(p[0].debug.get("horde_carries", 0)) + 1


## The horde's fallen picture: the pose a knocked-out pack body is in, t seconds after the knock-out (knocked off its feet, down on its back, a bounce of the legs, then flat; the fallen of data/anim/horde.json, the same the body in
## the felled phase wears). A new pose each ask, not shared; never touches a body; null with the horde poses off, so a view keeps what it had. Apply it to a body with AnimBody.apply(p.q, p.hips, p.curl). The pose lies
## by itself (at rest its torso is flat, its hips on the floor): a view must not lay it down again. Facing is the view's, as for every pose.
static func lying_pose(t: float = 1.0e9) -> AnimPose:
	if not horde_poses or AnimData.horde.is_empty():
		return null
	AnimData.load_all()
	AnimData.ensure_wave("horde1")
	return fall_pose(AnimData.horde.fallen, t)


## The fall at t seconds: the keys are the phases of the sequence `stagger` names (each at its start; a single pose is one key at 0), then `pose` at in_ticks, blended key to key. Read only.
static func fall_pose(fk: Dictionary, t: float) -> AnimPose:
	var rest: AnimPose = AnimData.pose(String(fk.pose))
	var id: String = String(fk.stagger)
	var at: Array = []
	var keys: Array = []
	if AnimData.entries.has(id):
		var n: float = 0.0
		for ph in AnimData.entries[id].phases:
			at.append(n / 60.0)
			keys.append(AnimData.pose(String(ph.pose)))
			n += float(ph.get("ticks", 1))
	else:
		at.append(0.0)
		keys.append(AnimData.pose(id))
	at.append(float(fk.in_ticks) / 60.0)
	keys.append(rest)
	var i: int = 0
	while i < keys.size() - 2 and t >= float(at[i + 1]):
		i += 1
	var a: AnimPose = keys[i]
	var b: AnimPose = keys[i + 1]
	var u: float = clampf((t - float(at[i])) / maxf(float(at[i + 1]) - float(at[i]), 0.001), 0.0, 1.0)
	var p := AnimPose.new()
	p.id = "hz.lying"
	p.family = rest.family
	p.q.assign(a.q)
	AnimPose.mix(p.q, b.q, u)
	p.hips = a.hips.lerp(b.hips, u)
	p.curl = a.curl.lerp(b.curl, u)
	return p


static func fighter(S: SimState, f) -> AnimFighter:
	_sync(S)
	var id: int = f.get_instance_id()
	var af = _fighters.get(id)
	if af == null:
		AnimData.load_all()
		af = AnimFighter.new(S.fighters.find(f))
		af.gslot = fight_of(S) * 2 + af.slot
		af.pair_key = AnimData.ensure_fighter(String(f.id))   # his own waves, baked when his first body is built (the match-start cost)
		_log_pair_bake(S)
		_fighters[id] = af
	return af


## The fighter's pose for this frame, solved on the first ask (the other panes reuse it).
static func solve(S: SimState, f) -> AnimFighter:
	var af: AnimFighter = fighter(S, f)
	if af.frame != _frame_key(S):
		if finish_hold and S.hordeOn and f.hd != null:
			_finish_order(S, f, af)
		var t0: int = Time.get_ticks_usec()
		af.solve(S, f, profile())
		solve_usec += Time.get_ticks_usec() - t0
		solve_count += 1
	return af


## The two of a finish's stop, in one order whichever view asks first: the held body is solved before its striker, so the blow is aimed at the hit frame that is drawn. The body is handed the striker's solve, to meet what is still short.
static func _finish_order(S: SimState, f, af: AnimFighter) -> void:
	var me: int = S.fighters.find(f)
	var k: int = DirHorde._tg(f, DirFinish.F_HB) - 1 if me < SimHorde.seats else -1   # (only a player's seat holds anybody)
	if k >= 0 and k < S.fighters.size() and k != me:
		solve(S, S.fighters[k])
	elif DirFinish.held(f):
		for q in range(mini(SimHorde.seats, S.fighters.size())):
			var A = S.fighters[q]
			if A != f and A.hd != null and DirHorde._tg(A, DirFinish.F_HB) - 1 == me:
				af.fin_holder = fighter(S, A)
				return


## Bodies given a tick so far (the check of away bodies reads it, and a bench may).
static var tick_bodies: int = 0


## Each tick's events, from the host (main.gd's drained handler): ticks step the springs, cues start poses, hits start
## reactions.
static func consume(S: SimState, events: Array) -> void:
	if not is_enabled():
		return
	var c0: int = Time.get_ticks_usec()
	_sync(S)
	AnimData.load_all()
	# a carried body (cue horde_carry): the two slots' bodies are swapped before anything of the tick is read, as the sim has already renamed the tick's own events (a body that landed in the flight slot this tick is named by the place now)
	if S.hordeOn:
		for e in events:
			if e.type == "cue" and String(e.kind) == "horde_carry" and int(e.actor) >= 0 and int(e.actor) < S.fighters.size():
				horde_carry(S, int(e.actor), int(String(e.text)))
	# a pack body that shrugged a blow this tick (cue horde_shrug) takes no flinch from that blow; read first, as the blow's damage comes before the cue
	var shrugged: Dictionary = {}
	if horde_poses and S.hordeOn:
		for e in events:
			if e.type == "cue" and String(e.kind) == "horde_shrug":
				shrugged[Vector2i(int(e.actor), int(e.tick))] = true
			elif e.type == "cue" and String(e.kind) == "horde_blow" and String(e.text) == "half":
				for hk in range(S.fighters.size()):   # (the cue's actor is the seat; its source is the body's key, which belongs to the slot)
					if hk >= 2 and String(S.fighters[hk].keys) == String(e.source):
						fighter(S, S.fighters[hk]).on_half(int(e.tick))
						break
	for e in events:
		match e.type:
			"tick":
				if _bake_tick(S):   # the incremental bake: a slice of the queue once a drawn frame (docs/animation/incremental-bake.md, tick-cost.md)
					_log_pair_bake(S)
				for f in S.fighters:
					if horde_poses and S.hordeOn and f.out:
						_rest(S, f)   # Pile-On: an away body is not drawn and gets no work
						continue
					var af: AnimFighter = fighter(S, f)
					af.resting = false
					tick_bodies += 1
					af.on_tick(float(e.dt), bool(e.frozen), S, f)
			"crater":
				# a crater was dug: a fighter near it feels it (the energy and the distance set how much)
				for f in S.fighters:
					var dxc: float = absf(SimWrap.sdx(f.x, float(e.x)))
					if dxc < 700.0:
						fighter(S, f).on_shock(S.T, clampf(float(_ev(e, "energy", 1.0)) / 8.0, 0.2, 1.0) * (1.0 - dxc / 700.0))
			"interior_contact":
				# World's contact inside a building (kind the surface: face, floor, ceiling or wall; the normal nx, ny; vn, vt; punch: the slab broke; stop the ticks held): docs/animation/ragdoll-physics-paper.md section 5
				var ic: int = int(_ev(e, "actor", -1))
				if ic >= 0 and ic < S.fighters.size():
					fighter(S, S.fighters[ic]).on_interior_contact({"surface": String(_ev(e, "kind", "floor")), "nx": float(_ev(e, "nx", 0.0)), "ny": float(_ev(e, "ny", 1.0)), "vn": float(_ev(e, "vn", 0.0)), "vt": float(_ev(e, "vt", 0.0)), "punch": bool(_ev(e, "punch", false)), "stop": int(_ev(e, "stop", 0))}, S.T)
			"building_hit":
				# the projectile meeting (sim/core/meet.gd): only its events carry a side; the brunt's own, older events of this type don't, and are left alone
				var wa: int = int(_ev(e, "actor", -1))
				if wall_body and String(_ev(e, "side", "")) != "" and wa >= 0 and wa < S.fighters.size():
					fighter(S, S.fighters[wa]).on_wall_hit(S, S.fighters[wa], {"text": String(_ev(e, "text", "")), "side": String(_ev(e, "side", "")), "b": int(_ev(e, "b", -1)), "x": float(_ev(e, "x", 0.0)), "k": float(_ev(e, "k", 0.0)), "dur": float(_ev(e, "dur", 0.0))})
			"lodge":
				# the last building of a chain holds him (hold seconds): the slump, the climb out and the stand
				var lg: int = int(_ev(e, "actor", -1))
				if lg >= 0 and lg < S.fighters.size():
					fighter(S, S.fighters[lg]).on_lodge(float(_ev(e, "hold", 0.6)), S.T)
			"skid":
				# the skid's ways out (docs/sim/pending/skid-ways/CONTRACT.md): the postures read f.skd; only a let-go that does nothing needs its event
				var sa: int = int(_ev(e, "actor", -1))
				if String(_ev(e, "text", "")) == "let_go" and not (String(_ev(e, "kind", "")) in ["up", "fall", "tumble", "takeoff"]) and sa >= 0 and sa < S.fighters.size():
					fighter(S, S.fighters[sa]).on_let_go_nothing(int(e.tick))
			"air_brake":
				# the sim's brake in the air (text start or end, kind the reason, amount the speed at the start)
				var ba: int = int(_ev(e, "actor", -1))
				if ba >= 0 and ba < S.fighters.size():
					fighter(S, S.fighters[ba]).on_air_brake(String(_ev(e, "text", "")), String(_ev(e, "kind", "")), float(_ev(e, "amount", 0.0)), S.T)
			"skim":
				# a launched fighter skipped off water: the event carries no actor, so it is the launched one at that x
				for f in S.fighters:
					if f.state == "launched" and absf(SimWrap.sdx(f.x, float(e.x))) < 120.0:
						fighter(S, f).on_skim(S.T, float(e.spd))
			"left_ground", "bounce", "land", "tumble_end", "journey_end":
				# World's ground-contact events (docs/world/ground-contact.md section 4); none exist until its G3 lands
				var ga: int = int(_ev(e, "actor", -1))
				if ga >= 0 and ga < S.fighters.size():
					var gd: Dictionary = {}
					for key in ["actor", "n", "k", "vn", "vt", "keep", "surface", "kind", "sina", "cause", "contacts", "dur", "spd", "vx", "vy", "slope", "lips", "nb", "z"]:
						var gv = e.get(key)
						if gv != null:
							gd[key] = gv
					var t_ev: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)   # the event's own time
					fighter(S, S.fighters[ga]).on_ground_event(String(e.type), gd, t_ev)
			"drop_start", "drop_land", "drop_end":
				# a zipper shot down on his way out (SimFighter.drop): the sim's events for the fall and the recovery
				var dr: int = int(_ev(e, "actor", -1))
				if dr >= 0 and dr < S.fighters.size():
					var t_dr: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					var dfa: AnimFighter = fighter(S, S.fighters[dr])
					match String(e.type):
						"drop_start":
							dfa.on_drop_start(t_dr)
						"drop_land":
							dfa.on_drop_land(t_dr)
						"drop_end":
							dfa.on_drop_end(String(e.kind), t_dr)
			"intro_gesture":
				# Narrative's gesture beat (docs/narrative/dynamic-intros.md section 11): kind is the intent, text the point it is at (land_first, look_start ...), actor the fighter's slot
				var gi: int = int(_ev(e, "actor", -1))
				if gi >= 0 and gi < S.fighters.size():
					var tb: bool = String(S.fighters[gi].state) == "intro"
					var tg: float = float(int(e.tick)) / 60.0 if tb else S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[gi]).on_gesture(String(_ev(e, "intent", String(e.kind))), tg, tb)
			"last_stand_ready", "last_stand_end":
				var gl: int = int(_ev(e, "actor", -1))
				if gl >= 0 and gl < S.fighters.size():
					var t_ls: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[gl]).on_last_stand(String(e.type), t_ls, float(_ev(e, "dur", 0.0)), String(e.kind))
			"intro_start", "entrance_fall", "entrance_land", "staredown_start", "clock_start":
				# the opening, on the sim's tick (the match clock is frozen until clock_start)
				var te: float = float(int(e.tick)) / 60.0
				var ga2: int = int(_ev(e, "actor", -1))
				if String(e.type) == "intro_start" or String(e.type) == "staredown_start" or String(e.type) == "clock_start":
					for f2 in S.fighters:
						fighter(S, f2).on_intro(String(e.type), te, float(_ev(e, "dur", 0.0)), String(e.kind))
				elif ga2 >= 0 and ga2 < S.fighters.size():
					# an air arrival (World's hovering start): the fall's end is above the ground, and the landing says mode "air"
					var lift: float = float(_ev(e, "y", 0.0)) - WorldWater.floorAt(S, S.fighters[ga2].x) if String(e.type) == "entrance_fall" else 0.0
					fighter(S, S.fighters[ga2]).on_intro(String(e.type), te, float(_ev(e, "dur", 0.0)), "", lift, String(_ev(e, "mode", "")))
			"transform":
				var who2: int = int(e.actor)
				if who2 >= 0 and who2 < S.fighters.size():
					fighter(S, S.fighters[who2]).on_transform(S.T, String(e.version))
			"knockback":
				var kv: int = int(_ev(e, "victim", -1))
				if kv >= 0 and kv < S.fighters.size():
					var t_kb: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[kv]).on_agency("knockback", t_kb, {"kind": String(e.kind), "dur": float(_ev(e, "dur", 0.5))})
			"shot_fire":
				var sa: int = int(_ev(e, "actor", -1))
				if sa >= 0 and sa < S.fighters.size():
					var t_sf: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[sa]).on_shot(String(e.kind), t_sf, S, S.fighters[sa], int(e.tick), int(_ev(e, "link", -1)))
			"shot_deflect":
				var sd: int = int(_ev(e, "actor", -1))
				if sd >= 0 and sd < S.fighters.size():
					var t_sd: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[sd]).on_deflect(t_sd, S, S.fighters[sd])
			"embed":
				var ke: int = int(_ev(e, "actor", -1))
				if ke >= 0 and ke < S.fighters.size():
					var t_em: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[ke]).on_agency("embed", t_em, {"dur": float(_ev(e, "dur", 60.0)) / 60.0})
			"cue":
				var who: int = int(e.actor)
				if horde_poses and S.hordeOn and who >= 0 and who < S.fighters.size() and (String(e.kind) == "horde_arrive" or (String(e.kind) == "horde_join" and String(e.text) == "fresh")):
					horde_fresh(S, S.fighters[who])   # a slot's new body: SimHorde.fresh reuses the fighter object, so the last body's springs, ragdoll and cue state go
				if horde_poses and juggle_poses and S.hordeOn and who >= 0 and who < S.fighters.size():
					var jk: String = String(e.kind)
					var t_jg: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					if jk == "horde_break" or jk == "horde_juggle" or jk == "horde_bounce" or jk == "horde_slam" or jk == "horde_guard" or (jk == "horde_fall" and String(e.text) == "down"):
						fighter(S, S.fighters[who]).on_juggle(S, S.fighters[who], jk, String(e.text), String(e.source), t_jg)
					elif jk == "horde_blow" and String(e.text) == "start":
						var sf: AnimFighter = fighter(S, S.fighters[who])
						sf._jg_press = DirHorde.pressPiece(S, S.fighters[who])   # the piece drawn at this press
						if String(e.source) == "slam":
							sf._jg_slam_tick = int(e.tick)
						sf.on_finish_press(sf.fin_way_for(S, S.fighters[who], String(e.cause)) if finish_hold else "")   # "" for any blow that is no finish; either way a new press ends a hold
					elif jk == "horde_blow" and (String(e.text) == "land" or String(e.text) == "whiff"):
						fighter(S, S.fighters[who]).on_finish_contact(S, S.fighters[who], String(e.text) == "land", int(_ev(e, "n", 0)))
					elif jk == "horde_finish":
						var fw: String = String(e.text)
						if int(e.attacker) >= 0 and int(e.attacker) < S.fighters.size():
							fw = fighter(S, S.fighters[int(e.attacker)]).fin_struck(fw)
						fighter(S, S.fighters[who]).on_finish_struck(fw)   # the finished body's hit frame, by the way it will go
				if horde_poses and pile_charge and S.hordeOn and who >= 0 and who < S.fighters.size() and String(e.kind) == "horde_b_piece":
					fighter(S, S.fighters[who]).on_b_piece(String(e.text), S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0), int(e.tick))
				if horde_poses and pile_charge and S.hordeOn and who >= 0 and who < S.fighters.size() and String(e.kind) == "horde_charge":
					fighter(S, S.fighters[who]).on_pile_charge(S.fighters[who], String(e.text), String(e.source), S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0), int(e.tick))
				if horde_poses and S.hordeOn and who >= 0 and who < S.fighters.size() and String(e.kind) == "horde_post":
					fighter(S, S.fighters[who]).on_post(String(e.text))
				if horde_poses and S.hordeOn and who >= 0 and who < S.fighters.size() and String(e.kind) == "horde_shrug":
					fighter(S, S.fighters[who]).on_shrug(S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0))
				if target_body and horde_poses and S.hordeOn and who >= 0 and who < S.fighters.size() and String(e.kind) == "horde_target":
					horde_target_cue(S, who, e)
				if AnimData.agency.get("cue_kinds", []).has(String(e.kind)):
					var t_ag: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					for ia in range(S.fighters.size()):
						if who < 0 or ia == who:
							fighter(S, S.fighters[ia]).on_agency(String(e.kind), t_ag, _taunt_ctx(S, S.fighters[ia]) if String(e.kind) == "taunt_start" else {})
				if AnimData.pair.get("cues", {}).has(String(e.kind)) and who >= 0 and who < S.fighters.size():
					var t_bc: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)
					fighter(S, S.fighters[who]).on_blast_cue(String(e.kind), t_bc, S, S.fighters[who])
				var t_cue: float = S.T - float(S.tick - int(e.tick)) * (1.0 / 60.0)   # the event's own time, not the end of the frame's
				if who >= 0 and who < S.fighters.size():
					# the brawl's perfect block and reversal (press-styles.md section 12): the staggered fighter (the cue's actor) reels in place for n ticks; the blocker's riposte is announced
					var kd: String = String(e.kind)
					if kd == "stagger" and (String(e.text) == "perfect_block" or String(e.text) == "reversal" or String(e.text) == "zip" or String(e.text) == "counter"):
						fighter(S, S.fighters[who]).on_stagger(String(e.text), int(_ev(e, "n", 0)), t_cue)
					elif kd == "zip_light" or kd == "zip_heavy":
						fighter(S, S.fighters[who]).on_zip_cue(kd, int(roundf(float(_ev(e, "amount", 0.0)))), int(_ev(e, "n", 0)), float(_ev(e, "dur", 0.0)), int(roundf(float(_ev(e, "x", 0.0)))), int(roundf(float(_ev(e, "y", 0.0)))), t_cue, String(e.text))
					elif kd == "zip_out":
						fighter(S, S.fighters[who]).on_zip_out(String(e.text), float(_ev(e, "x", 0.0)), float(_ev(e, "y", 0.0)), int(_ev(e, "n", 0)), int(roundf(float(_ev(e, "k", 0.0)))), t_cue)
					elif kd == "zip_end":
						zip_end(S, S.fighters[who], String(e.text))
					elif kd == "launcher_open":
						var lt: int = int(_ev(e, "target", -1))   # the staggered fighter shows the stagger; the fighter who may launch (the actor) carries the cue
						fighter(S, S.fighters[who]).on_launcher_open("actor", String(e.text), int(_ev(e, "n", 0)), S.tick, t_cue)
						if lt >= 0 and lt < S.fighters.size():
							fighter(S, S.fighters[lt]).on_launcher_open("target", String(e.text), int(_ev(e, "n", 0)), S.tick, t_cue)
					elif kd == "launcher_close":
						for ic in range(S.fighters.size()):
							fighter(S, S.fighters[ic]).on_launcher_close(String(e.text))
					elif kd == "recoil":
						# Encounter's recoil flip (DirRecoil): source the exit (skip, handspring, tuck, backflip) and dur its ticks to the landing; the sim's own bowed path carries him, the body only turns
						fighter(S, S.fighters[who]).on_recoil(String(_ev(e, "source", "")), int(roundf(float(_ev(e, "dur", 0.0)))), t_cue, float(_ev(e, "ux", 0.0)), float(_ev(e, "uy", 1.0)))
					elif kd == "lunge_light" or kd == "lunge_heavy" or kd == "return" or ((kd == "charge_light" or kd == "charge_heavy") and float(_ev(e, "amount", 0.0)) > 0.0):
						# the mid-band lunge's authored wind-up crouch (bands.lunge.windupTicks: light 6, heavy 10) and the return's: the cue comes on the press tick with `amount` the crouch's ticks, then the body moves
						fighter(S, S.fighters[who]).on_lunge_crouch("heavy" if kd.ends_with("heavy") else ("return" if kd == "return" else "light"), int(roundf(float(_ev(e, "amount", 0.0)))), t_cue)
						if String(_ev(e, "source", "")) == "snap":
							# the gravity well's snap: the same crouch, then the dart over the flight's own ticks (n)
							fighter(S, S.fighters[who]).on_snap(int(roundf(float(_ev(e, "amount", 0.0)))), int(_ev(e, "n", 0)), t_cue)
					elif kd == "charge_drop":
						fighter(S, S.fighters[who]).on_charge_drop(String(e.text))
					elif kd == "charge_plant":
						fighter(S, S.fighters[who]).on_charge_plant(String(e.text), t_cue, String(_ev(e, "source", "")))
					elif kd == "snap_miss":
						fighter(S, S.fighters[who]).on_snap_miss(String(e.text), t_cue)
					elif kd == "charge_in_place":
						fighter(S, S.fighters[who]).on_charge_place(t_cue)
					elif kd == "beam_end" and String(_ev(e, "source", "")) == "burst" and (String(e.text) == "time" or String(e.text) == "overwhelmed"):
						fighter(S, S.fighters[who]).on_beam_won(S)   # the struggle went off on the other: the winner's hand stays out
					elif kd == "beam_shove":
						# a beam fired from up close throws the other fighter back to the stand-off over the rush's own time (no damage, no stun): the body digs in for as long as the slide lasts
						var sr = S.fighters[who].rush
						fighter(S, S.fighters[who]).on_beam_shove(t_cue, maxf(float(sr.end) - S.T, 0.1) if sr != null else 0.25)
					elif kd == "press_ack" and String(e.text) == "queued":
						# a press that has to wait, on its press tick: source its button cell (x, y, b), n the tick it is due to start (-1 when the wait is not a cooldown), amount the ticks to it
						fighter(S, S.fighters[who]).on_press_ack(String(_ev(e, "source", "")), int(roundf(float(_ev(e, "n", -1.0)))), int(roundf(float(_ev(e, "amount", -1.0)))), t_cue)
					elif kd == "grapple_end":
						# the grapple's end: a throw (text throw_across, thrown_up, thrown_down or reversal, the actor the thrower) plays his own side of it; a send past him is the one he did not face
						var gt: int = int(_ev(e, "target", -1))
						var past: bool = false
						if gt >= 0 and gt < S.fighters.size():
							past = absf(S.fighters[gt].vx) > 1.0 and signf(S.fighters[gt].vx) != signf(SimWrap.sdx(S.fighters[who].x, S.fighters[gt].x))
						fighter(S, S.fighters[who]).on_grip_throw(String(e.text), past, t_cue)
					elif kd == "grapple_pummel":
						# a pummel for the better grip (text step or sharp): the free hand swims in
						fighter(S, S.fighters[who]).on_grip_pummel(String(e.text), t_cue)
					elif kd == "pop":
						# Encounter's pop (launch anywhere): the popped fighter is the actor; text up, slam, tech, burst or land, n the landing tick (on land 1 set, 0 reeling), dur the ticks up, amount the height in body heights
						fighter(S, S.fighters[who]).on_pop(String(e.text), int(roundf(float(_ev(e, "n", 0)))), float(_ev(e, "dur", 0.0)), float(_ev(e, "amount", 0.0)), t_cue)
					elif kd == "charge_full":
						fighter(S, S.fighters[who]).on_charge_full(t_cue)
					elif kd == "tech":
						fighter(S, S.fighters[who]).on_tech(t_cue)   # the rival's tech in the air (the chase's answer): a guard press timed to the chaser's arrival
					elif kd == "chase":
						fighter(S, S.fighters[who]).on_chase(String(e.text), int(roundf(float(_ev(e, "k", 0.0)))), int(_ev(e, "n", 0)), t_cue, S.tick)
					elif kd == "windup":
						fighter(S, S.fighters[who]).on_windup(String(e.text), String(_ev(e, "source", "")), float(_ev(e, "dur", 0.0)), int(_ev(e, "n", 0)), int(roundf(float(_ev(e, "k", 0.0)))), t_cue, S.tick)
					elif kd == "miss":
						fighter(S, S.fighters[who]).on_miss(String(e.text), int(_ev(e, "n", 0)), t_cue)
					elif kd == "double_hit":
						for idh in range(S.fighters.size()):
							fighter(S, S.fighters[idh]).on_double_hit(int(_ev(e, "n", 0)), int(roundf(float(_ev(e, "k", 0.0)))), t_cue)
					elif kd == "energy_reach" or kd == "energy_land":
						fighter(S, S.fighters[who]).on_energy(kd, String(e.text), float(_ev(e, "x", 0.0)), float(_ev(e, "y", 0.0)), int(roundf(float(_ev(e, "k", 0.0)))), t_cue)
					elif String(e.kind) == "riposte":
						fighter(S, S.fighters[who]).on_riposte(String(e.text), int(_ev(e, "n", 0)), S.tick)
				for i in range(S.fighters.size()):
					if who < 0 or i == who:
						fighter(S, S.fighters[i]).on_cue(String(e.kind), S.T, t_cue)
					elif who >= 0 and step3_cues:
						fighter(S, S.fighters[i]).on_cue_other(String(e.kind), t_cue)
			"damage":
				var v: int = int(e.victim)
				if v >= 0 and v < S.fighters.size() and String(e.kind) != "impact":
					var vf = S.fighters[v]
					var a: int = int(e.attacker)
					var front: bool = true
					if a >= 0 and a < S.fighters.size():
						front = SimWrap.sdx(vf.x, S.fighters[a].x) * fighter(S, vf).vface > 0.0
					var dm := Vector2.ZERO
					if a >= 0 and a < S.fighters.size():
						var atk = S.fighters[a]
						var dw := Vector2(SimWrap.sdx(atk.x, vf.x), vf.y - atk.y)
						if dw.length() > 1.0:
							dm = Vector2(dw.x * fighter(S, vf).vface, dw.y).normalized()
					if int(e.attacker) >= 0 and int(e.attacker) < S.fighters.size():
						fighter(S, S.fighters[int(e.attacker)]).on_landed(S.tick)
					var vfa: AnimFighter = fighter(S, vf)
					vfa.armoured = RenderAnim.second_pass() and bool(DirBrawl.winding(S, vf).get("armoured", false))   # a heavy winding or charging: a light does not shift him (the nine cells)
					# the tenth round: a plain light's hit is held (the attacker's hand stays on him for its pin: the flinch hangs that long); a duel of perfects' amplified send carries its level (`duel`, absent today)
					var hang: float = 0.0
					if a >= 0 and a < S.fighters.size() and String(e.kind) == "light":
						hang = clampf(fighter(S, S.fighters[a])._pin_until - S.T, 0.0, 0.2)
					if shrugged.has(Vector2i(v, int(e.tick))):
						continue
					var hit_k: float = float(AnimData.horde.get("reel", {}).get("half", {}).get("hit", 1.0)) if horde_poses and S.hordeOn and vfa._hf_tick == int(e.tick) else 1.0   # a flurry's half is a lighter hit
					vfa.on_hit(S.T, String(e.region), front, float(e.amount) / 70.0 * hit_k, String(e.kind), dm, float(e.amount) / 60.0 * hit_k, S.tick, hang, int(_ev(e, "duel", 0)), int(roundf(float(_ev(e, "stop", -1.0)))))
					if String(e.kind) == "guard" and a >= 0 and a < S.fighters.size():
						fighter(S, S.fighters[a]).on_blocked(S.T)
	consume_usec += Time.get_ticks_usec() - c0
	consume_count += 1


static var bake_frame: bool = true   # one slice per drawn frame, sized by the frame's time; --no-bake-frame is the version before (a slice every tick)
static var _bk_frame: int = -1
static var _bk_wall: int = 0
static var bake_slices: int = 0
static var bake_over_slices: int = 0
static var bake_done_tick: int = -1


## The tick's share of the incremental bake; true when the queue is empty. A frame can run several ticks (a slow device catches up), and each used to take its own slice, so a phone spent the slice's 4 ms on every tick of
## a drain that lasts a thousand. Now the first tick of a drawn frame bakes and the others do not; the slice is `bake.slice_us` while the intro plays (the bake has to be done before the fight), `bake.play_us` after it,
## and `bake.over_us` when the frame since the last slice took longer than `bake.over_ms` (the device is already behind). One piece is baked at least, so the queue always drains; what is asked for before it is baked is
## baked on the spot, so the poses are the same whichever tick bakes them (the render's wall clock never reaches the sim).
static func _bake_tick(S: SimState) -> bool:
	if AnimData.bake_idle():
		return true
	if not bake_frame:
		return AnimData.bake_pending() == 0
	var fr: int = Engine.get_process_frames()
	if fr == _bk_frame:
		return false
	_bk_frame = fr
	var now: int = Time.get_ticks_usec()
	var over: bool = _bk_wall > 0 and (now - _bk_wall) > AnimData.bake_over_ms * 1000
	_bk_wall = now
	var intro: bool = false
	for f in S.fighters:
		if f.state == "intro":
			intro = true
			break
	var budget: int = AnimData.bake_slice_us if intro else AnimData.bake_play_us
	if over:
		budget = mini(budget, AnimData.bake_over_us)
		bake_over_slices += 1
	bake_slices += 1
	return AnimData.bake_pending(budget) == 0


## One console line per run, once every fighter of the match that plays as the pair has baked his waves: how long the live loader took and how many poses it baked
## (docs/animation/split-bake-plan.md: the web build's number decides whether the incremental bake is built).
static var _bake_logged: bool = false
static func _log_pair_bake(S: SimState) -> void:
	if _bake_logged:
		return
	var keys: Dictionary = {}
	for fo in S.fighters:
		var k: String = AnimData.fighter_key(String(fo.id))
		if k != "":
			keys[k] = true
	if keys.is_empty() or AnimData.pair_lists.size() < keys.size() or not AnimData.bake_idle():
		return
	_bake_logged = true
	bake_done_tick = S.tick
	print("pair bake: %d ms, %d poses" % [int(round(float(AnimData.pair_bake_usec) / 1000.0)), AnimData.pair_bake_poses])
	if AnimData.lazy:
		print("pair bake incremental: %d poses queued, %d baked on demand, %d waves loaded early for a pose, %d queue runs, %d pick lists asked early (%d waves loaded for them), longest piece %.1f ms, %d slices (%d over budget), drained at tick %d" % [AnimData.bake_deferred, AnimData.bake_demand, AnimData.bake_early, AnimData.bake_drains, AnimData.pair_runs, AnimData.pair_early_waves, float(AnimData.bake_worst_us) / 1000.0, bake_slices, bake_over_slices, S.tick])


## What a far taunt's pick needs to know of the moment: whether he is in the air (the bounce is ground only) and whether any blow has landed yet this match (the nod opens a stand-off).
static func _taunt_ctx(S: SimState, f) -> Dictionary:
	var traded: bool = false
	for fo in S.fighters:
		if fighter(S, fo)._hit_n > 0:
			traded = true
	return {"air": f.y - WorldWater.floorAt(S, f.x, f.z) > 20.0, "traded": traded}


## A field of an event that may not exist yet (World's ground-contact events arrive with their fields; until then the event is not sent).
static func _ev(e, key: String, default):
	var v = e.get(key)
	return default if v == null else v


## Which frame a solve belongs to: the engine frame and the sim tick (tools step several ticks in one engine frame).
static func _frame_key(S: SimState) -> int:
	return Engine.get_process_frames() * 1000003 + S.tick
