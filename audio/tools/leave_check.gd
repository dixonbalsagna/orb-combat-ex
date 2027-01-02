extends "res://net/tools/two_games_check.gd"
## Audio's check that no looping sound outlives its match (docs/audio/leaving-a-match.md). The game's own main scene, its own menus and
## cards; the voices are the real pool, read for which loops can be heard. Each way out of a match is walked: the pause card's Main menu,
## New match, the K.O. and its card, the card's Main menu and Play again; and with lan_play on (Orb's state, tools/orb-state.mjs) the
## friend leaving, the host leaving, a lost connection and leaving after the result. Quit is not walked: it closes the program, and the
## run with it. It stands on Netcode's two-games check for its two PCs and its menu presses (net/tools/two_games_check.gd): a change
## there can show here.
##
##   godot --headless --path . --script res://audio/tools/leave_check.gd
## It ends on "LEAVE CHECK: N failed".

const HEARD_DB := -55.0     # a loop above this is heard
const GONE_S := 1.6         # by now a left match's loops have gone: 0.6 s unfed (AudioCues.LOOP_TTL_MS) and the 0.2 s fade, with room
const UP_S := 4.0           # by now a match's wind has faded in
const QUIET_RMS := 0.00005  # the Ambience bus below this reads 0.0000, as a menu does from a cold start
const LOUD_RMS := 0.0005    # and above this in a match, so a quiet reading is not a deaf one
const END_TICKS := 3600      # a match's end is waited for in game time, a minute of it: a slow machine plays fewer ticks a second
const END_WALL_MS := 420000  # ... and this much real time at most, should the sim have stopped stepping

var keep_up: bool = true    # the players stay on their feet, until a row ends the match
var ear: AudioEffectCapture = null


func _go() -> void:
	T0 = Time.get_ticks_msec()
	UiPrefs.path = "user://ui_prefs_leave_check.json"
	DirAccess.remove_absolute(UiPrefs.path)
	await _retire_row()
	var lan: bool = UiData.feature("lan_play")
	profile = "lan"
	_newLink()
	var was: int = fails      # the row above is its own: the walk runs whatever it said, unless a PC fails to boot
	pc = [await _make("host", 0, HOST_AT)]
	if lan:
		pc.append(await _make("joiner", 1, JOIN_AT))
	pc[0].main.get_viewport().audio_listener_enable_2d = true   # each PC stands in a SubViewport, which plays no 2D sound of itself
	# (the joiner's is switched on in _lan(): until then it runs a match of its own behind the one-player walk, whose wind is no fault)
	if fails == was:
		await _solo(pc[0])
		if lan:
			await _lan()
		else:
			print("      the network ways out are not walked: lan_play is off here (run in Orb's state too)")
		if not finished:
			ok(false, "the walk stopped before its end (%d checks ran)" % ran)
	print("LEAVE CHECK: %d failed" % fails)
	quit(0 if fails == 0 else 1)


# ---- what is heard

## The groups of the looped voices a player can be heard through now.
func loops(v: AudioVoices) -> Array:
	var out: Array = []
	for i in range(v._pool.size()):
		var p: AudioStreamPlayer2D = v._pool[i]
		if p.playing and p.stream is AudioStreamWAV and (p.stream as AudioStreamWAV).loop_mode == AudioStreamWAV.LOOP_FORWARD and p.volume_db > HEARD_DB:
			out.append(String(v._meta[i].group))
	return out


func heard(p: PC) -> Array:
	return loops(p.main.audio)


## Real time passes: the voices' own clock is the engine's, so a fade is only over when it has had its time.
func settle(seconds: float) -> void:
	var t0: int = Time.get_ticks_msec()
	var last: int = t0
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var now: int = Time.get_ticks_msec()
		var dt: float = clampf(float(now - last) / 1000.0, SimConst.DT, 0.1)
		last = now
		clockMs += dt * 1000.0
		frameNo += 1
		for q in pc:
			if not q.silent:
				if keep_up and sess(q) == null and q.main.host.S != null:
					for k in range(mini(2, q.main.host.S.fighters.size())):
						q.main.host.S.fighters[k].hp = maxf(q.main.host.S.fighters[k].hp, 1000.0)
				_drive(q)
				q.main.frame(dt)
		await process_frame


