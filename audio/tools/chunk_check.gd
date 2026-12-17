extends SceneTree
## The brawl pass (docs/audio/brawl-pass.md; data/chunk_cues.json): off, every hit is made from the recipe it always was; on,
## the new takes render cleanly, differ from each other, step up from light to medium to heavy, sit no brighter than the
## old ones on a small speaker, and the launch has its own sound. No sound device. From the repo root:
##   bash tools/godot-run.sh --path . --script res://audio/tools/chunk_check.gd [-- --render]      (--render writes audio/preview/chunk/)
## Exit code 1 on a failure.

const Tone: GDScript = preload("res://audio/tools/tone_check.gd")
const N := 2048
const FAMILIES: Array = ["impact.light", "impact.light.lite", "impact.medium", "impact.medium.grind", "impact.heavy", "impact.guard", "impact.double"]

var fails: int = 0


func _initialize() -> void:
	_run.call_deferred()


func ok(cond: bool, msg: String) -> void:
	print("  %s  %s" % ["ok  " if cond else "FAIL", msg])
	if not cond:
		fails += 1


## [heard centroid Hz, share over 2 kHz] of a buffer's first N samples, as tone_check hears it.
func spectrum(buf: PackedFloat32Array, rate: int) -> Array:
	var re := PackedFloat32Array()
	var im := PackedFloat32Array()
	re.resize(N)
	im.resize(N)
	for i in range(mini(N, buf.size())):
		re[i] = buf[i] * (0.5 - 0.5 * cos(TAU * float(i) / float(N - 1)))
	Tone.fft(re, im)
	var tot: float = 0.0
	var wsum: float = 0.0
	var high: float = 0.0
	for i in range(1, N >> 1):
		var f: float = float(i) * float(rate) / float(N)
		var p: float = (re[i] * re[i] + im[i] * im[i]) * Tone.heard(f)
		tot += p
		wsum += p * f
		if f >= 2000.0:
			high += p
	return [wsum / maxf(tot, 1e-12), high / maxf(tot, 1e-12)]


## Seconds until the sound has fallen 30 dB under its peak.
func ring(buf: PackedFloat32Array, rate: int) -> float:
	var peak: float = 0.0
	for s in buf:
		peak = maxf(peak, absf(s))
	var last: int = 0
	for i in range(buf.size()):
		if absf(buf[i]) > peak * 0.0316:
			last = i
	return float(last) / float(rate)


func mean(bank: AudioBank, id: String) -> Dictionary:
	var c: float = 0.0
	var h: float = 0.0
	var r: float = 0.0
	var n: int = bank.variants(id)
	for v in range(n):
		var b: PackedFloat32Array = bank.buffer(id, v)
		var s: Array = spectrum(b, bank.rate_of(id))
		c += s[0]
		h += s[1]
		r += ring(b, bank.rate_of(id))
	return {"cen": c / n, "high": h / n, "ring": r / n, "n": n}


func _run() -> void:
	var old := AudioBank.new()
	old.chunk_force = 0
	var new := AudioBank.new()
	new.chunk_force = 1

	print("1. off")
	var plain: bool = true
	for id in FAMILIES:
		plain = plain and old._recipe(id) == old.impacts.sounds[id]
	ok(plain and not old.has_sound("impact.launch") and not old.ids().has("impact.launch"), "every hit is the recipe in impacts.json, and there is no new sound")
	ok(bool(old.chunk.get("enabled", false)) == AudioBank.new().chunk_on(), "the data's switch is what a bank follows (%s)" % str(old.chunk.get("enabled", false)))

	print("2. on: clean, various, stepped")
	var bad: PackedStringArray = PackedStringArray()
	var ms: float = 0.0
	var ids: Array = FAMILIES + ["impact.launch"]
	for id in ids:
		var seen: Dictionary = {}
		for v in range(new.variants(id)):
			var b: PackedFloat32Array = new.buffer(id, v)
			new.stream(id, v)
			ms += float(new.render_ms.get("%s#%d" % [id, v], 0.0))
			var peak: float = 0.0
			for s in b:
				peak = maxf(peak, absf(s))
			if peak < 0.2 or peak > 0.99 or b.size() < 800:
				bad.append("%s#%d peak %.2f" % [id, v, peak])
			seen[b.to_byte_array().hex_encode().sha256_text()] = true
		if seen.size() != new.variants(id):
			bad.append("%s: %d of %d variants differ" % [id, seen.size(), new.variants(id)])
	ok(bad.is_empty(), "%d sounds, every variant clean and its own (%.0f ms to render them all) %s" % [ids.size(), ms, ", ".join(bad)])
	var more: bool = true
	for id in ["impact.light", "impact.medium", "impact.heavy", "impact.guard"]:
		more = more and new.variants(id) > old.variants(id) and new.chunk.sounds[id].takes.size() >= 3
	ok(more, "light, medium, heavy and guard have three takes and more variants than before (light %d, was %d)" % [new.variants("impact.light"), old.variants("impact.light")])
	var L: Dictionary = mean(new, "impact.light")
	var M: Dictionary = mean(new, "impact.medium")
	var H: Dictionary = mean(new, "impact.heavy")
	ok(L.ring < M.ring and M.ring < H.ring and H.ring > 2.0 * M.ring * 0.7, "light, medium, heavy ring for longer in steps: %.2f, %.2f, %.2f s" % [L.ring, M.ring, H.ring])

	print("3. no brighter than before (a small speaker's view: centroid, share over 2 kHz)")
	for id in FAMILIES:
		var a: Dictionary = mean(old, id)
		var b: Dictionary = mean(new, id)
		ok(b.cen <= a.cen * 1.05 and b.high <= a.high + 0.02, "%-20s %4.0f Hz %4.1f%%  ->  %4.0f Hz %4.1f%%   ring %.2f -> %.2f s" % [id, a.cen, 100 * a.high, b.cen, 100 * b.high, a.ring, b.ring])
	var lb: PackedFloat32Array = new.buffer("impact.launch", 0)
	var ls: Array = spectrum(lb, new.rate_of("impact.launch"))
	ok(ls[0] < 800.0 and ring(lb, new.rate_of("impact.launch")) > 0.35, "the launch: a heavy smack and the air after it (%.0f Hz, %.2f s)" % [ls[0], ring(lb, new.rate_of("impact.launch"))])

	print("4. the launch in a match")
	var M2 := SimCore.createSim()
	SimCore.newMatch(M2, 7, {}, {"horde": false})      # a duel: the launch is staged at fighter 1
	for pair in [[old, "rush.whoosh"], [new, "impact.launch"]]:
		var cm := AudioCues.new(pair[0])
		cm.reset(7)
		cm.moments.cfg["enabled"] = true
		var e := SimState.FxEvent.new()
		e.type = "launch"
		e.actor = 1.0
		var out: Array = []
		cm.moments.on_event(M2, e, out)
		ok(out.size() == 1 and out[0].sound == pair[1], "%s: a launch plays %s" % ["off" if pair[0] == old else "on", out[0].sound if out.size() > 0 else "nothing"])
	SimCore.dispose(M2)

	if OS.get_cmdline_user_args().has("--render"):
		_render(old, new)
	print("\nchunk check %s" % ("FAILED (%d)" % fails if fails > 0 else "passed"))
	quit(1 if fails > 0 else 0)


