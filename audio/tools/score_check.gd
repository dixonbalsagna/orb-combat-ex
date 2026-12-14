extends SceneTree
## The music system (docs/audio/music-system.md; audio/audio_score.gd, audio_music.gd, data/music.json): off, nothing is made;
## the placeholder tracks load and loop; the match is read into a few words to the player; the player starts the loops,
## brings the second layer in, stings, ducks, follows the volume setting and takes a track dropped into user://music/. The
## mixer's own output is recorded (the engine's dummy driver mixes with no sound card). From the repo root, always through the
## launcher (it writes a test track into user://):
##   bash tools/godot-run.sh --path . --script res://audio/tools/score_check.gd
## Exit code 1 on a failure.

var bank: AudioBank
var fails: int = 0
var cap: AudioEffectCapture


func _initialize() -> void:
	bank = AudioBank.new()
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


func words(cs: Array) -> Array:
	var out: Array = []
	for c in cs:
		if not c.music.is_empty():
			out.append(c.music)
	return out


func has_word(ws: Array, key: String, value) -> bool:
	for w in ws:
		if w.has(key) and w[key] == value:
			return true
	return false


func tick(M: SimState, cm: AudioCues, events: Array = []) -> Array:
	M.tick += 1
	var out: Array = []
	cm.score.consume(M, events, out)
	return words(out)


class Ev:
	var type: String = ""
	var dur: float = 0.0


func ev(type: String, dur: float = 0.0) -> Ev:
	var e := Ev.new()
	e.type = type
	e.dur = dur
	return e


## The loudness (RMS, dBFS) of what the Master put out over `secs`.
func record(secs: float) -> float:
	cap.clear_buffer()
	var t0: int = Time.get_ticks_msec()
	var sq: float = 0.0
	var n: int = 0
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await process_frame
		var k: int = cap.get_frames_available()
		if k > 0:
			for v in cap.get_buffer(k):
				sq += v.x * v.x
				n += 1
	return linear_to_db(maxf(sqrt(sq / maxf(float(n), 1.0)), 1e-6))


func wait(secs: float) -> void:
	await create_timer(secs).timeout