## The Ambience bus itself over half a second (the looped wind is what plays there), whatever the voices say of themselves. -1: nothing was read.
func ambience_rms() -> float:
	var idx: int = AudioServer.get_bus_index("Ambience")
	if idx < 0:
		return -1.0
	if ear == null:
		ear = AudioEffectCapture.new()
		ear.buffer_length = 2.0
		AudioServer.add_bus_effect(idx, ear)
	ear.clear_buffer()
	await settle(0.5)
	var frames: PackedVector2Array = ear.get_buffer(ear.get_frames_available())
	if frames.is_empty():
		return -1.0
	var sum: float = 0.0
	for f in frames:
		sum += f.x * f.x + f.y * f.y
	return sqrt(sum / (2.0 * frames.size()))


func up(p: PC, label: String) -> void:
	await settle(UP_S)
	ok(heard(p).has("wind"), "%s: the match's wind is heard (%s)" % [label, str(heard(p))])
	var rms: float = await ambience_rms()
	ok(rms > LOUD_RMS, "%s: the Ambience bus reads %.4f" % [label, rms])


## The player drops an unfed loop on its own clock (frame deltas), which runs behind the wall clock on a slow machine:
## after the usual wait, go on frame by frame until it is quiet, to a limit.
func quiet(p: PC) -> void:
	var t0: int = Time.get_ticks_msec()
	while not heard(p).is_empty() and Time.get_ticks_msec() - t0 < 6000:
		await settle(0.05)
	if Time.get_ticks_msec() - t0 > 100:
		print("  (quiet %.1f s after the usual wait)" % (float(Time.get_ticks_msec() - t0) / 1000.0))


## Every player on the Ambience bus above the fade's end (-80 dB), listed or not: the loop list stops at HEARD_DB, the bus reading does not.
func sounding() -> Array:
	var out: Array = []
	for n in root.find_children("*", "", true, false):
		if n.has_method("get_playback_position") and n.playing and n.bus == &"Ambience" and n.volume_db > -79.0:
			out.append("%s %.0f dB %s" % [n.name, n.volume_db, n.stream.resource_name if n.stream != null else ""])
	return out


## Fades run on the game's frames: go on until they have ended, to a limit, and say what is left. First, once, the control.
var faded_control: bool = false
func faded() -> void:
	if not faded_control:
		faded_control = true
		var c := AudioStreamPlayer.new()
		var w := AudioStreamWAV.new()      # a real sound, looped: a square wave
		var d := PackedByteArray()
		d.resize(8820)
		for i in range(4410):
			d.encode_s16(i * 2, 20000 if i % 100 < 50 else -20000)
		w.format = AudioStreamWAV.FORMAT_16_BITS
		w.mix_rate = 22050
		w.data = d
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_end = 4410
		c.stream = w
		c.bus = &"Ambience"
		c.volume_db = -60.0
		root.add_child(c)
		c.play()
		ok(c.volume_db < HEARD_DB and not sounding().is_empty(), "control: a loop at -60 dB is under the list's floor and still found")
		var one: float = await ambience_rms()
		var two: float = await ambience_rms()
		ok(one >= QUIET_RMS and two >= QUIET_RMS, "control: a loop that stays at -60 dB fails both readings: %.5f, %.5f" % [one, two])
		c.free()
	var t0: int = Time.get_ticks_msec()
	while not sounding().is_empty() and Time.get_ticks_msec() - t0 < 6000:
		await settle(0.05)
	if not sounding().is_empty():
		print("  (still sounding on Ambience: %s)" % str(sounding()))


## A red reading: everything that is playing, what sends into the bus, and the same meter again after clearing it.
func tell(first: float) -> float:
	for n in root.find_children("*", "", true, false):
		if n.has_method("get_playback_position") and n.playing:
			print("  playing: %s, bus %s, %.1f dB, %s %.2f s" % [n.get_path(), n.bus, n.volume_db, n.stream.get_class() if n.stream != null else "no stream", n.stream.get_length() if n.stream != null else 0.0])
	var into: Array = []
	for i in range(AudioServer.bus_count):
		if AudioServer.get_bus_send(i) == &"Ambience":
			into.append(AudioServer.get_bus_name(i))
	var idx: int = AudioServer.get_bus_index("Ambience")
	var fx: Array = []
	for i in range(AudioServer.get_bus_effect_count(idx)):
		fx.append(AudioServer.get_bus_effect(idx, i).get_class())
	var again: float = await ambience_rms()
	print("  into Ambience: %s; its effects: %s; read %.5f, then 0.5 s later %.5f" % [str(into), str(fx), first, again])
	return again