# ---- the clips for Orb: for each family, the old three times, a pause, the new three times

func _add(mix: PackedFloat32Array, bank: AudioBank, id: String, v: int, at: float, gain_db: float, pitch: float) -> void:
	var b: PackedFloat32Array = bank.buffer(id, v)
	var rate: int = bank.rate_of(id)
	var g: float = db_to_linear(gain_db)
	var start: int = int(at * 32000.0)
	var n: int = int(float(b.size()) / pitch * 32000.0 / float(rate))
	for i in range(n):
		var j: int = start + i
		if j >= mix.size():
			break
		var src: int = int(float(i) * pitch * float(rate) / 32000.0)
		if src < b.size():
			mix[j] += b[src] * g


func _render(old: AudioBank, new: AudioBank) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://audio/preview/chunk"))
	var sets: Dictionary = {
		"1-light": [["impact.light", "impact.light"], 0.22],
		"2-medium": [["impact.medium", "impact.medium"], 0.4],
		"3-heavy": [["impact.heavy", "impact.heavy"], 0.8],
		"4-guard": [["impact.guard", "impact.guard"], 0.3],
		"5-launch": [["rush.whoosh", "impact.launch"], 0.9],
		"6-a-string": [["", ""], 0.0],
	}
	for name in sets:
		var gap: float = sets[name][1]
		var mix := PackedFloat32Array()
		if String(name) == "6-a-string":
			mix.resize(int(7.0 * 32000.0))
			var t: float = 0.1
			for bank in [old, new]:
				var i: int = 0
				for step in [["impact.light", 0.14], ["impact.light", 0.14], ["impact.light", 0.16], ["impact.medium", 0.28], ["impact.guard", 0.2], ["impact.light", 0.14], ["impact.medium", 0.26], ["impact.heavy", 0.5]]:
					_add(mix, bank, step[0], i % bank.variants(step[0]), t, 0.0, 1.0)
					t += step[1]
					i += 1
				_add(mix, bank, "impact.launch" if bank == new else "rush.whoosh", 0, t - 0.4, 0.0 if bank == new else -2.0, 1.0 if bank == new else 0.7)
				t += 1.2
		else:
			mix.resize(int((6.0 * gap + 1.4) * 32000.0))
			for side in range(2):
				var bank: AudioBank = old if side == 0 else new
				var id: String = sets[name][0][side]
				var launch_old: bool = id == "rush.whoosh"
				for k in range(3):
					_add(mix, bank, id, k % bank.variants(id), 0.1 + float(k) * gap + float(side) * (3.0 * gap + 0.8), -2.0 if launch_old else 0.0, 0.7 if launch_old else 1.0)
		var w: AudioStreamWAV = AudioDsp.to_wav(mix, 32000)
		var err: int = w.save_to_wav(ProjectSettings.globalize_path("res://audio/preview/chunk/%s.wav" % name))
		print("  wrote audio/preview/chunk/%s.wav (%.1f s) %s" % [name, float(mix.size()) / 32000.0, "ok" if err == OK else "FAILED"])