func _run() -> void:
	var cfg: Dictionary = AudioBank.load_json(AudioMusic.PATH)

	print("1. off")
	var M := SimCore.createSim()
	SimCore.newMatch(M, 7, {}, {})
	var cm := AudioCues.new(bank)
	cm.reset(7)
	cm.score.force = 0
	var quiet: Array = []
	for t in range(300):
		SimCore.step(M)
		quiet.append_array(words(cm.consume(M, M.out.fx)))
		M.out.fx.clear()
		M.out.feed.clear()
	ok(quiet.is_empty(), "switched off, the match makes no word to a music player")
	var voff := AudioVoices.new(bank)
	root.add_child(voff)
	await process_frame
	ok(voff.music == null or bool(cfg.enabled), "and the voices make no player (data/music.json enabled is %s)" % str(cfg.enabled))
	voff.queue_free()
	await process_frame

	print("2. the placeholder tracks")
	var lens: Dictionary = {}
	for name in cfg.cues:
		var path: String = String(cfg.folders.placeholder) + String(name) + ".wav"
		var s = load(path) if ResourceLoader.exists(path) else null
		var secs: float = s.get_length() if s != null else 0.0
		lens[name] = secs
		ok(s != null and secs > 2.0, "%s is there (%.2f s)" % [name, secs])
	ok(absf(float(lens.fight) - float(lens.fight_intense)) < 0.001, "the fight and its layer are the same length (%.3f s): they stay in step" % float(lens.fight))

	print("3. what the match tells the player")
	var M2 := SimCore.createSim()
	SimCore.newMatch(M2, 7, {}, {"horde": false})      # one on one, whatever the build plays by default (the Pile-On rows are below)
	var s2 := AudioCues.new(bank)
	s2.reset(7)
	s2.score.force = 1
	var w: Array = tick(M2, s2)
	ok(has_word(w, "screen", "fight") and has_word(w, "sting", "start") and has_word(w, "intensity", 0.0), "the first tick: the fight screen, the start sting, intensity 0")
	var again: int = 0
	for t in range(120):
		again += tick(M2, s2).size()
	ok(again == 0, "and nothing more while nothing changes")
	M2.fighters[1].brink = true
	ok(has_word(tick(M2, s2), "intensity", snappedf(float(cfg.intensity.brink), float(cfg.intensity.step))), "a fighter on the brink raises it to %.2f" % float(cfg.intensity.brink))
	M2.game.clash = RefCounted.new()
	ok(has_word(tick(M2, s2), "intensity", 1.0), "a beam struggle to 1")
	M2.game.clash = null
	M2.fighters[1].brink = false
	ok(has_word(tick(M2, s2), "intensity", 0.0), "both gone, back to 0")
	var tr: Array = tick(M2, s2, [ev("transform")])
	var hot: int = 0
	var cooled: bool = false
	for t in range(int(float(cfg.intensity.transform_s) * 60.0) + 5):
		var got: Array = tick(M2, s2)
		if has_word(got, "intensity", 0.0):
			cooled = true
			hot = t
	ok(has_word(tr, "intensity", snappedf(float(cfg.intensity.transform), float(cfg.intensity.step))) and has_word(tr, "duck_db", float(cfg.duck.transform.db)) and cooled and hot > 300,
		"a transformation ducks the music, runs hot, and cools after %.1f s" % (hot / 60.0))
	ok(has_word(tick(M2, s2, [ev("finisher_start", 3.0)]), "intensity", 1.0), "a finisher to 1, ducked")
	M2.game.ko = M2.fighters[1]
	var ko: Array = tick(M2, s2, [ev("ko")])
	ok(has_word(ko, "sting", "end") and has_word(ko, "duck_db", float(cfg.duck.ko.db)) and has_word(ko, "intensity", 0.0), "the knock-out: the end sting, a duck, intensity 0")
	var after: int = 0
	for t in range(120):
		after += tick(M2, s2, [ev("ko")] if t == 3 else []).size()
	ok(after == 0, "once")
	M2.game.ko = null
	s2.reset(8)
	ok(has_word(tick(M2, s2), "sting", "start"), "a new match starts again")

	print("3b. match over follows the match, both ways (two PCs: a late press changes a tick already shown)")
	var full: float = snappedf(float(cfg.intensity.brink), float(cfg.intensity.step))
	M2.fighters[1].brink = true
	tick(M2, s2)
	M2.game.ko = M2.fighters[1]
	tick(M2, s2, [ev("ko")])
	M2.game.ko = null                        # the re-run had no K.O.
	var back: Array = tick(M2, s2)
	ok(has_word(back, "resume", true) and has_word(back, "intensity", full), "a K.O. taken back: the music resumes, at the heat the match has")
	ok(tick(M2, s2).is_empty(), "and says it once")
	M2.game.ko = M2.fighters[1]              # a K.O. with no event: it appeared only in the re-run
	ok(has_word(tick(M2, s2), "sting", "end"), "a K.O. that only the re-run had still ends the music")
	M2.game.ko = null
	M2.fighters[1].brink = false

	var T := SimCore.createSim()             # 2v2, hits across the fights
	SimCore.newMatch(T, 7, {}, {"fights": 2, "cross": true, "horde": false})
	var st := AudioCues.new(bank)
	st.reset(7)
	st.score.force = 1
	tick(T, st)
	T.game.ko = T.fighters[1]                # a man out, his partner standing
	ok(not SimCore.ended(T) and not has_word(tick(T, st, [ev("ko")]), "sting", "end"), "2v2: one man out does not end the music")
	T.game.ko = null
	T.stage.over = 0                         # the last man of a team fell in the other fight: no K.O. here, no event here
	ok(has_word(tick(T, st), "sting", "end"), "2v2: the match ending in the other fight ends the music")

	var H := SimCore.createSim()             # Pile-On: the run's end is no K.O.
	SimCore.newMatch(H, 7, {}, {"horde": true})
	var sh := AudioCues.new(bank)
	sh.reset(7)
	sh.score.force = 1
	sh.score.cfg["pile_on_end"] = false
	tick(H, sh)
	H.horde.over = 2
	var held: Array = tick(H, sh)
	ok(not has_word(held, "sting", "end") and not has_word(held, "intensity", 0.0), "Pile-On, pile_on_end off: the run ending changes nothing in the music")
	sh.score.cfg["pile_on_end"] = true
	ok(has_word(tick(H, sh), "sting", "end"), "Pile-On, pile_on_end on: the run ending ends the music")
	H.horde.over = 0
	ok(has_word(tick(H, sh), "resume", true), "Pile-On, on: and that taken back brings it back")
	sh.score.cfg["pile_on_end"] = false
	SimCore.dispose(T)
	SimCore.dispose(H)

	print("4. the player")
	var v := AudioVoices.new(bank)
	root.add_child(v)
	await process_frame
	v.add_music()
	await process_frame
	cap = AudioEffectCapture.new()
	cap.buffer_length = 4.0
	AudioServer.add_bus_effect(0, cap)
	var P: AudioMusic = v.music
	await wait(1.0)
	var menu_db: float = await record(1.5)
	ok(P.source.menu == "placeholder" and P._menu.playing and menu_db > -40.0, "the menu loop plays (%s, %.1f dB RMS out)" % [P.source.menu, menu_db])
	var c := AudioCues.Cue.new()
	c.music = {"screen": "fight", "sting": "start"}
	v.play(c, 0.0, 1.0)
	await wait(2.0)
	var base_db: float = await record(2.5)
	ok(P._fight.playing and not P._menu.playing and P._sync != null and base_db > -40.0, "the fight loop takes over with its layer ready (%.1f dB)" % base_db)
	var keep: float = float(P.cfg.cues.fight.gain_db)
	P.cfg.cues.fight.gain_db = -80.0      # the base layer out of the way, so the second one is heard alone
	await wait(0.3)
	var alone_off: float = await record(1.5)
	c = AudioCues.Cue.new()
	c.music = {"intensity": 1.0}
	v.play(c, 0.0, 1.0)
	await wait(1.3)
	var alone_on: float = await record(2.0)
	P.cfg.cues.fight.gain_db = keep
	await wait(0.3)
	ok(absf(P.heard - 1.0) < 0.01 and alone_off < -55.0 and alone_on > -35.0, "intensity 1 brings the second layer in, live: %.0f dB without it, %.1f dB with it" % [alone_off, alone_on])
	AudioVoices.set_user_volume("music", 0.0)
	await wait(0.4)
	var off_db: float = await record(0.8)
	AudioVoices.set_user_volume("music", 1.0)
	await wait(0.4)
	var back_db: float = await record(1.0)
	ok(off_db < -60.0 and back_db > -40.0, "the music volume setting silences it and brings it back (%.0f dB, %.1f dB)" % [off_db, back_db])
	var bus: int = AudioServer.get_bus_index("Music")
	var level: float = AudioServer.get_bus_volume_db(bus)
	c = AudioCues.Cue.new()
	c.music = {"duck_db": -8.0, "duck_ms": 300}
	v.play(c, 0.0, 1.0)
	await process_frame
	var ducked: float = AudioServer.get_bus_volume_db(bus)
	await wait(0.8)
	ok(ducked < level - 7.0 and absf(AudioServer.get_bus_volume_db(bus) - level) < 0.1, "a duck takes the bus down %.0f dB and gives it back" % (level - ducked))
	AudioVoices.music_screen("menu")
	await wait(1.2)
	ok(P._menu.playing and P._fight.playing and P._fight.volume_db <= -59.0, "the menu over a match: the menu loop up, the fight held silent")
	AudioVoices.music_screen("fight")
	await wait(1.2)
	ok(not P._menu.playing and P._fight.volume_db > -3.0, "and back to the fight")
	c = AudioCues.Cue.new()
	c.music = {"sting": "end"}
	v.play(c, 0.0, 1.0)
	await wait(0.3)
	var stinging: bool = P._sting.playing
	await wait(float(cfg.fade.end_s) + 0.3)
	ok(stinging and not P._fight.playing, "the end sting plays and the fight loop fades out")
	var res := AudioCues.Cue.new()
	res.music = {"resume": true}
	v.play(res, 0.0, 1.0)
	await wait(float(cfg.fade.screen_s) + 0.3)
	ok(not P._sting.playing and P._fight.playing and P._fight.volume_db > -3.0, "resume, after the loop had faded out: it starts again, the sting stops")
	v.play(c, 0.0, 1.0)                      # the end again, and taken back at once, as a late press does
	await wait(0.3)
	v.play(res, 0.0, 1.0)
	await wait(float(cfg.fade.screen_s) + 0.3)
	ok(not P._sting.playing and P._fight.playing and P._fight.volume_db > -3.0, "resume inside the fade: the loop comes back up, the sting stops")
	v.queue_free()
	await process_frame

	print("5. a track dropped in")
	DirAccess.make_dir_recursive_absolute("user://music")
	var tone := PackedFloat32Array()      # a track of "yours": three seconds of a plain tone, saved as a WAV
	tone.resize(22050 * 3)
	for i in range(tone.size()):
		tone[i] = 0.3 * sin(TAU * 220.0 * float(i) / 22050.0)
	var src: AudioStreamWAV = AudioDsp.to_wav(tone, 22050)
	src.save_to_wav(ProjectSettings.globalize_path("user://music/menu.wav"))
	var v2 := AudioVoices.new(bank)
	root.add_child(v2)
	await process_frame
	v2.add_music()
	await process_frame
	var P2: AudioMusic = v2.music
	ok(P2.source.menu == "user" and P2.source.fight == "placeholder" and P2._menu.stream.loop_mode == AudioStreamWAV.LOOP_FORWARD, "a file in user://music/ is taken for the menu, and looped; the others stay (%s)" % P2.status())
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://music/menu.wav"))
	src.save_to_wav(ProjectSettings.globalize_path("user://music/fight.wav"))
	var v3 := AudioVoices.new(bank)
	root.add_child(v3)
	await process_frame
	v3.add_music()
	await process_frame
	ok(v3.music.source.fight == "user" and v3.music._sync == null, "a fight track of yours alone plays without our layer (they would not be in step)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path("user://music/fight.wav"))
	v2.queue_free()
	v3.queue_free()

	print("6. seeded matches")
	var most: int = 0
	var same: bool = true
	for sd in [301, 302, 303]:
		var hashes: Array = []
		for on in [1, 0]:
			var A := SimCore.createSim()
			SimCore.newMatch(A, sd, {}, {"power": true, "dash": true})
			var am := AudioCues.new(bank)
			am.reset(sd)
			am.score.force = on
			var n: int = 0
			for t in range(3600):
				SimCore.step(A)
				n += words(am.consume(A, A.out.fx)).size()
				A.out.fx.clear()
				A.out.feed.clear()
			most = maxi(most, n)
			hashes.append(SimHash.stateHash(A).gameplay)
			SimCore.dispose(A)
		same = same and hashes[0] == hashes[1]
	ok(most > 0 and most <= 120, "a minute of a match says at most %d words to the player" % most)
	ok(same, "and the sim's state hash is the same with the music on or off")
	SimCore.dispose(M)
	SimCore.dispose(M2)
	print("\nscore check %s" % ("FAILED (%d)" % fails if fails > 0 else "passed"))
	quit(1 if fails > 0 else 0)