func gone(p: PC, label: String) -> void:
	await settle(GONE_S)
	await quiet(p)
	await faded()
	ok(heard(p).is_empty(), "%s: no loop is heard (%s)" % [label, str(heard(p))])
	var rms: float = await ambience_rms()
	var again: float = rms      # a fade's tail ends: a red first reading passes only if the next one is under the same bar
	if not (rms >= 0.0 and rms < QUIET_RMS):
		again = await tell(rms)
	ok(rms >= 0.0 and again >= 0.0 and again < QUIET_RMS, "%s: the Ambience bus reads %.5f, then %.5f" % [label, rms, again])


# ---- a loop started afresh in its group fades the old voice; it does not cut it

func _retire_row() -> void:
	var v := AudioVoices.new()
	root.add_child(v)
	await process_frame
	var make := func() -> AudioCues.Cue:
		var c := AudioCues.Cue.new()
		c.sound = "amb.wind"
		c.bus = "Ambience"
		c.gain_db = -8.0
		c.priority = 95
		c.cls = "amb.wind"
		c.cap = 1
		c.group = "wind"
		c.ambient = true
		c.loop = true
		return c
	v.play(make.call(), 0.0)
	var old: int = -1
	for i in range(v._pool.size()):
		if v._pool[i].playing:
			old = i
	ok(old >= 0, "a looped voice starts")
	if old < 0:
		return
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 200:
		await process_frame
	v.play(make.call(), 0.0)
	ok(loops(v).size() == 2, "started again in its group: the old voice is still sounding beside the new one, to fade (%d heard)" % loops(v).size())
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 500:
		await process_frame
	ok(loops(v).size() == 1 and not v._pool[old].playing, "half a second on only the new one is left (%d heard)" % loops(v).size())
	root.remove_child(v)
	v.free()


# ---- one player

func menus(p: PC) -> void:
	if p.hud.is_howto_open():
		p.hud.howto_action("close")
	if not p.hud.is_start_menu_open():
		p.hud.show_start_menu(false)


## Start a match against the computer (a Pile-On where the menu has one) through the start menu's own presses.
func start_solo(p: PC) -> bool:
	menus(p)
	await settle(0.2)
	var at: Array = p.hud.menu_where()["rows"]
	if not at.has("start"):
		p.hud.menu_pick("horde" if UiData.horde_on() else "solo")   # a mode that is not on says so and stays on the list
		await settle(0.2)
	var went: bool = p.hud.menu_pick("start")
	var t0: int = Time.get_ticks_msec()
	while went and Time.get_ticks_msec() - t0 < 60000 and (p.hud.is_start_menu_open() or p.main.host.loading() or not p.main._build_queue.is_empty()):
		await settle(0.2)
	var started: bool = went and not p.hud.is_start_menu_open()
	ok(started, "a match starts from the menu: %s" % (("a Pile-On" if p.main.host.S.hordeOn else "a duel") if started else str(p.hud.menu_where())))
	return went


## Down the players so the run or the fight ends, and wait for the result card.
func end_match(p: PC, label: String, wait: bool = true) -> void:
	keep_up = false
	var S: SimState = p.main.host.S
	var taken: int = S.fighters[0].hd.taken if S.hordeOn else 0
	var from: int = S.tick
	if S.hordeOn:
		for k in range(SimHorde.seats):
			S.fighters[k].hp = 0.0
	else:
		SimDamage.ko(S, S.fighters[1], S.fighters[0])
	var t0: int = Time.get_ticks_msec()
	if not wait:
		await settle(0.5)
		return
	while S.tick - from < END_TICKS and Time.get_ticks_msec() - t0 < END_WALL_MS and not p.hud.is_pause_menu_open():
		await settle(0.3)
	var card_up: bool = p.hud.is_pause_menu_open()
	ok(card_up, "%s: the match ends and its card comes up" % label)
	if not card_up:
		say(where(p, S.tick - from, Time.get_ticks_msec() - t0, taken))
	keep_up = true


