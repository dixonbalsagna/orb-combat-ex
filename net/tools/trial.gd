class_name NetTrial
extends RefCounted
## The net checks' trial setup (--setup=trial; docs/net/trial-setup.md): the matches Orb's trial build plays, with every
## trial switch in tools/trial-switches.json on. A switch with a setup key goes in SETUP, so it is on for that match and in
## its match key; the others have no setup key, so apply() turns them on in this process with their owners' tool forces,
## as a trial build's flipped data would. A sim switch this file doesn't know fails the check: a new trial switch must not
## pass the net checks untried. A Pile-On only switch (PILE_ON_ONLY) passes only while these matches are one-on-one; the
## Pile-On trial (pileOnSetup(), apply(on, true): lan_check's Pile-On rows and rollback_check --setup=pileon) turns it on too.
## tally() counts what a check needs to see happen (streams, grabs, ballistic shots; in a Pile-On, kept-target changes, roof sends
## and the landings of the bodies sent).

const LIST: String = "res://tools/trial-switches.json"
const SETUP: Dictionary = {"flee": true, "beamSeg": true, "well": true, "intro": false}   # flee_rules, beam_segments and the well by their setup keys; no intro, so the ticks go to the fight
const PER_MATCH: Dictionary = {"flee_rules": "flee", "beam_segments": "beamSeg", "well": "well"}   # switch id -> its setup key (SimCore.newMatch reads it)
const NOT_SIM: Array = ["look_profiles", "split_line_choice", "dev_keys", "music", "brawl_hits", "fast_settle", "reduced_pan_cap", "reduced_layout_calm", "pile_on_calm", "planet_map", "planet_map_over"]   # an aura look, a Settings row,
                         # the developer keys (ui/data/features.json), two audio rows (audio/data): nothing a match runs. Controls' fast settle (data/input/timing.json
                         # switches.fastSettle): how this PC's own pad becomes its intent, in the layout, before the link. The intent is what both PCs send and step (the sim's
                         # stick reads only the reader's dwell and levels), and the checks' bots send intents. Camera's two Reduce flashing pieces (data/camera/swing.json
                         # pieces.reducedPanCap and reducedLayoutCalm): the picture's pan and layout only, read by render/camera/split_rig.gd and nothing in sim/ or net/. Its
                         # calm Pile-On (pieces.pileOnCalm): one player's horde view, by the same rig, which reads the sim (the seats, DirHorde.wouldPick with no side
                         # effect) and writes none of it. UI's
                         # planet map and Where you flew (ui/data/features.json planet_map, planet_map_over): the HUD's globe and the match-over card's, fed from the sim read
                         # only (ui/core/ui_sim_bridge.gd), read by ui/ alone
const PILE_ON_ONLY: Array = ["kept_target", "roof_send", "pack_landing"]   # sim switches that act only in a Pile-On (horde) match. The kept target (data/director/interrupts.json target.enabled) is read in
                         # the sim only by DirHorde, behind S.hordeOn (its blocks of the hashed per-fighter integers are sized only in a horde match), so it changes nothing in a
                         # one-on-one match, and these are one-on-one: SETUP names no "horde" and data/fight/horde.json is off. Its other keys are no match's: the pad's tap
                         # (data/input/timing.json switches.hapticTarget: this PC's rumble from the horde_target cue), the camera's target frame (data/camera/swing.json
                         # pieces.hordeTargetFrame) and the Settings rows (ui/data/features.json target_tap_live). The roof send (World's data/biomes/roof.json enabled):
                         # only DirHorde's felling send asks the launch planner for a roof, and the start by a town and the fold run in a horde match alone. The pack landing
                         # (World's data/biomes/packland.json enabled): WorldBrunt.packScope holds back only a felled pack body's landing, behind S.hordeOn. Either one on is part of
                         # WorldBrunt.dataHash, so of every match's data hash: two PCs whose builds differ in it refuse each other's hello, a one-on-one's too. If these matches
                         # play Pile-On, apply() fails each of them: it must then be turned on and tried
const NEEDS: Array = ["streams", "grabs", "ballistic"]   # what a trial run must have, or it tested nothing of the trial
const NEEDS_PILE_ON: Array = ["targets", "ballistic", "roofs", "roofHits", "landed"]   # ... in a Pile-On: kept-target changes, ballistic shots, sends down into a roof, the houses they
                         # went into, and felled bodies that landed (the pack landing's). A Pile-On has no exchange, so no grab
                         # (DirGrapple.press refuses it, "horde_grab") and no beam stream; the bots' 1,300 ticks of seeds 1 to 6 had none of either. Roof sends need
                         # the bots to brawl near the start (NetBot.brawler): plain bots fly away from the town and had none in 1,500 ticks of seeds 2 and 3