## Why a match did not end, in the lines under a failed row: what to deal it again from (seed, set-up, tick), then who is left, where and doing what.
## Reads only. `taken` is the pack blows on the first player before the players were downed (-1: not counted).
func where(p: PC, ticks: int, ms: int, taken: int) -> String:
	var S: SimState = p.main.host.S
	var su: Dictionary = p.main.host.setup_used
	var P = S.fighters[0]
	var out: Array = ["no card after %d game ticks (%.0f s of real time): seed %d, tick %d, planet %s, touch %s, arena %s, sim paused %s, ended %s" % [ticks, ms / 1000.0,
		p.main.host.seed, S.tick, str(su.get("planet", "?")), str(su.get("touch", "?")), JSON.stringify(su.get("arena", {})), str(p.main.host.paused), str(SimCore.ended(S))]]
	if not S.hordeOn:
		for k in range(S.fighters.size()):
			out.append("fighter %d: %s" % [k, _body(S, S.fighters[k], P.x)])
		return "\n        ".join(out)
	out.append("wave %d, %d enemies left in it (to send %s, breather %d ticks), %d felled, run over %d" % [S.horde.wave, S.horde.up, str(S.horde.mix), S.horde.rest, S.horde.felled, S.horde.over])
	for k in range(SimHorde.seats):
		var a = S.fighters[k]
		if not a.out:
			out.append("player %d: %s, at x %.0f, health %.0f, down %d times%s" % [k + 1, _body(S, a, P.x), a.x, a.hp, a.hd.downs, ", %d pack blows since the downing, gap between houses %s" % [a.hd.taken - taken, _gap(S, a.x)] if k == 0 and taken >= 0 else ""])
	for k in range(SimHorde.seats, S.fighters.size()):
		var f = S.fighters[k]
		if not f.out:
			out.append("enemy %d (kind %d, after player %d): %s" % [k, f.hd.kind, S.horde.mark[k] + 1, _body(S, f, P.x)])
	return "\n        ".join(out)


## One body: its state and its place from the first player, in body heights (75 units).
func _body(S: SimState, f, x: float) -> String:
	return "state %s phase %d, %.1f bh along from player 1, %.1f bh over the ground, speed %.0f" % [str(f.state), f.hd.phase if f.hd != null else -1, SimWrap.sdx(x, f.x) / 75.0,
		(f.y - SimFighter.floorFor(S, f, f.x, 0.0)) / 75.0, Vector2(f.vx, f.vy).length()]


## The free ground to the nearest standing house on each side, in body widths: under one in all, the pack cannot get down to a player there.
func _gap(S: SimState, x: float) -> String:
	var l: float = INF
	var r: float = INF
	for bi in WorldStructures.near(S, x, 3000.0):
		var b = S.buildings[bi]
		if not b.alive or not SimBox.span(b, 0.0, SimDepth.rx, SimDepth.rz):
			continue
		var at: float = SimWrap.sdx(x, b.x)
		if at + SimBox.lo >= 0.0:
			r = minf(r, (at + SimBox.lo) / (2.0 * SimDepth.rx))
		if at + SimBox.hi <= 0.0:
			l = minf(l, -(at + SimBox.hi) / (2.0 * SimDepth.rx))
	return "%s left, %s right (body widths)" % ["none" if l == INF else "%.2f" % l, "none" if r == INF else "%.2f" % r]


func card(p: PC, id: String) -> void:
	if not p.hud.is_pause_menu_open():
		p.hud.show_pause_menu(false)
	p.hud.pause_menu_choose(id)


func _solo(p: PC) -> void:
	if not await start_solo(p):
		return
	await up(p, "one player")
	p.hud.show_pause_menu(false)
	await gone(p, "the pause card up")
	p.hud.pause_menu_choose("resume")
	await up(p, "resumed")
	card(p, "menu")
	await gone(p, "Main menu from the pause card")
	p.hud.menu_pick("back")
	await up(p, "Back to the match")
	card(p, "new")
	p.hud.pause_menu_choose("new_yes")
	await settle(1.0)
	while p.main.host.loading() or not p.main._build_queue.is_empty():
		await settle(0.2)
	await up(p, "New match")
	ok(heard(p).count("wind") == 1, "New match: one wind, not two (%s)" % str(heard(p)))
	await end_match(p, "one player")
	await gone(p, "match over, its card up")
	p.hud.pause_menu_choose("again")
	await settle(1.0)
	while p.main.host.loading() or not p.main._build_queue.is_empty():
		await settle(0.2)
	await up(p, "Play again")
	p.hud.show_pause_menu(false)
	await gone(p, "Play again, then the pause card")
	p.hud.pause_menu_choose("menu")
	await gone(p, "Play again, pause, then Main menu")
	p.hud.menu_pick("back")
	await up(p, "Back to the second match")
	await end_match(p, "the second")
	card(p, "menu")
	await gone(p, "Main menu from the result card")
	print("  (menu rows after the result card: %s)" % str(p.hud.menu_where()["rows"]))
	await start_solo(p)      # its own row says whether a match started
	await up(p, "A third match")
	await end_match(p, "the third", false)      # leave while the ending still plays, before its card
	p.hud.show_pause_menu(false)
	await gone(p, "the pause card during the ending")
	p.hud.pause_menu_choose("menu")
	await gone(p, "Main menu during the ending")
	if pc.size() == 1:
		finished = true


# ---- over the network

func join(label: String) -> bool:
	_newLink()
	for p in pc:
		p.silent = false
		if p.link.lan != null:
			p.link.leave()
		if p.hud.is_pause_menu_open():
			p.hud.pause_menu_choose("menu")
		for i in range(6):
			if not (p.hud.is_start_menu_open() and p.hud.menu_where()["page"] == "lan" and p.hud.menu_back()):
				break
			await settle(0.2)
	await settle(0.5)
	if not await connect_up(label, "pile_on"):
		return false
	await settle(UP_S)
	ok(heard(pc[0]).has("wind") and heard(pc[1]).has("wind"), "%s: both PCs hear the wind (%s, %s)" % [label, str(heard(pc[0])), str(heard(pc[1]))])
	return true


func _lan() -> void:
	var h: PC = pc[0]
	var j: PC = pc[1]
	ctl.keep = true
	j.main.get_viewport().audio_listener_enable_2d = true   # the friend leaves, then the host; and the other way round
	for c in [[1, "the friend leaves"], [0, "the host leaves"]]:
		var goer: PC = pc[int(c[0])]
		var stays: PC = pc[1 - int(c[0])]
		var label: String = String(c[1])
		if not await join(label):
			return
		card(goer, "menu")
		await settle(GONE_S)
		await quiet(goer)
		ok(heard(goer).is_empty(), "%s: on their PC no loop is heard (%s)" % [label, str(heard(goer))])
		card(stays, "menu")
		await gone(stays, "%s, then the other leaves too" % label)
	# the connection is lost: one PC stops; the other plays on against the computer until it leaves
	if not await join("the connection is lost"):
		return
	j.silent = true
	await settle(11.0)
	card(h, "menu")
	await gone(h, "the connection lost, then Main menu")
	j.silent = false
	# the way it was found (playtest, row 13): the match ends, the friend goes, the host takes Main menu from the card
	if not await join("after the result"):
		return
	ctl.keep = false
	ctl.endAt = sess(h).frame + 150
	var t0: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 120000 and not (h.hud.is_pause_menu_open() and j.hud.is_pause_menu_open()):
		await settle(0.3)
	ctl.endAt = 1 << 30
	ctl.keep = true
	var both_up: bool = h.hud.is_pause_menu_open() and j.hud.is_pause_menu_open()
	ok(both_up, "the run ends and both cards come up")
	if not both_up:
		say("cards up: host %s, friend %s" % [str(h.hud.is_pause_menu_open()), str(j.hud.is_pause_menu_open())])
		say(where(h, h.main.host.S.tick, Time.get_ticks_msec() - t0, -1))
	await settle(GONE_S)
	ok(heard(h).is_empty() and heard(j).is_empty(), "both cards up: no loop is heard (%s, %s)" % [str(heard(h)), str(heard(j))])
	card(j, "menu")
	await settle(0.5)
	card(h, "menu")
	await gone(h, "the friend gone and Main menu from the card")
	finished = true