static var _was: Dictionary = {}   # a Pile-On only switch's id -> the data's value before apply(true, true) turned it on; empty while none is on by apply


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
		match id:
			"beam_trial":
				DirBeamSpace.setForce(v)
			"grab_charge":
				DirInterrupt.setGrabChargeForce(v)
			"landmark_swing":
				DirSwing.setLmForce(v)
			"ballistic_shots":
				SimShots.ballistic()   # the data first, so a later load can't put the switch back
				SimShots.ballisticOverride = v
			_:
				if PER_MATCH.has(id):
					if SETUP.get(PER_MATCH[id]) != true:
						unknown.append(id + " (its setup key isn't in SETUP)")
				elif PILE_ON_ONLY.has(id):
					if pileOn:
						if not pileOnSwitch(id, on):
							unknown.append(id + " (Pile-On only: pileOnSwitch() doesn't turn it on)")
					elif SETUP.get("horde", SimHorde.enabled()) == true:   # as SimCore.newMatch reads it
						unknown.append(id + " (Pile-On only, and these matches now play Pile-On)")
				elif not NOT_SIM.has(id):
					unknown.append(id)
	if not unknown.is_empty():
		return "the trial setup doesn't know trial switch(es) %s: add each to net/tools/trial.gd" % ", ".join(unknown)
	return ""


## A Pile-On only switch on in this process, or back to the data's; false for one this file can't turn on. The kept target
## (data/director/interrupts.json target.enabled; its only reader in the sim is DirHorde.targetOn()) has no tool force, so the
## data's dictionary is set, as Encounter's horde_check and Controls' target_tap_test do; its other keys (the pad's tap, the
## camera's frame, the Settings rows) are no match's. The roof send and the pack landing have World's: WorldBrunt.setRoof, setPackLand.
static func pileOnSwitch(id: String, on: bool) -> bool:
	if id == "kept_target":
		var tc: Dictionary = DirInterrupt.data().get("target", {})
		tc["enabled"] = _held(id, on, bool(tc.get("enabled", false)))
	elif id == "roof_send":
		WorldBrunt.setRoof(_held(id, on, WorldBrunt.roofOn()))
	elif id == "pack_landing":
		WorldBrunt.setPackLand(_held(id, on, WorldBrunt.packLandOn()))
	else:
		return false
	return true


## The value switch id takes: true when turned on (the data's value, now, kept the first time), else the value kept, or now.
static func _held(id: String, on: bool, now: bool) -> bool:
	if on:
		if not _was.has(id):
			_was[id] = now
		return true
	var v: bool = bool(_was.get(id, now))
	_was.erase(id)
	return v


## What is on, for the check's log.
static func line(pileOn: bool = false) -> String:
	return "trial: beam in space %s, grab and charges %s, landmark swing %s, ballistic shots %s, flee and stream by the setup %s; right stick %s (data/input/timing.json); %s" % [
		DirBeamSpace.on(), DirInterrupt.grabChargeOn(), DirSwing.lmOn(), SimShots.ballistic(), JSON.stringify(SETUP), SimInputData.right_stick_on(),
		("Pile-On: horde %s, kept target %s, roof send %s, pack landing %s" % [str(pileOnSetup().get("horde")), DirHorde.targetOn(), WorldBrunt.roofOn(), WorldBrunt.packLandOn()]) if pileOn else "Pile-On only, not in these one-on-one matches: " + ", ".join(PILE_ON_ONLY)]


## Count one stepped tick's trial events into c (call before the tick's feed and fx are cleared): streams and trial beams
## by beam (each once), grabs (a reach, a clinch, a throw) from the feed, ballistic shots and kept-target changes (the
## horde_target cue, by its reason) from the fx; and in a Pile-On, the sends down into a roof (the launch plan's pick, ROOF SMASH),
## the houses they went into, and the felled bodies' landings (a pack body's land or bounce), which the pack landing holds back.
static func tally(S: SimState, c: Dictionary) -> void:
	if not c.has("_seen"):
		c.merge({"_seen": {}, "streams": 0, "trialBeams": 0, "grabs": 0, "clinches": 0, "throws": 0, "ballistic": 0, "targets": 0, "why": {}, "roofs": 0, "roofHits": 0, "landed": 0})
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
	return "trial events in the straight runs: %d streams (%d beams in space), %d grabs (%d clinches, %d throws), %d ballistic shots%s" % [
		int(c.get("streams", 0)), int(c.get("trialBeams", 0)), int(c.get("grabs", 0)), int(c.get("clinches", 0)), int(c.get("throws", 0)), int(c.get("ballistic", 0)),
		(", %d kept-target changes %s, %d roof sends (%d into a house), %d landings of felled bodies" % [int(c.get("targets", 0)), JSON.stringify(c.get("why", {}), "", true), int(c.get("roofs", 0)), int(c.get("roofHits", 0)), int(c.get("landed", 0))]) if pileOn else ""]


## The kinds of NEEDS (in a Pile-On, NEEDS_PILE_ON) the runs never had.
static func missing(c: Dictionary, pileOn: bool = false) -> Array:
	return (NEEDS_PILE_ON if pileOn else NEEDS).filter(func(k): return int(c.get(k, 0)) == 0)
